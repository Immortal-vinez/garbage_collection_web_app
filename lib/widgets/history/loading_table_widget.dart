import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shimmer/shimmer.dart';

class LoadingTableWidget extends StatelessWidget {
  const LoadingTableWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return DataTable(
            headingRowColor: WidgetStateProperty.all(Colors.white),
            columns:  [
              DataColumn(label: Text("Date",
                 style:  GoogleFonts.oswald(
                  fontSize: 15, 
                  color: Colors.black,
                  fontWeight: FontWeight.w500,
                  ),
                )),
              DataColumn(label: Text(
                "Waste Type",
                style: GoogleFonts.oswald(
                      fontSize: 15,
                      color: Colors.black,
                      fontWeight: FontWeight.w500,
                  ),)),
              DataColumn(label: Text(
                "Status",
                style: GoogleFonts.oswald(
                      fontSize: 15,
                      color: Colors.black,
                      fontWeight: FontWeight.w500,
                  ),
                )),
            ],
            rows:[ DataRow(
                cells: [
                  DataCell(
                    Shimmer.fromColors(
                baseColor: Colors.grey[200]!,
                highlightColor: Colors.grey[100]!,
                child: Container(width: 70, height: 10, color: Colors.white),
              )
                  ),
                  DataCell(
                        Shimmer.fromColors(
                baseColor: Colors.grey[200]!,
                highlightColor: Colors.grey[100]!,
                child: Container(width: 55, height: 10, color: Colors.white),
              )
                  ),
                  DataCell(
                        Shimmer.fromColors(
                baseColor: Colors.grey[200]!,
                highlightColor: Colors.grey[100]!,
                child: Container(width: 40, height: 10, color: Colors.white),
              )
                  ),
                ],
              ),

              DataRow(
          cells: [
            DataCell(
              Shimmer.fromColors(
                baseColor: Colors.grey[200]!,
                highlightColor: Colors.grey[100]!,
                child: Container(width: 70, height: 10, color: Colors.white),
              ),
            ),
            DataCell(
              Shimmer.fromColors(
                baseColor: Colors.grey[200]!,
                highlightColor: Colors.grey[100]!,
                child: Container(width: 55, height: 10, color: Colors.white),
              ),
            ),
            DataCell(
              Shimmer.fromColors(
                baseColor: Colors.grey[200]!,
                highlightColor: Colors.grey[100]!,
                child: Container(width: 40, height: 10, color: Colors.white),
              ),
            ),
          ],
        ),

        DataRow(
          cells: [
            DataCell(
              Shimmer.fromColors(
                baseColor: Colors.grey[200]!,
                highlightColor: Colors.grey[100]!,
                child: Container(width: 70, height: 10, color: Colors.white),
              ),
            ),
            DataCell(
              Shimmer.fromColors(
                baseColor: Colors.grey[200]!,
                highlightColor: Colors.grey[100]!,
                child: Container(width: 55, height: 10, color: Colors.white),
              ),
            ),
            DataCell(
              Shimmer.fromColors(
                baseColor: Colors.grey[200]!,
                highlightColor: Colors.grey[100]!,
                child: Container(width: 40, height: 10, color: Colors.white),
              ),
            ),
          ],
        ),

        DataRow(
          cells: [
            DataCell(
              Shimmer.fromColors(
                baseColor: Colors.grey[200]!,
                highlightColor: Colors.grey[100]!,
                child: Container(width: 70, height: 10, color: Colors.white),
              ),
            ),
            DataCell(
              Shimmer.fromColors(
                baseColor: Colors.grey[200]!,
                highlightColor: Colors.grey[100]!,
                child: Container(width: 55, height: 10, color: Colors.white),
              ),
            ),
            DataCell(
              Shimmer.fromColors(
                baseColor: Colors.grey[200]!,
                highlightColor: Colors.grey[100]!,
                child: Container(width: 40, height: 10, color: Colors.white),
              ),
            ),
          ],
        ),

        DataRow(
          cells: [
            DataCell(
              Shimmer.fromColors(
                baseColor: Colors.grey[200]!,
                highlightColor: Colors.grey[100]!,
                child: Container(width: 70, height: 10, color: Colors.white),
              ),
            ),
            DataCell(
              Shimmer.fromColors(
                baseColor: Colors.grey[200]!,
                highlightColor: Colors.grey[100]!,
                child: Container(width: 55, height: 10, color: Colors.white),
              ),
            ),
            DataCell(
              Shimmer.fromColors(
                baseColor: Colors.grey[200]!,
                highlightColor: Colors.grey[100]!,
                child: Container(width: 40, height: 10, color: Colors.white),
              ),
            ),
          ],
        ),
        DataRow(
          cells: [
            DataCell(
              Shimmer.fromColors(
                baseColor: Colors.grey[200]!,
                highlightColor: Colors.grey[100]!,
                child: Container(width: 70, height: 10, color: Colors.white),
              ),
            ),
            DataCell(
              Shimmer.fromColors(
                baseColor: Colors.grey[200]!,
                highlightColor: Colors.grey[100]!,
                child: Container(width: 55, height: 10, color: Colors.white),
              ),
            ),
            DataCell(
              Shimmer.fromColors(
                baseColor: Colors.grey[200]!,
                highlightColor: Colors.grey[100]!,
                child: Container(width: 40, height: 10, color: Colors.white),
              ),
            ),
          ],
        ),
              
              ]
          );
  }
}