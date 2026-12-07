import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:garbage_collection_app/constants/app_colors.dart';
import 'package:garbage_collection_app/providers/location_provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';
import 'package:provider/provider.dart';

class LocationMapWidget extends StatefulWidget {
  const LocationMapWidget({super.key});

  @override
  State<LocationMapWidget> createState() => _LocationMapWidgetState();
}

class _LocationMapWidgetState extends State<LocationMapWidget> {
  static const _accessToken = String.fromEnvironment('ACCESS_TOKEN');
  static const _ndolaLatitude = -12.9587;
  static const _ndolaLongitude = 28.6366;

  bool get _supportsMap =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  void initState() {
    super.initState();
    if (_supportsMap && _accessToken.isNotEmpty) {
      MapboxOptions.setAccessToken(_accessToken);
    }
  }

  @override
  Widget build(BuildContext context) {
    final location = context.watch<LocationProvider>();
    final hasLocation =
        location.currentLatitude != null && location.currentLongitude != null;
    final latitude = location.currentLatitude ?? _ndolaLatitude;
    final longitude = location.currentLongitude ?? _ndolaLongitude;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Collection Map',
            style: GoogleFonts.nunito(
              fontWeight: FontWeight.w800,
              fontSize: 18,
              color: AppColors.charcoal,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            hasLocation
                ? 'Centered on your saved location'
                : 'Showing the Ndola service area',
            style: GoogleFonts.nunito(
              fontSize: 12,
              color: AppColors.mutedText,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(
              height: 220,
              width: double.infinity,
              child: !_supportsMap
                  ? _buildUnavailableMessage(
                      'The map is available in the Android and iOS apps.',
                    )
                  : _accessToken.isEmpty
                  ? _buildUnavailableMessage(
                      'Configure a Mapbox access token to load the map.',
                    )
                  : MapWidget(
                      key: ValueKey('$latitude,$longitude'),
                      // ignore: deprecated_member_use
                      cameraOptions: CameraOptions(
                        center: Point(
                          coordinates: Position(longitude, latitude),
                        ),
                        zoom: hasLocation ? 14 : 11,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUnavailableMessage(String message) {
    return Container(
      color: AppColors.softGreen,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(20),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: GoogleFonts.nunito(
          color: AppColors.darkGreen,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
