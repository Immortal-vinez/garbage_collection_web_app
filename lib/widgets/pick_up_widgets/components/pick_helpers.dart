import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:garbage_collection_app/constants/app_colors.dart';
import 'package:shimmer/shimmer.dart';
import 'package:google_fonts/google_fonts.dart';

double calculatePrice(String? wasteType, int? quantity) {
  if (wasteType == null || quantity == null || quantity <= 0) return 0.0;
  const pricePerBag = {'General': 15.0, 'Recyclable': 5.0, 'Organic': 20.0};
  return (pricePerBag[wasteType] ?? 0.0) * quantity;
}

String calculateDaysRemaining(DateTime pickupDate) {
  final now = DateTime.now();
  final difference = pickupDate.difference(now).inDays;
  if (difference < 0) return 'Passed';
  if (difference == 0) return 'Today';
  if (difference == 1) return 'Tomorrow';
  return '$difference days';
}

// Modern buildCard with gradient and shadow
Widget buildCard(Widget child) => Container(
  width: double.infinity,
  decoration: BoxDecoration(
    gradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        AppColors.orange.withValues(alpha: 0.9),
        AppColors.orange.withValues(alpha: 0.7),
      ],
    ),
    borderRadius: BorderRadius.circular(20),
    boxShadow: [
      BoxShadow(
        color: AppColors.orange.withValues(alpha: 0.3),
        blurRadius: 20,
        offset: const Offset(0, 8),
        spreadRadius: 2,
      ),
    ],
  ),
  padding: const EdgeInsets.all(20),
  child: ClipRRect(
    borderRadius: BorderRadius.circular(20),
    child: Stack(
      children: [
        // Decorative circles
        Positioned(
          top: -30,
          right: -30,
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
          bottom: -50,
          left: -50,
          child: Container(
            width: 150,
            height: 150,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.05),
              shape: BoxShape.circle,
            ),
          ),
        ),
        child,
      ],
    ),
  ),
);

// Modern TextField
Widget buildTextField({
  required TextEditingController controller,
  required String label,
  void Function(String)? onChanged,
  TextInputType keyboardType = TextInputType.text,
}) {
  return TextField(
    controller: controller,
    decoration: InputDecoration(
      labelText: label,
      labelStyle: GoogleFonts.nunito(color: Colors.grey[600], fontSize: 14),
      filled: true,
      fillColor: Colors.white,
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
        borderSide: BorderSide(color: AppColors.orange, width: 2),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    ),
    keyboardType: keyboardType,
    onChanged: onChanged,
    style: GoogleFonts.nunito(fontSize: 14, color: Colors.grey[800]),
  );
}

// Modern Waste Dropdown
Widget buildWasteDropdown(String? value, ValueChanged<String?> onChanged) {
  return DropdownButtonFormField<String>(
    initialValue: value,
    hint: Text(
      "Select Waste Type",
      style: GoogleFonts.nunito(color: Colors.grey[500], fontSize: 14),
    ),
    items: const [
      DropdownMenuItem(value: 'General', child: Text('General Waste')),
      DropdownMenuItem(value: 'Recyclable', child: Text('Recyclable Waste')),
      DropdownMenuItem(value: 'Organic', child: Text('Organic Waste')),
    ],
    onChanged: onChanged,
    decoration: InputDecoration(
      filled: true,
      fillColor: Colors.white,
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
        borderSide: BorderSide(color: AppColors.orange, width: 2),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    ),
    dropdownColor: Colors.white,
    style: GoogleFonts.nunito(fontSize: 14, color: Colors.grey[800]),
    icon: Icon(Icons.arrow_drop_down, color: AppColors.orange),
    selectedItemBuilder: (context) {
      return const [
        Text('General Waste'),
        Text('Recyclable Waste'),
        Text('Organic Waste'),
      ].map((item) {
        return Container(
          alignment: Alignment.centerLeft,
          child: Text(
            item.data!,
            style: GoogleFonts.nunito(fontSize: 14, color: Colors.grey[800]),
          ),
        );
      }).toList();
    },
  );
}

// Modern Date Picker
Widget buildDatePicker(
  BuildContext ctx,
  DateTime? selectedDate,
  ValueChanged<DateTime> onPicked,
) {
  return GestureDetector(
    onTap: () async {
      final picked = await showDatePicker(
        context: ctx,
        initialDate: DateTime.now().add(const Duration(days: 1)),
        firstDate: DateTime.now(),
        lastDate: DateTime.now().add(const Duration(days: 30)),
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
      if (picked != null) onPicked(picked);
    },
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Row(
        children: [
          Icon(Icons.calendar_today, color: AppColors.orange, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              selectedDate == null
                  ? "Select Date"
                  : DateFormat('MMM dd, yyyy').format(selectedDate),
              style: GoogleFonts.nunito(
                color: selectedDate == null
                    ? Colors.grey[500]
                    : Colors.grey[800],
                fontSize: 14,
              ),
            ),
          ),
          Icon(Icons.arrow_drop_down, color: Colors.grey[400]),
        ],
      ),
    ),
  );
}

// Modern Time Picker
Widget buildTimePicker(
  BuildContext ctx,
  TimeOfDay? selectedTime,
  ValueChanged<TimeOfDay> onPicked,
) {
  return GestureDetector(
    onTap: () async {
      final picked = await showTimePicker(
        context: ctx,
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
      if (picked != null) onPicked(picked);
    },
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Row(
        children: [
          Icon(Icons.access_time, color: AppColors.orange, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              selectedTime == null ? "Select Time" : selectedTime.format(ctx),
              style: GoogleFonts.nunito(
                color: selectedTime == null
                    ? Colors.grey[500]
                    : Colors.grey[800],
                fontSize: 14,
              ),
            ),
          ),
          Icon(Icons.arrow_drop_down, color: Colors.grey[400]),
        ],
      ),
    ),
  );
}

// Modern Error Card
Widget buildErrorCard() => buildCard(
  Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.error_outline,
          color: Colors.white.withValues(alpha: 0.8),
          size: 48,
        ),
        const SizedBox(height: 12),
        Text(
          'Error loading pickup data',
          style: GoogleFonts.nunito(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Please try again later',
          style: GoogleFonts.nunito(
            color: Colors.white.withValues(alpha: 0.7),
            fontSize: 14,
          ),
        ),
      ],
    ),
  ),
);

// Modern Invalid Card
Widget buildInvalidCard() => buildCard(
  Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.warning_amber_rounded,
          color: Colors.white.withValues(alpha: 0.8),
          size: 48,
        ),
        const SizedBox(height: 12),
        Text(
          'Invalid pickup data',
          style: GoogleFonts.nunito(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  ),
);

// Modern Empty Card
Widget buildEmptyCard({
  required BuildContext context,
  required bool isLoading,
  required VoidCallback onSchedule,
}) => buildCard(
  Column(
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      const SizedBox(height: 20),
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.15),
          shape: BoxShape.circle,
        ),
        child: isLoading
            ? Shimmer.fromColors(
                baseColor: Colors.grey[300]!,
                highlightColor: Colors.grey[100]!,
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                ),
              )
            : Image.asset('assets/images/garbage2.png', height: 80, width: 80),
      ),
      const SizedBox(height: 20),
      Text(
        'No Scheduled Pickup',
        style: GoogleFonts.nunito(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
      ),
      const SizedBox(height: 4),
      Text(
        'Schedule your first pickup today',
        style: GoogleFonts.nunito(
          color: Colors.white.withValues(alpha: 0.7),
          fontSize: 14,
        ),
      ),
      const SizedBox(height: 24),
      GestureDetector(
        onTap: isLoading ? null : onSchedule,
        child: Container(
          height: 50,
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Center(
            child: isLoading
                ? SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.orange,
                    ),
                  )
                : Text(
                    "Schedule Pickup",
                    style: GoogleFonts.nunito(
                      color: AppColors.orange,
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                      letterSpacing: 0.5,
                    ),
                  ),
          ),
        ),
      ),
      const SizedBox(height: 20),
    ],
  ),
);

// Modern Shimmer Card
Widget buildShimmerCard() => Container(
  width: double.infinity,
  decoration: BoxDecoration(
    gradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Colors.grey[300]!, Colors.grey[200]!],
    ),
    borderRadius: BorderRadius.circular(20),
  ),
  padding: const EdgeInsets.all(20),
  child: Shimmer.fromColors(
    baseColor: Colors.grey[300]!,
    highlightColor: Colors.grey[100]!,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header shimmer
        Container(
          width: 150,
          height: 20,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        const SizedBox(height: 16),
        // Info rows shimmer
        ...List.generate(
          5,
          (index) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Container(
              width: double.infinity,
              height: 16,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        // Button shimmer
        Container(
          width: double.infinity,
          height: 50,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ],
    ),
  ),
);
