import 'package:flutter/material.dart';
import 'package:garbage_collection_app/constants/app_colors.dart';
import 'package:garbage_collection_app/models/waste_category_model.dart';
import 'package:garbage_collection_app/services/account_service.dart';
import 'package:google_fonts/google_fonts.dart';

class CategoriesWidget extends StatefulWidget {
  const CategoriesWidget({super.key});

  @override
  State<CategoriesWidget> createState() => _CategoriesWidgetState();
}

class _CategoriesWidgetState extends State<CategoriesWidget> {
  final Stream<List<WasteCategory>> _categoriesStream = AccountService()
      .watchWasteCategories();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Waste Categories",
            style: GoogleFonts.roboto(
              fontWeight: FontWeight.w700,
              color: AppColors.accentGrey,
              fontSize: 25,
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 80,
            child: StreamBuilder<List<WasteCategory>>(
              stream: _categoriesStream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(
                    child: Text('Unable to load waste categories.'),
                  );
                }
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return const Center(
                    child: Text('No waste categories available.'),
                  );
                }

                final categories = snapshot.data!;
                return ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: categories.length,
                  itemBuilder: (context, index) {
                    final category = categories[index];
                    return Padding(
                      padding: const EdgeInsets.only(right: 12.0),
                      child: Container(
                        width: 100,
                        decoration: BoxDecoration(
                          color: AppColors.cardGrey.withValues(alpha: 0.9),
                          borderRadius: BorderRadius.circular(5),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.1),
                              blurRadius: 6,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              _iconForCategory(category),
                              size: 32,
                              color: AppColors.tealAccent,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              category.name,
                              textAlign: TextAlign.center,
                              style: GoogleFonts.roboto(
                                fontWeight: FontWeight.w500,
                                color: AppColors.lightGreyText,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  IconData _iconForCategory(WasteCategory category) {
    switch (category.name.toLowerCase()) {
      case 'plastic':
        return Icons.delete_outline;
      case 'paper':
        return Icons.description_outlined;
      case 'organic':
        return Icons.eco_outlined;
      case 'metal':
        return Icons.hardware_outlined;
      case 'glass':
        return Icons.wine_bar_outlined;
      case 'e-waste':
        return Icons.devices_other_outlined;
      case 'textiles':
        return Icons.checkroom_outlined;
      case 'hazardous':
        return Icons.warning_amber_outlined;
      default:
        return Icons.recycling_outlined;
    }
  }
}
