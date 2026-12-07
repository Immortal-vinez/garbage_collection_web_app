import 'package:flutter/material.dart';
import 'package:garbage_collection_app/constants/app_colors.dart';
import 'package:provider/provider.dart';
import 'package:garbage_collection_app/providers/location_provider.dart';
import 'package:shimmer/shimmer.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:google_fonts/google_fonts.dart';

class UserLocationWidget extends StatefulWidget {
  const UserLocationWidget({super.key});

  @override
  State<UserLocationWidget> createState() => _UserLocationWidgetState();
}

class _UserLocationWidgetState extends State<UserLocationWidget> {
  @override
  Widget build(BuildContext context) {
    final locationProvider = Provider.of<LocationProvider>(context);

    if (locationProvider.isLoading) {
      return Shimmer.fromColors(
        baseColor: Colors.grey[300]!,
        highlightColor: Colors.grey[100]!,
        child: Container(
          height: 20,
          width: double.infinity,
          decoration: BoxDecoration(color: Colors.grey[300]!),
        ),
      );
    }

    //  If no location yet, show "Set My Location" button
    if (locationProvider.currentAddress.isEmpty ||
        locationProvider.currentAddress == "Location Disabled" ||
        locationProvider.currentAddress.contains("Permission") ||
        locationProvider.currentAddress.contains("Error") ||
        locationProvider.currentAddress == "Address Not set") {
      return TextButton.icon(
        onPressed: () async {
          await locationProvider.getCurrentUserAddress(context);
        },
        icon: const Icon(Icons.my_location, color: AppColors.orange),
        label: Text(
          "Set My Location",
          style: GoogleFonts.quicksand(
            color: Colors.blueAccent,
            fontWeight: FontWeight.w500,
          ),
        ),
      );
    }

    //  Otherwise, show the fetched/saved address
    return Row(
      children: [
        const FaIcon(FontAwesomeIcons.locationDot, size: 14),
        const SizedBox(width: 5),
        Expanded(
          child: Text(
            locationProvider.currentAddress,
            style: GoogleFonts.quicksand(
              fontSize: 16,
              fontWeight: FontWeight.w400,
              color: Colors.black,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
