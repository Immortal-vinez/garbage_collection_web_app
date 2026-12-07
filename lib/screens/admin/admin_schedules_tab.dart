import 'package:flutter/material.dart';
import 'package:garbage_collection_app/constants/app_colors.dart';
import 'package:garbage_collection_app/models/subscription_schedule_model.dart';
import 'package:garbage_collection_app/screens/admin/admin_widgets.dart';
import 'package:garbage_collection_app/services/schedule_service.dart';

class AdminSchedulesTab extends StatelessWidget {
  const AdminSchedulesTab({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<SubscriptionSchedule>>(
      stream: ScheduleService().getAllSchedules(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const AdminMessage(
            icon: Icons.error_outline,
            message: 'Unable to load schedules.',
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final schedules = snapshot.data ?? [];
        if (schedules.isEmpty) {
          return const AdminMessage(
            icon: Icons.calendar_month_outlined,
            message: 'No active subscription schedules yet.',
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: schedules.length,
          itemBuilder: (context, index) {
            final schedule = schedules[index];
            return Card(
              margin: const EdgeInsets.symmetric(vertical: 6),
              child: ExpansionTile(
                leading: const Icon(
                  Icons.calendar_month_outlined,
                  color: AppColors.primaryGreen,
                ),
                title: Text(
                  schedule.subscriptionName ?? schedule.frequencyDisplay,
                ),
                subtitle: Text(
                  '${schedule.generatedCount} pickups • ${schedule.scheduleDay}',
                ),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                expandedCrossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AdminInfo(label: 'User ID', value: schedule.userId),
                  AdminInfo(
                    label: 'Type',
                    value:
                        schedule.subscriptionName ?? schedule.subscriptionType,
                  ),
                  AdminInfo(
                    label: 'Service area',
                    value: schedule.serviceAreaName ?? 'Not assigned',
                  ),
                  AdminInfo(
                    label: 'Collection time',
                    value: schedule.timeFrame.isEmpty
                        ? 'Not set'
                        : schedule.timeFrame,
                  ),
                  AdminInfo(
                    label: 'Start Date',
                    value: schedule.startDate.toString().split(' ')[0],
                  ),
                  AdminInfo(
                    label: 'End Date',
                    value: schedule.endDate.toString().split(' ')[0],
                  ),
                  AdminInfo(
                    label: 'Total Pickups',
                    value: '${schedule.generatedCount}',
                  ),
                  AdminInfo(
                    label: 'Status',
                    value: schedule.isActive ? 'Active' : 'Inactive',
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (schedule.isActive)
                        OutlinedButton(
                          onPressed: () => _run(
                            context,
                            () => ScheduleService().pauseSchedule(schedule.id),
                            'Schedule paused.',
                          ),
                          child: const Text('Pause'),
                        )
                      else
                        OutlinedButton(
                          onPressed: () => _run(
                            context,
                            () => ScheduleService().resumeSchedule(schedule.id),
                            'Schedule resumed.',
                          ),
                          child: const Text('Resume'),
                        ),
                      OutlinedButton(
                        onPressed: () => _cancel(context, schedule.id),
                        child: const Text(
                          'Cancel',
                          style: TextStyle(color: Colors.red),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _run(
    BuildContext context,
    Future<void> Function() action,
    String successMessage,
  ) async {
    try {
      await action();
      if (context.mounted) showAdminMessage(context, successMessage);
    } catch (error) {
      if (context.mounted) showAdminMessage(context, 'Error: $error');
    }
  }

  Future<void> _cancel(BuildContext context, String scheduleId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cancel Schedule?'),
        content: const Text(
          'This will stop generating pickups for this subscription.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Keep'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Cancel Schedule'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    await _run(
      context,
      () => ScheduleService().cancelSchedule(scheduleId),
      'Schedule cancelled.',
    );
  }
}
