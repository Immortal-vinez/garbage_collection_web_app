import 'package:garbage_collection_app/data/local_db.dart';
import 'package:flutter/material.dart';
import 'package:garbage_collection_app/constants/app_colors.dart';
import 'package:garbage_collection_app/screens/admin/admin_areas_tab.dart';
import 'package:garbage_collection_app/screens/admin/admin_issues_tab.dart';
import 'package:garbage_collection_app/screens/admin/admin_pickups_tab.dart';
import 'package:garbage_collection_app/screens/admin/admin_schedules_tab.dart';
import 'package:garbage_collection_app/screens/admin/admin_subscriptions_tab.dart';
import 'package:garbage_collection_app/screens/admin/admin_subscription_plans_tab.dart';
import 'package:garbage_collection_app/screens/admin/admin_users_tab.dart';
import 'package:garbage_collection_app/screens/admin/admin_widgets.dart';
import 'package:garbage_collection_app/services/account_service.dart';
import 'package:google_fonts/google_fonts.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<bool>(
      stream: AccountService().watchAdminAccess(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Scaffold(
            body: AdminMessage(
              icon: Icons.error_outline,
              message: 'Could not verify administrator access.',
            ),
          );
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.data != true) {
          return const Scaffold(
            body: AdminMessage(
              icon: Icons.lock_outline,
              message: 'Administrator access is required.',
            ),
          );
        }

        final firestore = LocalDatabase.instance;
        return DefaultTabController(
          length: 7,
          child: Scaffold(
            appBar: AppBar(
              title: Text(
                'Admin Dashboard',
                style: GoogleFonts.nunito(fontWeight: FontWeight.w800),
              ),
              actions: [
                IconButton(
                  tooltip: 'Log out',
                  onPressed: () => _confirmAdminLogout(context),
                  icon: const Icon(Icons.logout),
                ),
              ],
              bottom: const TabBar(
                isScrollable: true,
                labelColor: AppColors.primaryGreen,
                tabs: [
                  Tab(icon: Icon(Icons.people_outline), text: 'Users'),
                  Tab(icon: Icon(Icons.receipt_long_outlined), text: 'Plans'),
                  Tab(
                    icon: Icon(Icons.subscriptions_outlined),
                    text: 'Subscriptions',
                  ),
                  Tab(icon: Icon(Icons.event_note_outlined), text: 'Pickups'),
                  Tab(icon: Icon(Icons.place_outlined), text: 'Service areas'),
                  Tab(icon: Icon(Icons.warning_outlined), text: 'Issues'),
                  Tab(
                    icon: Icon(Icons.calendar_month_outlined),
                    text: 'Schedules',
                  ),
                ],
              ),
            ),
            body: TabBarView(
              children: [
                AdminUsersTab(firestore: firestore),
                const AdminSubscriptionPlansTab(),
                const AdminSubscriptionsTab(),
                AdminPickupsTab(firestore: firestore),
                AdminAreasTab(firestore: firestore),
                const AdminIssuesTab(),
                const AdminSchedulesTab(),
              ],
            ),
          ),
        );
      },
    );
  }
}

Future<void> _confirmAdminLogout(BuildContext context) async {
  final shouldLogout = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Log out?'),
      content: const Text('Are you sure you want to log out of your account?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: const Text('Log out'),
        ),
      ],
    ),
  );
  if (shouldLogout != true || !context.mounted) return;

  try {
    await AccountService().logout();
  } catch (error) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('Unable to log out: $error')));
  }
}
