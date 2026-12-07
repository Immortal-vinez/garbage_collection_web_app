import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:garbage_collection_app/constants/app_colors.dart';
import 'package:garbage_collection_app/data/local_auth.dart';
import 'package:garbage_collection_app/data/local_db.dart';
import 'package:garbage_collection_app/services/account_service.dart';
import 'package:garbage_collection_app/services/collector_service.dart';
import 'package:geolocator/geolocator.dart' show Geolocator;
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

class CollectorDashboardScreen extends StatefulWidget {
  const CollectorDashboardScreen({super.key});

  @override
  State<CollectorDashboardScreen> createState() =>
      _CollectorDashboardScreenState();
}

class _CollectorDashboardScreenState extends State<CollectorDashboardScreen> {
  final CollectorService _collectorService = CollectorService();
  StreamSubscription<Object>? _trackingErrorSubscription;
  Stream<List<Map<String, dynamic>>>? _assignedPickupsStream;
  Stream<Map<String, dynamic>?>? _activeShiftStream;

  @override
  void initState() {
    super.initState();
    _trackingErrorSubscription = _collectorService.trackingErrors.listen(
      (error) => _showMessage('Location update failed: $error'),
    );
    unawaited(_resumeActiveShift());
  }

  @override
  void dispose() {
    _trackingErrorSubscription?.cancel();
    _collectorService.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _resumeActiveShift() async {
    try {
      await _collectorService.resumeActiveShift();
    } catch (error) {
      _showMessage('Could not resume location tracking: $error');
    }
  }

  Future<void> _signOut() async {
    try {
      await _collectorService.endShift();
      await AccountService().logout();
    } catch (error) {
      _showMessage('Could not end the shift or sign out: $error');
    }
  }

  Future<void> _startShift() async {
    try {
      await _collectorService.startShift();
      _showMessage('Shift started. Your location is now being shared.');
    } catch (error) {
      if (!mounted) return;
      final message = error.toString().replaceFirst('Bad state: ', '');
      final openSettings = message.contains('Always');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          duration: const Duration(seconds: 6),
          action: openSettings
              ? SnackBarAction(
                  label: 'Settings',
                  onPressed: Geolocator.openAppSettings,
                )
              : null,
        ),
      );
    }
  }

  Future<void> _endShift() async {
    try {
      await _collectorService.endShift();
      _showMessage('Shift ended. Location sharing has stopped.');
    } catch (error) {
      _showMessage('Could not end shift: $error');
    }
  }

  Future<void> _changeStatus(Map<String, dynamic> pickup, String status) async {
    try {
      await _collectorService.updatePickupStatus(
        pickup['id'] as String,
        pickup['status'] as String? ?? 'scheduled',
        status,
      );
      if (mounted) _showMessage('Pickup marked ${_statusLabel(status)}.');
    } catch (error) {
      _showMessage('Could not update pickup: $error');
    }
  }

  Future<void> _navigateToPickup(Map<String, dynamic> pickup) async {
    final latitude = _numberValue(pickup['latitude']);
    final longitude = _numberValue(pickup['longitude']);
    final address = (pickup['address'] as String? ?? '').trim();
    final destination = latitude != null && longitude != null
        ? '$latitude,$longitude'
        : address;
    if (destination.isEmpty) {
      _showMessage('This pickup has no address or shared map location.');
      return;
    }
    final uri = Uri.https('www.google.com', '/maps/dir/', {
      'api': '1',
      'destination': destination,
      'travelmode': 'driving',
    });
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      _showMessage('Could not open Google Maps.');
    }
  }

  void _showPickupDetails(Map<String, dynamic> pickup) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${pickup['wasteType'] ?? 'Waste'} pickup',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text('${pickup['address'] ?? 'Address not provided'}'),
              if ((pickup['landmark'] as String? ?? '').isNotEmpty)
                Text('Landmark: ${pickup['landmark']}'),
              const SizedBox(height: 8),
              Text(
                'Status: ${_statusLabel(pickup['status'] as String? ?? '')}',
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    _navigateToPickup(pickup);
                  },
                  icon: const Icon(Icons.directions),
                  label: const Text('Navigate with Google Maps'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final collectorId = LocalAuth.instance.currentUser?.uid;
    if (collectorId == null) {
      return const Scaffold(body: Center(child: Text('Please sign in again.')));
    }
    _assignedPickupsStream ??= _collectorService.watchAssignedPickups();
    _activeShiftStream ??= _collectorService.watchActiveShift();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Collector Dashboard'),
        actions: [
          IconButton(
            tooltip: 'Sign out',
            onPressed: _signOut,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: _assignedPickupsStream,
        builder: (context, pickupSnapshot) {
          if (pickupSnapshot.hasError) {
            return _messageState(
              'Unable to load assigned pickups: ${pickupSnapshot.error}',
            );
          }
          if (!pickupSnapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final pickups = pickupSnapshot.data!..sort(_comparePickups);
          final activeStops = pickups
              .where((pickup) => pickup['status'] != 'cancelled')
              .toList();
          final nextStop = activeStops.cast<Map<String, dynamic>?>().firstWhere(
            (pickup) =>
                pickup?['status'] == 'scheduled' ||
                pickup?['status'] == 'in_progress',
            orElse: () => null,
          );
          final completed = activeStops
              .where((pickup) => pickup['status'] == 'completed')
              .length;
          final pending = activeStops
              .where(
                (pickup) =>
                    pickup['status'] == 'scheduled' ||
                    pickup['status'] == 'in_progress',
              )
              .length;
          final missed = activeStops
              .where((pickup) => pickup['status'] == 'missed')
              .toList();
          final progress = activeStops.isEmpty
              ? 0.0
              : completed / activeStops.length;

          return StreamBuilder<Map<String, dynamic>?>(
            stream: _activeShiftStream,
            builder: (context, shiftSnapshot) {
              if (shiftSnapshot.hasError) {
                return _messageState(
                  'Unable to load shift status: ${shiftSnapshot.error}',
                );
              }
              final shiftActive = shiftSnapshot.data?['status'] == 'active';

              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _shiftCard(shiftActive),
                  const SizedBox(height: 16),
                  _progressCard(
                    completed: completed,
                    pending: pending,
                    missed: missed.length,
                    progress: progress,
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Assigned locations',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 10),
                  CollectorRouteMap(
                    pickups: activeStops,
                    onPickupTap: _showPickupDetails,
                    collectorLatitude: _numberValue(
                      shiftSnapshot.data?['latitude'],
                    ),
                    collectorLongitude: _numberValue(
                      shiftSnapshot.data?['longitude'],
                    ),
                  ),
                  const SizedBox(height: 20),
                  if (nextStop != null) ...[
                    Text(
                      'Next household',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    _pickupCard(nextStop, isNext: true),
                    const SizedBox(height: 20),
                  ],
                  _stopSection(
                    title: 'Pending',
                    icon: Icons.schedule,
                    pickups: activeStops
                        .where(
                          (pickup) =>
                              pickup['status'] == 'scheduled' ||
                              pickup['status'] == 'in_progress',
                        )
                        .toList(),
                    emptyMessage: 'No pending households.',
                  ),
                  _stopSection(
                    title: 'Missed',
                    icon: Icons.warning_amber_outlined,
                    pickups: missed,
                    emptyMessage: 'No missed households.',
                  ),
                  _stopSection(
                    title: 'Completed',
                    icon: Icons.check_circle_outline,
                    pickups: activeStops
                        .where((pickup) => pickup['status'] == 'completed')
                        .toList(),
                    emptyMessage: 'No completed households yet.',
                  ),
                  if (activeStops.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Text(
                        'No locations are assigned to your account yet.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _shiftCard(bool isActive) {
    return Card(
      color: isActive ? AppColors.softGreen : Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(
              isActive ? Icons.location_on : Icons.location_off_outlined,
              color: isActive ? AppColors.primaryGreen : Colors.grey,
              size: 28,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isActive ? 'Shift in progress' : 'Shift not started',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isActive
                        ? 'Location sharing is active.'
                        : 'Start a shift to share your live location.',
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            FilledButton(
              onPressed: isActive ? _endShift : _startShift,
              child: Text(isActive ? 'End shift' : 'Start shift'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _progressCard({
    required int completed,
    required int pending,
    required int missed,
    required double progress,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Route progress',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                Text('${(progress * 100).round()}%'),
              ],
            ),
            const SizedBox(height: 10),
            LinearProgressIndicator(value: progress),
            const SizedBox(height: 12),
            Wrap(
              spacing: 16,
              runSpacing: 8,
              children: [
                _countLabel('Completed', completed, AppColors.primaryGreen),
                _countLabel('Pending', pending, Colors.orange.shade700),
                _countLabel('Missed', missed, Colors.red.shade700),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _countLabel(String label, int count, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircleAvatar(radius: 5, backgroundColor: color),
        const SizedBox(width: 6),
        Text('$label: $count'),
      ],
    );
  }

  Widget _stopSection({
    required String title,
    required IconData icon,
    required List<Map<String, dynamic>> pickups,
    required String emptyMessage,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: ExpansionTile(
        initiallyExpanded: title == 'Pending',
        leading: Icon(icon),
        title: Text('$title (${pickups.length})'),
        children: pickups.isEmpty
            ? [ListTile(title: Text(emptyMessage))]
            : pickups.map((pickup) => _pickupCard(pickup)).toList(),
      ),
    );
  }

  Widget _pickupCard(Map<String, dynamic> pickup, {bool isNext = false}) {
    final status = pickup['status'] as String? ?? 'scheduled';
    final address = pickup['address'] as String? ?? 'Address not provided';
    final landmark = pickup['landmark'] as String? ?? '';
    final canStart = status == 'scheduled';
    final canComplete = status == 'in_progress';
    final canMiss = status == 'scheduled' || status == 'in_progress';

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(_statusIcon(status), color: _statusColor(status)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${pickup['wasteType'] ?? 'Waste'} pickup',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                if (isNext)
                  const Chip(
                    label: Text('Next stop'),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(address),
            if (landmark.isNotEmpty)
              Text(
                'Landmark: $landmark',
                style: TextStyle(color: Colors.grey.shade700),
              ),
            const SizedBox(height: 4),
            Text(
              _statusLabel(status),
              style: TextStyle(
                color: _statusColor(status),
                fontWeight: FontWeight.w600,
              ),
            ),
            if (canStart || canComplete || canMiss) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  if (canStart)
                    FilledButton.tonal(
                      onPressed: () => _changeStatus(pickup, 'in_progress'),
                      child: const Text('Start stop'),
                    ),
                  if (canComplete)
                    FilledButton(
                      onPressed: () => _changeStatus(pickup, 'completed'),
                      child: const Text('Complete stop'),
                    ),
                  if (canMiss)
                    TextButton(
                      onPressed: () => _changeStatus(pickup, 'missed'),
                      child: const Text('Mark missed'),
                    ),
                  OutlinedButton.icon(
                    onPressed: () => _navigateToPickup(pickup),
                    icon: const Icon(Icons.directions, size: 18),
                    label: const Text('Navigate'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _messageState(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(message, textAlign: TextAlign.center),
      ),
    );
  }
}

class CollectorRouteMap extends StatefulWidget {
  const CollectorRouteMap({
    super.key,
    required this.pickups,
    required this.onPickupTap,
    this.collectorLatitude,
    this.collectorLongitude,
  });

  final List<Map<String, dynamic>> pickups;
  final ValueChanged<Map<String, dynamic>> onPickupTap;
  final double? collectorLatitude;
  final double? collectorLongitude;

  @override
  State<CollectorRouteMap> createState() => _CollectorRouteMapState();
}

class _CollectorRouteMapState extends State<CollectorRouteMap> {
  static const _accessToken = String.fromEnvironment('ACCESS_TOKEN');
  static const _ndola = (-12.9587, 28.6366);
  bool get _supportsMap =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  CircleAnnotationManager? _annotationManager;
  MapboxMap? _mapboxMap;
  bool _renderingMarkers = false;
  bool _renderMarkersAgain = false;
  bool _centeredOnCollectorLocation = false;

  @override
  void initState() {
    super.initState();
    if (_supportsMap && _accessToken.isNotEmpty) {
      MapboxOptions.setAccessToken(_accessToken);
    }
  }

  @override
  void didUpdateWidget(covariant CollectorRouteMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    unawaited(_renderMarkers());
    if (oldWidget.collectorLatitude == null &&
        widget.collectorLatitude != null &&
        !_hasPickupCoordinates) {
      unawaited(_centerOnCollectorLocation());
    }
  }

  Future<void> _onMapCreated(MapboxMap map) async {
    try {
      _mapboxMap = map;
      _centeredOnCollectorLocation =
          !_hasPickupCoordinates && widget.collectorLatitude != null;
      _annotationManager = await map.annotations
          .createCircleAnnotationManager();
      _annotationManager!.tapEvents(
        onTap: (annotation) {
          if (annotation.customData?['collector'] == true) return;
          final pickupId = annotation.customData?['pickupId'];
          for (final pickup in widget.pickups) {
            if (pickup['id'] == pickupId) {
              widget.onPickupTap(pickup);
              break;
            }
          }
        },
      );
      await _renderMarkers();
    } catch (error) {
      _showMapError('Could not initialize the route map: $error');
    }
  }

  bool get _hasPickupCoordinates => widget.pickups.any(
    (pickup) =>
        _numberValue(pickup['latitude']) != null &&
        _numberValue(pickup['longitude']) != null,
  );

  Future<void> _centerOnCollectorLocation() async {
    final map = _mapboxMap;
    final latitude = widget.collectorLatitude;
    final longitude = widget.collectorLongitude;
    if (map == null ||
        latitude == null ||
        longitude == null ||
        _centeredOnCollectorLocation) {
      return;
    }
    try {
      await map.setCamera(
        CameraOptions(
          center: Point(coordinates: Position(longitude, latitude)),
          zoom: 13,
        ),
      );
      _centeredOnCollectorLocation = true;
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not center the route map: $error')),
        );
      }
    }
  }

  Future<void> _renderMarkers() async {
    final manager = _annotationManager;
    if (manager == null) return;
    if (_renderingMarkers) {
      _renderMarkersAgain = true;
      return;
    }
    _renderingMarkers = true;
    try {
      do {
        _renderMarkersAgain = false;
        await manager.deleteAll();
        final pickups = widget.pickups;
        for (final pickup in pickups) {
          final latitude = _numberValue(pickup['latitude']);
          final longitude = _numberValue(pickup['longitude']);
          if (latitude == null || longitude == null) continue;
          await manager.create(
            CircleAnnotationOptions(
              geometry: Point(coordinates: Position(longitude, latitude)),
              circleRadius: 9,
              circleColor: _statusColor(
                pickup['status'] as String? ?? 'scheduled',
              ).toARGB32(),
              circleStrokeColor: Colors.white.toARGB32(),
              circleStrokeWidth: 2,
              customData: {'pickupId': pickup['id'] as String},
            ),
          );
        }
        final collectorLatitude = widget.collectorLatitude;
        final collectorLongitude = widget.collectorLongitude;
        if (collectorLatitude != null && collectorLongitude != null) {
          await manager.create(
            CircleAnnotationOptions(
              geometry: Point(
                coordinates: Position(collectorLongitude, collectorLatitude),
              ),
              circleRadius: 12,
              circleColor: Colors.blue.shade800.toARGB32(),
              circleStrokeColor: Colors.white.toARGB32(),
              circleStrokeWidth: 3,
              customData: {'collector': true},
            ),
          );
        }
      } while (_renderMarkersAgain);
    } catch (error) {
      _showMapError('Could not display route markers: $error');
    } finally {
      _renderingMarkers = false;
    }
  }

  void _showMapError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final coordinatePickup = widget.pickups
        .cast<Map<String, dynamic>?>()
        .firstWhere(
          (pickup) =>
              _numberValue(pickup?['latitude']) != null &&
              _numberValue(pickup?['longitude']) != null,
          orElse: () => null,
        );
    final centerLat =
        _numberValue(coordinatePickup?['latitude']) ??
        widget.collectorLatitude ??
        _ndola.$1;
    final centerLng =
        _numberValue(coordinatePickup?['longitude']) ??
        widget.collectorLongitude ??
        _ndola.$2;
    final hasCoordinates =
        coordinatePickup != null ||
        (widget.collectorLatitude != null && widget.collectorLongitude != null);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 260,
            width: double.infinity,
            child: !_supportsMap
                ? _mapMessage('The route map is available on Android and iOS.')
                : _accessToken.isEmpty
                ? _mapMessage(
                    'Configure ACCESS_TOKEN to display the route map.',
                  )
                : MapWidget(
                    // ignore: deprecated_member_use
                    cameraOptions: CameraOptions(
                      center: Point(
                        coordinates: Position(centerLng, centerLat),
                      ),
                      zoom: hasCoordinates ? 13 : 11,
                    ),
                    onMapCreated: _onMapCreated,
                  ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
              hasCoordinates
                  ? 'Tap a colored marker for pickup details. The blue marker shows your location. Stops without shared coordinates appear in the list.'
                  : 'No assigned pickups have shared map coordinates yet.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }

  Widget _mapMessage(String message) {
    return Container(
      color: AppColors.softGreen,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(20),
      child: Text(message, textAlign: TextAlign.center),
    );
  }
}

int _comparePickups(Map<String, dynamic> first, Map<String, dynamic> second) {
  final firstDate = first['date'];
  final secondDate = second['date'];
  final firstTime = firstDate is Timestamp
      ? firstDate.toDate()
      : DateTime(2100);
  final secondTime = secondDate is Timestamp
      ? secondDate.toDate()
      : DateTime(2100);
  return firstTime.compareTo(secondTime);
}

double? _numberValue(Object? value) =>
    value is num ? value.toDouble() : double.tryParse(value?.toString() ?? '');

String _statusLabel(String status) {
  if (status.isEmpty) return 'Unknown';
  return status
      .replaceAll('_', ' ')
      .split(' ')
      .map((word) {
        if (word.isEmpty) return word;
        return '${word[0].toUpperCase()}${word.substring(1)}';
      })
      .join(' ');
}

IconData _statusIcon(String status) => switch (status) {
  'in_progress' => Icons.local_shipping_outlined,
  'completed' => Icons.check_circle_outline,
  'missed' => Icons.warning_amber_outlined,
  _ => Icons.location_on_outlined,
};

Color _statusColor(String status) => switch (status) {
  'in_progress' => Colors.blue.shade700,
  'completed' => AppColors.primaryGreen,
  'missed' => Colors.red.shade700,
  _ => Colors.orange.shade700,
};
