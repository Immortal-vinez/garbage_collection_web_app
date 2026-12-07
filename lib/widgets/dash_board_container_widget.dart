import 'package:flutter/material.dart';
import 'package:garbage_collection_app/constants/app_colors.dart';

class DashBoardContainerWidget extends StatefulWidget {
  const DashBoardContainerWidget({super.key});

  @override
  State<DashBoardContainerWidget> createState() =>
      _DashBoardContainerWidgetState();
}

class _DashBoardContainerWidgetState extends State<DashBoardContainerWidget> {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Container(
        width: double.infinity,
        height: 180,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          color: AppColors.tealAccent,
        ),
      ),
    );
  }
}
