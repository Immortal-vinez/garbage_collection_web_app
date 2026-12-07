import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:garbage_collection_app/data/local_auth.dart';
import 'package:garbage_collection_app/data/local_db.dart';
import 'package:geolocator/geolocator.dart';

class CollectorService {
  CollectorService({LocalDatabase? database, LocalAuth? auth})
    : _database = database ?? LocalDatabase.instance,
      _auth = auth ?? LocalAuth.instance;

  final LocalDatabase _database;
  final LocalAuth _auth;
  final StreamController<Object> _trackingErrors =
      StreamController<Object>.broadcast();
  StreamSubscription<Position>? _locationSubscription;
  bool _isShiftActive = false;

  Stream<Object> get trackingErrors => _trackingErrors.stream;

  String get _collectorId {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Sign in before starting a shift.');
    return user.uid;
  }

  Stream<List<Map<String, dynamic>>> watchAssignedPickups() {
    final collectorId = _collectorId;
    return _database
        .collection('pickups')
        .where('collectorId', isEqualTo: collectorId)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs.map((document) {
            return {...document.data(), 'id': document.id};
          }).toList(),
        );
  }

  Stream<Map<String, dynamic>?> watchActiveShift() {
    final collectorId = _collectorId;
    return _database
        .collection('collector_shifts')
        .where('collectorId', isEqualTo: collectorId)
        .where('status', isEqualTo: 'active')
        .limit(1)
        .snapshots()
        .map((snapshot) {
          if (snapshot.docs.isEmpty) return null;
          return snapshot.docs.first.data();
        });
  }

  Future<void> startShift() async {
    final collectorId = _collectorId;
    await _verifyBackgroundLocationPermission(requestIfDenied: true);

    await _database.collection('collector_shifts').doc(collectorId).set({
      'collectorId': collectorId,
      'status': 'active',
      'startedAt': FieldValue.serverTimestamp(),
      'endedAt': null,
    }, SetOptions(merge: true));

    _isShiftActive = true;
    await _startLocationUpdates(collectorId);
  }

  Future<void> resumeActiveShift() async {
    final collectorId = _collectorId;
    final shift = await _database
        .collection('collector_shifts')
        .doc(collectorId)
        .get();
    if (shift.data()?['status'] != 'active') return;
    await _verifyBackgroundLocationPermission(requestIfDenied: false);
    _isShiftActive = true;
    await _startLocationUpdates(collectorId);
  }

  Future<void> _verifyBackgroundLocationPermission({
    required bool requestIfDenied,
  }) async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw StateError('Turn on device location services to start a shift.');
    }

    var permission = await Geolocator.checkPermission();
    if (requestIfDenied && permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission != LocationPermission.always) {
      throw StateError(
        'Background shift tracking requires "Always" or "Allow all the time" '
        'location access. Enable it in app settings, then try again.',
      );
    }
  }

  Future<void> _startLocationUpdates(String collectorId) async {
    await _locationSubscription?.cancel();
    _locationSubscription =
        Geolocator.getPositionStream(
          locationSettings: _locationSettings(),
        ).listen(
          (position) => _saveLocation(collectorId, position),
          onError: _reportTrackingError,
        );
  }

  Future<void> endShift() async {
    final collectorId = _collectorId;
    _isShiftActive = false;
    await _locationSubscription?.cancel();
    _locationSubscription = null;
    final shift = await _database
        .collection('collector_shifts')
        .doc(collectorId)
        .get();
    if (shift.data()?['status'] != 'active') return;
    await _database.collection('collector_shifts').doc(collectorId).set({
      'collectorId': collectorId,
      'status': 'ended',
      'endedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> updatePickupStatus(
    String pickupId,
    String currentStatus,
    String nextStatus,
  ) async {
    if (!isCollectorPickupTransitionAllowed(currentStatus, nextStatus)) {
      throw StateError('That pickup status transition is not allowed.');
    }

    final update = <String, dynamic>{
      'status': nextStatus,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (nextStatus == 'in_progress') {
      update['startedAt'] = FieldValue.serverTimestamp();
    } else if (nextStatus == 'completed') {
      update['completedAt'] = FieldValue.serverTimestamp();
    } else if (nextStatus == 'missed') {
      update['missedAt'] = FieldValue.serverTimestamp();
    }
    await _database.collection('pickups').doc(pickupId).update(update);
  }

  Future<void> _saveLocation(String collectorId, Position position) async {
    if (!_isShiftActive) return;
    try {
      await _database.collection('collector_shifts').doc(collectorId).set({
        'collectorId': collectorId,
        'latitude': position.latitude,
        'longitude': position.longitude,
        'lastLocationAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (error) {
      _reportTrackingError(error);
    }
  }

  static bool isCollectorPickupTransitionAllowed(
    String currentStatus,
    String nextStatus,
  ) {
    return (currentStatus == 'scheduled' &&
            ['in_progress', 'completed', 'missed'].contains(nextStatus)) ||
        (currentStatus == 'in_progress' &&
            ['completed', 'missed'].contains(nextStatus));
  }

  void _reportTrackingError(Object error) {
    if (!_trackingErrors.isClosed) _trackingErrors.add(error);
  }

  LocationSettings _locationSettings() {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return AndroidSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 25,
        intervalDuration: const Duration(seconds: 30),
        foregroundNotificationConfig: const ForegroundNotificationConfig(
          notificationTitle: 'Collection shift active',
          notificationText: 'Your location is being shared with dispatch.',
          notificationChannelName: 'Active collection shift',
          setOngoing: true,
        ),
      );
    }
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      return AppleSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 25,
        allowBackgroundLocationUpdates: true,
        showBackgroundLocationIndicator: true,
      );
    }
    return const LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 25,
    );
  }

  Future<void> dispose() async {
    await _locationSubscription?.cancel();
    await _trackingErrors.close();
  }
}
