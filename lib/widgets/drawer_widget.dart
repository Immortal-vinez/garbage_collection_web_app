import 'package:flutter/material.dart';
import 'package:garbage_collection_app/constants/app_colors.dart';

class DrawerWidget extends StatelessWidget {
  const DrawerWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: <Widget>[
          DrawerHeader(
            decoration: BoxDecoration(color: AppColors.green),
            child: Text(
              'Menu',
              style: TextStyle(color: AppColors.white, fontSize: 24),
            ),
          ),
          ListTile(
            leading: Icon(Icons.home, color: AppColors.green),
            title: Text('Home', style: TextStyle(color: Colors.black87)),
            onTap: () => Navigator.pop(context),
          ),
          ListTile(
            leading: Icon(Icons.calendar_today, color: AppColors.green),
            title: Text(
              'Schedule Pickup',
              style: TextStyle(color: Colors.black87),
            ),
            onTap: () {
              // Navigate to schedule screen
            },
          ),
          ListTile(
            leading: Icon(Icons.history, color: AppColors.green),
            title: Text('History', style: TextStyle(color: Colors.black87)),
            onTap: () {
              // Navigate to history screen
            },
          ),
          ListTile(
            leading: Icon(Icons.person, color: AppColors.green),
            title: Text('Profile', style: TextStyle(color: Colors.black87)),
            onTap: () {
              // Navigate to profile screen
            },
          ),
        ],
      ),
    );
  }
}
