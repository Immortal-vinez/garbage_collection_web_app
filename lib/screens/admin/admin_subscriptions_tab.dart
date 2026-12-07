import 'package:flutter/material.dart';
import 'package:garbage_collection_app/data/local_db.dart';
import 'package:garbage_collection_app/screens/admin/admin_widgets.dart';
import 'package:garbage_collection_app/services/subscription_service.dart';

class AdminSubscriptionsTab extends StatelessWidget {
  const AdminSubscriptionsTab({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: SubscriptionService().watchRequests(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const AdminMessage(
            icon: Icons.error_outline,
            message: 'Unable to load subscription requests.',
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final requests = snapshot.data!.docs;
        if (requests.isEmpty) {
          return const AdminMessage(
            icon: Icons.subscriptions_outlined,
            message: 'There are no subscription requests yet.',
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: requests.length,
          itemBuilder: (context, index) {
            final request = requests[index];
            final data = request.data();
            final status = data['status'] as String? ?? 'unknown';
            final areaName = data['serviceAreaName'] as String?;
            final pickupArea = data['pickupArea'] as String?;
            final location = areaName != null
                ? 'Assigned area: $areaName'
                : pickupArea == null
                ? ''
                : 'Customer pickup area: $pickupArea';

            return Card(
              margin: const EdgeInsets.symmetric(vertical: 6),
              child: ExpansionTile(
                leading: Icon(
                  status == 'pending'
                      ? Icons.pending_actions
                      : status == 'approved'
                      ? Icons.check_circle_outline
                      : Icons.cancel_outlined,
                ),
                title: Text(
                  '${data['userName'] ?? 'Customer'} • ${data['name'] ?? 'Plan'}',
                ),
                subtitle: Text(
                  '${status[0].toUpperCase()}${status.substring(1)}${location.isEmpty ? '' : '\n$location'}',
                ),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                expandedCrossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _customerDetails(data['userId'] as String?, data),
                  AdminInfo(
                    label: 'Plan',
                    value: '${data['name'] ?? data['subscriptionType'] ?? '—'}',
                  ),
                  AdminInfo(
                    label: 'Price',
                    value: 'ZMW ${data['price'] ?? '—'}',
                  ),
                  AdminInfo(
                    label: 'Customer pickup area',
                    value: '${data['pickupArea'] ?? 'Not provided'}',
                  ),
                  if (status == 'pending') ...[
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilledButton.icon(
                          onPressed: () => _approve(context, request.id, data),
                          icon: const Icon(Icons.check),
                          label: const Text('Approve & assign area'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => _reject(context, request.id),
                          icon: const Icon(Icons.close),
                          label: const Text('Reject'),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _customerDetails(String? userId, Map<String, dynamic> request) {
    if (userId == null || userId.isEmpty) {
      return AdminInfo(
        label: 'Customer',
        value: '${request['userName'] ?? 'Unknown'}',
      );
    }

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: LocalDatabase.instance
          .collection('users')
          .doc(userId)
          .snapshots(),
      builder: (context, snapshot) {
        final customer = snapshot.data?.data() ?? request;
        final name = [
          customer['fname'],
          customer['lname'],
        ].whereType<String>().where((part) => part.isNotEmpty).join(' ');
        return Column(
          children: [
            AdminInfo(
              label: 'Customer',
              value: name.isEmpty ? '${customer['userName'] ?? userId}' : name,
            ),
            AdminInfo(
              label: 'Email',
              value: '${customer['email'] ?? request['email'] ?? '—'}',
            ),
            AdminInfo(
              label: 'Phone',
              value:
                  '${customer['phone_number'] ?? request['phoneNumber'] ?? '—'}',
            ),
            AdminInfo(
              label: 'Pickup address',
              value:
                  '${customer['address'] ?? request['address'] ?? 'Not provided'}',
            ),
            AdminInfo(
              label: 'Pickup area',
              value:
                  '${customer['pickupArea'] ?? request['pickupArea'] ?? 'Not provided'}',
            ),
          ],
        );
      },
    );
  }

  Future<void> _approve(
    BuildContext context,
    String requestId,
    Map<String, dynamic> request,
  ) async {
    try {
      final areas = await LocalDatabase.instance
          .collection('service_areas')
          .get();
      final configuredAreas = areas.docs.where((area) {
        final data = area.data();
        final dayOfWeek = data['collectionDayOfWeek'];
        final dayOfMonth = data['collectionDayOfMonth'];
        return dayOfWeek is int &&
            dayOfWeek >= 0 &&
            dayOfWeek <= 6 &&
            dayOfMonth is int &&
            dayOfMonth >= 1 &&
            dayOfMonth <= 28 &&
            data['collectionTimeFrame'] is String &&
            (data['collectionTimeFrame'] as String).trim().isNotEmpty;
      }).toList();
      if (!context.mounted) return;
      if (configuredAreas.isEmpty) {
        showAdminMessage(
          context,
          'Add a service area and configure its collection schedule first.',
        );
        return;
      }

      final serviceAreaId = await showDialog<String>(
        context: context,
        builder: (dialogContext) => SimpleDialog(
          title: Text('Assign area for ${request['userName'] ?? 'customer'}'),
          children: configuredAreas.map((area) {
            final data = area.data();
            final day = _dayName(data['collectionDayOfWeek'] as int);
            return SimpleDialogOption(
              onPressed: () => Navigator.pop(dialogContext, area.id),
              child: Text(
                '${data['name'] ?? 'Unnamed area'} • Weekly: $day • Monthly: day ${data['collectionDayOfMonth']} • ${data['collectionTimeFrame']}',
              ),
            );
          }).toList(),
        ),
      );
      if (serviceAreaId == null || !context.mounted) return;

      await SubscriptionService().approveRequest(
        requestId: requestId,
        serviceAreaId: serviceAreaId,
      );
      if (context.mounted) {
        showAdminMessage(
          context,
          'Subscription approved and area schedule assigned.',
        );
      }
    } catch (error) {
      if (context.mounted) {
        showAdminMessage(context, 'Could not approve subscription: $error');
      }
    }
  }

  Future<void> _reject(BuildContext context, String requestId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Reject subscription request?'),
        content: const Text('The customer can submit a new request later.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Keep request'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Reject'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await SubscriptionService().rejectRequest(requestId);
      if (context.mounted) {
        showAdminMessage(context, 'Subscription request rejected.');
      }
    } catch (error) {
      if (context.mounted) {
        showAdminMessage(context, 'Could not reject subscription: $error');
      }
    }
  }

  String _dayName(int day) {
    const days = [
      'Sunday',
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
    ];
    return days[day];
  }
}
