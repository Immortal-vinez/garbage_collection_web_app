import 'package:flutter/material.dart';
import 'package:garbage_collection_app/constants/app_colors.dart';

class NewsAndTips extends StatelessWidget {
  const NewsAndTips({super.key});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.lightbulb_outline, color: AppColors.green),
                SizedBox(width: 8),
                Text(
                  'Did you know?',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.green,
                  ),
                ),
              ],
            ),
            SizedBox(height: 10),
            Text(
              'Recycling one aluminum can saves enough energy to power a TV for three hours!',
              style: TextStyle(fontSize: 16, color: Colors.black87),
            ),
            SizedBox(height: 10),
            Align(
              alignment: Alignment.bottomRight,
              child: TextButton(
                onPressed: () {
                  // Navigate to a dedicated tips/news screen
                },
                child: Text(
                  'Read More',
                  style: TextStyle(color: AppColors.green),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
