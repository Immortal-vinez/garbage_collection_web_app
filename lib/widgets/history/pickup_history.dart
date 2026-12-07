import 'package:flutter/material.dart';
import 'package:garbage_collection_app/data/local_db.dart';
import 'package:garbage_collection_app/services/pick_up_service.dart';
import 'package:garbage_collection_app/widgets/history/loading_table_widget.dart';
import 'package:google_fonts/google_fonts.dart';

class PickupHistory extends StatelessWidget {
  PickupHistory({super.key});

  final pickupObj = PickUpService();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: pickupObj.getPickupHistoryStream(),
      builder: (context, snapshot) {
        // Loading state
        if (snapshot.connectionState == ConnectionState.waiting) {
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: LoadingTableWidget(),
          );
        }

        // Error state
        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error_outline, size: 50, color: Colors.red[300]),
                const SizedBox(height: 10),
                Text(
                  "Error loading pickup history",
                  style: GoogleFonts.oswald(fontSize: 15, color: Colors.red),
                ),
                Text(
                  snapshot.error.toString(),
                  style: GoogleFonts.oswald(fontSize: 12, color: Colors.grey),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          );
        }

        // No data state
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Center(
                child: Text(
                  "No pickup history found",
                  style: GoogleFonts.oswald(fontSize: 15, color: Colors.black),
                ),
              ),
            ],
          );
        }

        // Data loaded
        final pickups = snapshot.data!;

        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20.0),
            child: DataTable(
              headingRowColor: WidgetStateProperty.all(Colors.white),
              columns: [
                DataColumn(
                  label: Text(
                    "Date",
                    style: GoogleFonts.oswald(
                      fontSize: 15,
                      color: Colors.black,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                DataColumn(
                  label: Text(
                    "Waste Type",
                    style: GoogleFonts.oswald(
                      fontSize: 15,
                      color: Colors.black,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                DataColumn(
                  label: Text(
                    "Status",
                    style: GoogleFonts.oswald(
                      fontSize: 15,
                      color: Colors.black,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                DataColumn(
                  label: Text(
                    "Collection Time",
                    style: GoogleFonts.oswald(
                      fontSize: 15,
                      color: Colors.black,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                //cozt
                DataColumn(
                  label: Text(
                    "Cost",
                    style: GoogleFonts.oswald(
                      fontSize: 15,
                      color: Colors.black,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                DataColumn(
                  label: Text(
                    "Quantity",
                    style: GoogleFonts.oswald(
                      fontSize: 15,
                      color: Colors.black,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
              rows: pickups.map((pickup) {
                final rawDate = pickup['date'];
                final formattedDate = rawDate is Timestamp
                    ? "${rawDate.toDate().day}/${rawDate.toDate().month}/${rawDate.toDate().year}"
                    : 'N/A';
                final status = pickup['status'] as String? ?? '';
                final statusLabel = status.replaceAll('_', ' ');
                final statusColor = switch (status) {
                  'completed' => Colors.green,
                  'scheduled' => Colors.orange,
                  'in_progress' => Colors.blue,
                  'missed' => Colors.red,
                  'cancelled' => Colors.grey,
                  _ => Colors.grey,
                };

                return DataRow(
                  cells: [
                    DataCell(Text(formattedDate)),
                    DataCell(Text(pickup['wasteType'] ?? "")),
                    DataCell(
                      Text(
                        statusLabel,
                        style: TextStyle(
                          color: statusColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    DataCell(Text(pickup['timeFrame'] ?? "N/A")),
                    DataCell(Text(pickup['price']?.toString() ?? "N/A")),
                    DataCell(Text(pickup['quantity']?.toString() ?? "N/A")),
                  ],
                );
              }).toList(),
            ),
          ),
        );
      },
    );
  }
}
