import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:garbage_collection_app/data/local_auth.dart';
import 'package:garbage_collection_app/data/local_db.dart';
import 'package:garbage_collection_app/constants/app_colors.dart';
import 'package:garbage_collection_app/services/schedule_service.dart';
import 'package:garbage_collection_app/models/subscription_schedule_model.dart';
import 'package:garbage_collection_app/screens/subscription/subscription_setup_screen.dart';
import 'package:garbage_collection_app/screens/waste_reporting/my_issues_screen.dart';

class ScheduledPickupsScreen extends StatelessWidget {
  const ScheduledPickupsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final user = LocalAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Scheduled Pickups',
          style: GoogleFonts.nunito(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            tooltip: 'Issues',
            icon: const Icon(Icons.warning_amber_outlined),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const MyIssuesScreen()),
              );
            },
          ),
        ],
      ),
      body: StreamBuilder<SubscriptionSchedule?>(
        stream: ScheduleService().getUserSchedule(),
        builder: (context, scheduleSnapshot) {
          if (scheduleSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final schedule = scheduleSnapshot.data;
          if (schedule == null) {
            if (user == null) {
              return const Center(
                child: Text('Sign in to view your schedule.'),
              );
            }
            return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: LocalDatabase.instance
                  .collection('subscription_requests')
                  .where('userId', isEqualTo: user.uid)
                  .orderBy('submittedAt', descending: true)
                  .limit(1)
                  .snapshots(),
              builder: (context, requestSnapshot) {
                if (requestSnapshot.hasError) {
                  return const Center(
                    child: Text('Unable to load subscription request status.'),
                  );
                }
                if (!requestSnapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final requests = requestSnapshot.data!.docs;
                final request = requests.isEmpty ? null : requests.first.data();
                final status = request?['status'];
                final message = status == 'pending'
                    ? 'Your subscription request is awaiting administrator approval. Your collection schedule will be assigned based on your service area.'
                    : status == 'rejected'
                    ? 'Your subscription request was declined. You can submit a new request.'
                    : 'No active subscription schedule has been assigned.';
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.calendar_month_outlined,
                          size: 48,
                          color: Colors.grey,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          status == 'pending'
                              ? 'Approval pending'
                              : status == 'rejected'
                              ? 'Request declined'
                              : 'No active subscription',
                          style: GoogleFonts.nunito(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(message, textAlign: TextAlign.center),
                        if (status != 'pending') ...[
                          const SizedBox(height: 20),
                          ElevatedButton(
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const SubscriptionSetupScreen(),
                              ),
                            ),
                            child: const Text('Request subscription'),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            );
          }

          return StreamBuilder<List<Map<String, dynamic>>>(
            stream: ScheduleService().getScheduledPickups(schedule.id),
            builder: (context, pickupsSnapshot) {
              if (pickupsSnapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              final pickups = pickupsSnapshot.data ?? [];
              return SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.softGreen,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Active Subscription',
                            style: GoogleFonts.nunito(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primaryGreen,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            schedule.frequencyDisplay,
                            style: GoogleFonts.nunito(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppColors.darkGreen,
                            ),
                          ),
                          Text(
                            schedule.scheduleDay,
                            style: GoogleFonts.nunito(
                              fontSize: 12,
                              color: AppColors.primaryGreen,
                            ),
                          ),
                          if (schedule.serviceAreaName != null)
                            Text(
                              'Service area: ${schedule.serviceAreaName}',
                              style: GoogleFonts.nunito(
                                fontSize: 12,
                                color: AppColors.primaryGreen,
                              ),
                            ),
                          if (schedule.timeFrame.isNotEmpty)
                            Text(
                              'Collection time: ${schedule.timeFrame}',
                              style: GoogleFonts.nunito(
                                fontSize: 12,
                                color: AppColors.primaryGreen,
                              ),
                            ),
                          const SizedBox(height: 12),
                          Text(
                            '${schedule.generatedCount} pickups scheduled for the next year',
                            style: GoogleFonts.nunito(
                              fontSize: 12,
                              color: Colors.grey[700],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Upcoming Pickups',
                      style: GoogleFonts.nunito(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: colors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (pickups.isEmpty)
                      Center(
                        child: Text(
                          'No pickups generated yet',
                          style: GoogleFonts.nunito(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      )
                    else
                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: pickups.length,
                        itemBuilder: (context, index) {
                          final pickup = pickups[index];
                          final date = (pickup['date'] as Timestamp?)?.toDate();
                          return Card(
                            margin: const EdgeInsets.symmetric(vertical: 8),
                            child: ListTile(
                              leading: const Icon(
                                Icons.event_outlined,
                                color: AppColors.primaryGreen,
                              ),
                              title: Text(
                                'Pickup #${index + 1}',
                                style: GoogleFonts.nunito(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              subtitle: Text(
                                date != null
                                    ? '${date.toString().split(' ')[0]} • ${pickup['timeFrame'] ?? 'TBD'}'
                                    : 'Date pending',
                                style: GoogleFonts.nunito(fontSize: 12),
                              ),
                              trailing: Chip(
                                label: Text(
                                  pickup['status']?.toString().toUpperCase() ??
                                      'SCHEDULED',
                                  style: GoogleFonts.nunito(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                backgroundColor: pickup['status'] == 'completed'
                                    ? Colors.green[100]
                                    : Colors.blue[100],
                              ),
                            ),
                          );
                        },
                      ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
