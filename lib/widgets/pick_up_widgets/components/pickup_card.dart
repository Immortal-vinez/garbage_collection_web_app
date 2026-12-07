import 'package:flutter/material.dart';
import 'package:garbage_collection_app/widgets/pick_up_widgets/components/pick_helpers.dart';
import 'package:intl/intl.dart';
import 'package:garbage_collection_app/constants/app_colors.dart';
import 'package:shimmer/shimmer.dart';
import 'package:google_fonts/google_fonts.dart';

class PickupCard extends StatelessWidget {
  final String id;
  final DateTime date;
  final String address;
  final String timeFrame;
  final String wasteType;
  final int quantity;
  final String notes;
  final double price;
  final bool isLoading;
  final Function(String) onCancel;

  const PickupCard({
    super.key,
    required this.id,
    required this.date,
    required this.address,
    required this.timeFrame,
    required this.wasteType,
    required this.quantity,
    required this.notes,
    required this.price,
    required this.isLoading,
    required this.onCancel,
  });

  String truncate(String text, int limit) {
    if (text.length <= limit) return text;
    return "${text.substring(0, limit)}...";
  }

  Color _getWasteTypeColor(String type) {
    switch (type.toLowerCase()) {
      case 'organic':
        return Colors.green;
      case 'recyclable':
        return Colors.blue;
      case 'general':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  IconData _getWasteTypeIcon(String type) {
    switch (type.toLowerCase()) {
      case 'organic':
        return Icons.eco;
      case 'recyclable':
        return Icons.recycling;
      case 'general':
        return Icons.delete_outline;
      default:
        return Icons.warning;
    }
  }

  Widget _buildShimmer({double width = double.infinity, double height = 16}) {
    return Shimmer.fromColors(
      baseColor: Colors.grey[300]!,
      highlightColor: Colors.grey[100]!,
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
  }

  Widget _buildInfoRow(
    IconData icon,
    String label,
    String value, {
    bool isLast = false,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 10),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 16, color: Colors.white),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: GoogleFonts.nunito(color: Colors.white, fontSize: 14),
                children: [
                  TextSpan(
                    text: '$label: ',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  TextSpan(
                    text: value,
                    style: const TextStyle(fontWeight: FontWeight.w400),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;

    return LayoutBuilder(
      builder: (context, constraints) {
        final cardWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;
        double w(double percent) => cardWidth * (percent / 100);
        double h(double percent) =>
            (screenHeight * (percent / 100)).clamp(4.0, 32.0);

        return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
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
      child: ClipRRect(
        borderRadius: BorderRadius.circular(15),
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

            // Main content
            Padding(
              padding: EdgeInsets.all(w(4)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header with status badge
                  Row(
                    children: [
                      if (!isLoading) ...[
                        Icon(Icons.schedule, color: Colors.white, size: 18),
                        const SizedBox(width: 6),
                        Text(
                          "Scheduled Pickup",
                          style: GoogleFonts.nunito(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                      const Spacer(),
                      if (!isLoading) ...[
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: w(3),
                            vertical: h(0.6),
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.calendar_today,
                                color: Colors.white,
                                size: 12,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                DateFormat('MMM dd').format(date),
                                style: GoogleFonts.nunito(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),

                  SizedBox(height: h(2)),

                  if (isLoading) ...[
                    _buildShimmer(width: w(50), height: h(2.5)),
                    SizedBox(height: h(1.5)),
                    _buildShimmer(width: w(60)),
                    SizedBox(height: h(1.5)),
                    _buildShimmer(width: w(70)),
                    SizedBox(height: h(1.5)),
                    _buildShimmer(width: w(40)),
                    SizedBox(height: h(1.5)),
                    _buildShimmer(width: w(50)),
                    SizedBox(height: h(2)),
                    _buildShimmer(width: w(30), height: h(4)),
                  ] else ...[
                    // Waste type badge
                    Row(
                      children: [
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: w(3),
                            vertical: h(0.5),
                          ),
                          decoration: BoxDecoration(
                            color: _getWasteTypeColor(
                              wasteType,
                            ).withValues(alpha: 0.3),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: _getWasteTypeColor(
                                wasteType,
                              ).withValues(alpha: 0.5),
                              width: 1,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                _getWasteTypeIcon(wasteType),
                                color: Colors.white,
                                size: 14,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                wasteType,
                                style: GoogleFonts.nunito(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Spacer(),
                        // Days remaining badge
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: w(3),
                            vertical: h(0.5),
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${calculateDaysRemaining(date)} days',
                            style: GoogleFonts.nunito(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),

                    SizedBox(height: h(2)),

                    // Info rows
                    _buildInfoRow(Icons.access_time, 'Time', timeFrame),
                    _buildInfoRow(
                      Icons.location_on,
                      'Address',
                      truncate(address, 25),
                    ),
                    _buildInfoRow(
                      Icons.shopping_bag,
                      'Quantity',
                      '$quantity bag${quantity == 1 ? '' : 's'}',
                    ),
                    _buildInfoRow(
                      Icons.attach_money,
                      'Price',
                      'ZMW ${price.toStringAsFixed(2)}',
                      isLast: true,
                    ),

                    SizedBox(height: h(2)),

                    // Cancel button
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: () => onCancel(id),
                                borderRadius: BorderRadius.circular(12),
                                child: Container(
                                  padding: EdgeInsets.symmetric(
                                    vertical: h(1.5),
                                    horizontal: w(4),
                                  ),
                                  child: Center(
                                    child: Text(
                                      "Cancel Pickup",
                                      style: GoogleFonts.nunito(
                                        color: AppColors.orange,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Container(
                          padding: EdgeInsets.all(h(1)),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.notifications_active,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
        );
      },
    );
  }
}
