import 'package:flutter/material.dart';
import 'package:garbage_collection_app/constants/app_colors.dart';
import 'package:garbage_collection_app/services/pick_up_service.dart';
import 'package:garbage_collection_app/data/local_db.dart';
import 'package:intl/intl.dart';
import 'package:garbage_collection_app/data/local_auth.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:google_fonts/google_fonts.dart';

class PickUpScheduleDialog extends StatefulWidget {
  final Function() onSuccess;
  final PickUpService pickupService;

  const PickUpScheduleDialog({
    super.key,
    required this.onSuccess,
    required this.pickupService,
  });

  @override
  State<PickUpScheduleDialog> createState() => _PickUpScheduleDialogState();
}

class _PickUpScheduleDialogState extends State<PickUpScheduleDialog> {
  DateTime? selectedDate;
  TimeOfDay? selectedTime;
  String? wasteType;
  int? quantity;
  String? notes;
  bool isLoading = false;
  bool isAddressLoading = true;
  double? _sharedLatitude;
  double? _sharedLongitude;

  final addressController = TextEditingController();
  final landmarkController = TextEditingController();
  final quantityController = TextEditingController();
  final notesController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadUserAddress();
  }

  @override
  void dispose() {
    addressController.dispose();
    landmarkController.dispose();
    quantityController.dispose();
    notesController.dispose();
    super.dispose();
  }

  Future<void> _loadUserAddress() async {
    setState(() => isAddressLoading = true);

    try {
      final user = LocalAuth.instance.currentUser;
      if (user != null) {
        final doc = await LocalDatabase.instance
            .collection('users')
            .doc(user.uid)
            .get();
        final data = doc.data();
        if (data != null && data['address'] != null) {
          final addressData = data['address'];
          String formattedAddress = '';

          if (addressData is String) {
            formattedAddress = addressData;
          } else if (addressData is Map<String, dynamic>) {
            final street = addressData['street'] ?? '';
            final city = addressData['city'] ?? '';
            final zip = addressData['zip'] ?? '';
            final country = addressData['country'] ?? '';
            formattedAddress = [
              street,
              city,
              zip,
              country,
            ].where((e) => e.isNotEmpty).join(', ');
          }

          setState(() => addressController.text = formattedAddress);
        }
      }
    } catch (e) {
      debugPrint("Error loading address: $e");
    } finally {
      if (mounted) {
        setState(() => isAddressLoading = false);
      }
    }
  }

  Future<void> _useCurrentLocation() async {
    setState(() => isAddressLoading = true);

    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        permission = await Geolocator.requestPermission();
        if (permission != LocationPermission.always &&
            permission != LocationPermission.whileInUse) {
          throw Exception('Location permission denied');
        }
      }

      Position position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      _sharedLatitude = position.latitude;
      _sharedLongitude = position.longitude;
      List<Placemark> placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );

      if (placemarks.isNotEmpty) {
        final place = placemarks.first;
        final formattedAddress = [
          place.street,
          place.locality,
          place.postalCode,
          place.country,
        ].where((e) => e?.isNotEmpty ?? false).join(', ');
        setState(() => addressController.text = formattedAddress);
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not get location: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => isAddressLoading = false);
      }
    }
  }

  double _calculatePrice() {
    if (wasteType == null || quantity == null || quantity! <= 0) return 0.0;
    const pricePerBag = {'General': 5.0, 'Recyclable': 3.0, 'Organic': 7.0};
    return (pricePerBag[wasteType] ?? 0.0) * quantity!;
  }

  Future<void> _schedulePickup() async {
    setState(() => isLoading = true);
    try {
      final combinedDateTime = DateTime(
        selectedDate!.year,
        selectedDate!.month,
        selectedDate!.day,
        selectedTime!.hour,
        selectedTime!.minute,
      );
      final timeFrame = selectedTime!.format(context);

      await widget.pickupService.schedulePickup(
        date: combinedDateTime,
        timeFrame: timeFrame,
        address: addressController.text.trim(),
        wasteType: wasteType!,
        quantity: quantity!,
        price: _calculatePrice(),
        notes: notes,
        landmark: landmarkController.text.trim(),
        latitude: _sharedLatitude,
        longitude: _sharedLongitude,
      );

      if (mounted) {
        Navigator.pop(context);
        widget.onSuccess();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
    if (mounted) setState(() => isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    final price = _calculatePrice();

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.9,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.2),
              blurRadius: 30,
              offset: const Offset(0, 10),
              spreadRadius: 2,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Stack(
            children: [
              // Decorative gradient header
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 100,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        AppColors.orange,
                        AppColors.orange.withValues(alpha: 0.7),
                      ],
                    ),
                  ),
                ),
              ),
              // Decorative circles
              Positioned(
                top: -40,
                right: -40,
                child: Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              Positioned(
                top: 20,
                left: -30,
                child: Container(
                  width: 70,
                  height: 70,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    shape: BoxShape.circle,
                  ),
                ),
              ),

              // Content
              SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Header
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.delete_outline,
                              color: Colors.white,
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              "Schedule a Pickup",
                              style: GoogleFonts.nunito(
                                fontWeight: FontWeight.w700,
                                fontSize: 20,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Date Picker
                      _buildModernPicker(
                        icon: Icons.calendar_today,
                        label: selectedDate == null
                            ? "Select Date"
                            : DateFormat('MMM dd, yyyy').format(selectedDate!),
                        isSelected: selectedDate != null,
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: DateTime.now().add(
                              const Duration(days: 1),
                            ),
                            firstDate: DateTime.now(),
                            lastDate: DateTime.now().add(
                              const Duration(days: 30),
                            ),
                            builder: (context, child) {
                              return Theme(
                                data: Theme.of(context).copyWith(
                                  colorScheme: ColorScheme.light(
                                    primary: AppColors.orange,
                                    onPrimary: Colors.white,
                                    surface: Colors.white,
                                    onSurface: Colors.black,
                                  ),
                                ),
                                child: child!,
                              );
                            },
                          );
                          if (picked != null) {
                            setState(() => selectedDate = picked);
                          }
                        },
                      ),
                      const SizedBox(height: 12),

                      // Time Picker
                      _buildModernPicker(
                        icon: Icons.access_time,
                        label: selectedTime == null
                            ? "Select Time"
                            : selectedTime!.format(context),
                        isSelected: selectedTime != null,
                        onTap: () async {
                          final picked = await showTimePicker(
                            context: context,
                            initialTime: TimeOfDay.now(),
                            builder: (context, child) {
                              return Theme(
                                data: Theme.of(context).copyWith(
                                  colorScheme: ColorScheme.light(
                                    primary: AppColors.orange,
                                    onPrimary: Colors.white,
                                    surface: Colors.white,
                                    onSurface: Colors.black,
                                  ),
                                ),
                                child: child!,
                              );
                            },
                          );
                          if (picked != null) {
                            setState(() => selectedTime = picked);
                          }
                        },
                      ),
                      const SizedBox(height: 20),

                      // Divider
                      Container(height: 1, color: Colors.grey[200]),
                      const SizedBox(height: 20),

                      // Address field with location button
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: TextField(
                              controller: addressController,
                              enabled: !isAddressLoading,
                              decoration: InputDecoration(
                                labelText: 'Address',
                                labelStyle: GoogleFonts.nunito(
                                  color: Colors.grey[600],
                                  fontSize: 14,
                                ),
                                hintText: 'Enter your address',
                                hintStyle: GoogleFonts.nunito(
                                  color: Colors.grey[400],
                                  fontSize: 14,
                                ),
                                prefixIcon: Icon(
                                  Icons.home_outlined,
                                  color: AppColors.orange,
                                  size: 22,
                                ),
                                suffixIcon: isAddressLoading
                                    ? Padding(
                                        padding: const EdgeInsets.all(12.0),
                                        child: SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: AppColors.orange,
                                          ),
                                        ),
                                      )
                                    : null,
                                filled: true,
                                fillColor: Colors.grey[50],
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide.none,
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(
                                    color: Colors.grey[200]!,
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(
                                    color: AppColors.orange,
                                    width: 2,
                                  ),
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 14,
                                ),
                              ),
                              style: GoogleFonts.nunito(
                                fontSize: 14,
                                color: Colors.grey[800],
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            height: 52,
                            width: 52,
                            decoration: BoxDecoration(
                              color: AppColors.orange.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: AppColors.orange.withValues(alpha: 0.2),
                              ),
                            ),
                            child: IconButton(
                              icon: isAddressLoading
                                  ? SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: AppColors.orange,
                                      ),
                                    )
                                  : Icon(
                                      Icons.my_location,
                                      color: AppColors.orange,
                                      size: 22,
                                    ),
                              onPressed: isAddressLoading
                                  ? null
                                  : _useCurrentLocation,
                              tooltip: 'Use Current Location',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      TextField(
                        controller: landmarkController,
                        decoration: InputDecoration(
                          labelText: 'Landmark (optional)',
                          prefixIcon: Icon(
                            Icons.place_outlined,
                            color: AppColors.orange,
                            size: 22,
                          ),
                          filled: true,
                          fillColor: Colors.grey[50],
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: Colors.grey[200]!),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(
                              color: AppColors.orange,
                              width: 2,
                            ),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                        ),
                        style: GoogleFonts.nunito(
                          fontSize: 14,
                          color: Colors.grey[800],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Waste Type Dropdown
                      DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: wasteType,
                        hint: Text(
                          "Select Waste Type",
                          style: GoogleFonts.nunito(
                            color: Colors.grey[500],
                            fontSize: 14,
                          ),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'General',
                            child: Text('General Waste'),
                          ),
                          DropdownMenuItem(
                            value: 'Recyclable',
                            child: Text('Recyclable Waste'),
                          ),
                          DropdownMenuItem(
                            value: 'Organic',
                            child: Text('Organic Waste'),
                          ),
                        ],
                        onChanged: (val) => setState(() => wasteType = val),
                        decoration: InputDecoration(
                          prefixIcon: Icon(
                            Icons.delete_outline,
                            color: AppColors.orange,
                            size: 22,
                          ),
                          filled: true,
                          fillColor: Colors.grey[50],
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: Colors.grey[200]!),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(
                              color: AppColors.orange,
                              width: 2,
                            ),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 4,
                          ),
                        ),
                        dropdownColor: Colors.white,
                        icon: Icon(
                          Icons.arrow_drop_down,
                          color: AppColors.orange,
                        ),
                        style: GoogleFonts.nunito(
                          fontSize: 14,
                          color: Colors.grey[800],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Quantity
                      TextField(
                        controller: quantityController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'Quantity (bags)',
                          labelStyle: GoogleFonts.nunito(
                            color: Colors.grey[600],
                            fontSize: 14,
                          ),
                          prefixIcon: Icon(
                            Icons.shopping_bag_outlined,
                            color: AppColors.orange,
                            size: 22,
                          ),
                          filled: true,
                          fillColor: Colors.grey[50],
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: Colors.grey[200]!),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(
                              color: AppColors.orange,
                              width: 2,
                            ),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                        ),
                        style: GoogleFonts.nunito(
                          fontSize: 14,
                          color: Colors.grey[800],
                        ),
                        onChanged: (val) =>
                            setState(() => quantity = int.tryParse(val)),
                      ),
                      const SizedBox(height: 12),

                      // Notes
                      TextField(
                        controller: notesController,
                        decoration: InputDecoration(
                          labelText: 'Notes (optional)',
                          labelStyle: GoogleFonts.nunito(
                            color: Colors.grey[600],
                            fontSize: 14,
                          ),
                          prefixIcon: Icon(
                            Icons.note_alt_outlined,
                            color: AppColors.orange,
                            size: 22,
                          ),
                          filled: true,
                          fillColor: Colors.grey[50],
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: Colors.grey[200]!),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(
                              color: AppColors.orange,
                              width: 2,
                            ),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                        ),
                        style: GoogleFonts.nunito(
                          fontSize: 14,
                          color: Colors.grey[800],
                        ),
                        onChanged: (val) => setState(() => notes = val),
                      ),
                      const SizedBox(height: 16),

                      // Price Card
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              AppColors.orange.withValues(alpha: 0.1),
                              AppColors.orange.withValues(alpha: 0.05),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.orange.withValues(alpha: 0.2),
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppColors.orange.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(
                                Icons.attach_money,
                                color: AppColors.orange,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Estimated Price',
                                    style: GoogleFonts.nunito(
                                      fontSize: 12,
                                      color: Colors.grey[600],
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  Text(
                                    'ZMW ${price.toStringAsFixed(2)}',
                                    style: GoogleFonts.nunito(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 18,
                                      color: AppColors.orange,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (price > 0)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.orange.withValues(
                                    alpha: 0.15,
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  '$quantity bags',
                                  style: GoogleFonts.nunito(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.orange,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Actions
                      OverflowBar(
                        alignment: MainAxisAlignment.spaceBetween,
                        overflowAlignment: OverflowBarAlignment.center,
                        spacing: 12,
                        overflowSpacing: 8,
                        children: [
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                                side: BorderSide(color: Colors.grey[300]!),
                              ),
                            ),
                            child: Text(
                              "Cancel",
                              style: GoogleFonts.nunito(
                                fontWeight: FontWeight.w600,
                                fontSize: 16,
                                color: Colors.grey[600],
                              ),
                            ),
                          ),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.orange,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              elevation: 0,
                              disabledBackgroundColor: Colors.grey[300],
                            ),
                            onPressed:
                                !isAddressLoading &&
                                    selectedDate != null &&
                                    selectedTime != null &&
                                    addressController.text.isNotEmpty &&
                                    wasteType != null &&
                                    quantity != null &&
                                    quantity! > 0 &&
                                    !isLoading
                                ? _schedulePickup
                                : null,
                            child: isLoading
                                ? const SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Text(
                                    "Confirm Pickup",
                                    style: GoogleFonts.nunito(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 16,
                                    ),
                                  ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildModernPicker({
    required IconData icon,
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.orange.withValues(alpha: 0.05)
              : Colors.grey[50],
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppColors.orange : Colors.grey[200]!,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: isSelected ? AppColors.orange : Colors.grey[400],
              size: 22,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: GoogleFonts.nunito(
                  color: isSelected ? Colors.grey[800] : Colors.grey[500],
                  fontSize: 14,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
            Icon(
              Icons.arrow_forward_ios,
              color: isSelected ? AppColors.orange : Colors.grey[400],
              size: 14,
            ),
          ],
        ),
      ),
    );
  }
}
