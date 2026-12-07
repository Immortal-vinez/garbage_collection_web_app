import 'package:garbage_collection_app/data/local_db.dart';
import 'package:flutter/material.dart';
import 'package:garbage_collection_app/screens/admin/admin_widgets.dart';

class AdminPickupsTab extends StatelessWidget {
  final LocalDatabase firestore;

  const AdminPickupsTab({super.key, required this.firestore});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: firestore.collection('pickups').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const AdminMessage(
            icon: Icons.error_outline,
            message: 'Unable to load pickup requests. Please try again.',
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final pickups = snapshot.data!.docs.toList()
          ..sort((a, b) {
            final aDate = a.data()['date'];
            final bDate = b.data()['date'];
            final aValue = aDate is Timestamp ? aDate.toDate() : DateTime(1970);
            final bValue = bDate is Timestamp ? bDate.toDate() : DateTime(1970);
            return aValue.compareTo(bValue);
          });
        if (pickups.isEmpty) {
          return const AdminMessage(
            icon: Icons.event_busy_outlined,
            message: 'There are no pickup requests yet.',
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: pickups.length,
          itemBuilder: (context, index) {
            final pickup = pickups[index];
            final data = pickup.data();
            final dateValue = data['date'];
            final date = dateValue is Timestamp ? dateValue.toDate() : null;
            final amount = data['price'];
            final amountText = amount is num
                ? 'ZMW ${amount.toStringAsFixed(2)}'
                : 'Price unavailable';
            final title = '${data['wasteType'] ?? 'Waste'} pickup';
            final dateText = date == null
                ? 'Date not set'
                : formatAdminDate(date);

            return Card(
              margin: const EdgeInsets.symmetric(vertical: 6),
              child: ExpansionTile(
                leading: const Icon(Icons.local_shipping_outlined),
                title: Text(title),
                subtitle: Text('$dateText • ${data['status'] ?? 'unknown'}'),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                children: [
                  AdminInfo(
                    label: 'Customer ID',
                    value: '${data['userId'] ?? 'Unknown'}',
                  ),
                  AdminInfo(
                    label: 'Address',
                    value: '${data['address'] ?? 'Not set'}',
                  ),
                  AdminInfo(
                    label: 'Landmark',
                    value: '${data['landmark'] ?? 'Not provided'}',
                  ),
                  AdminInfo(
                    label: 'Quantity',
                    value: '${data['quantity'] ?? 'Not set'}',
                  ),
                  AdminInfo(label: 'Estimated price', value: amountText),
                  AdminInfo(
                    label: 'Collector',
                    value: '${data['collectorName'] ?? 'Unassigned'}',
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () =>
                            _changeStatus(context, firestore, pickup.id),
                        icon: const Icon(Icons.sync),
                        label: const Text('Status'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () =>
                            _reschedule(context, firestore, pickup.id, data),
                        icon: const Icon(Icons.edit_calendar_outlined),
                        label: const Text('Reschedule'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () =>
                            _assignCollector(context, firestore, pickup.id),
                        icon: const Icon(Icons.person_add_alt_1),
                        label: const Text('Assign collector'),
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

  Future<void> _changeStatus(
    BuildContext context,
    LocalDatabase firestore,
    String pickupId,
  ) async {
    const statuses = [
      'scheduled',
      'in_progress',
      'completed',
      'missed',
      'cancelled',
    ];
    final selected = await showDialog<String>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: const Text('Update pickup status'),
        children: statuses
            .map(
              (status) => SimpleDialogOption(
                onPressed: () => Navigator.pop(dialogContext, status),
                child: Text(status[0].toUpperCase() + status.substring(1)),
              ),
            )
            .toList(),
      ),
    );
    if (selected == null) return;
    try {
      await firestore.collection('pickups').doc(pickupId).update({
        'status': selected,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (context.mounted) {
        showAdminMessage(context, 'Pickup status updated.');
      }
    } catch (error) {
      if (context.mounted) {
        showAdminMessage(context, 'Could not update status: $error');
      }
    }
  }

  Future<void> _reschedule(
    BuildContext context,
    LocalDatabase firestore,
    String pickupId,
    Map<String, dynamic> data,
  ) async {
    final storedDate = data['date'];
    final initialDate = storedDate is Timestamp
        ? storedDate.toDate()
        : DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: initialDate.isBefore(DateTime.now())
          ? DateTime.now()
          : initialDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365 * 3)),
    );
    if (date == null || !context.mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initialDate),
    );
    if (time == null || !context.mounted) return;

    final pickupDate = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    try {
      await firestore.collection('pickups').doc(pickupId).update({
        'date': Timestamp.fromDate(pickupDate),
        'timeFrame': time.format(context),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (context.mounted) {
        showAdminMessage(context, 'Pickup rescheduled.');
      }
    } catch (error) {
      if (context.mounted) {
        showAdminMessage(context, 'Could not reschedule pickup: $error');
      }
    }
  }

  Future<void> _assignCollector(
    BuildContext context,
    LocalDatabase firestore,
    String pickupId,
  ) async {
    final collectors = await firestore
        .collection('users')
        .where('role', isEqualTo: 'collector')
        .get();
    if (!context.mounted) return;
    if (collectors.docs.isEmpty) {
      showAdminMessage(context, 'No users with role=collector were found.');
      return;
    }

    final selectedId = await showDialog<String>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: const Text('Assign collector'),
        children: collectors.docs.map((collector) {
          final data = collector.data();
          final name = [
            data['fname'],
            data['lname'],
          ].whereType<String>().where((part) => part.isNotEmpty).join(' ');
          return SimpleDialogOption(
            onPressed: () => Navigator.pop(dialogContext, collector.id),
            child: Text(
              name.isEmpty ? '${data['email'] ?? collector.id}' : name,
            ),
          );
        }).toList(),
      ),
    );
    if (selectedId == null) return;

    final selectedCollector = collectors.docs.firstWhere(
      (collector) => collector.id == selectedId,
    );
    final collectorData = selectedCollector.data();
    final collectorName = [
      collectorData['fname'],
      collectorData['lname'],
    ].whereType<String>().where((part) => part.isNotEmpty).join(' ');
    try {
      await firestore.collection('pickups').doc(pickupId).update({
        'collectorId': selectedId,
        'collectorName': collectorName.isEmpty
            ? collectorData['email'] ?? selectedId
            : collectorName,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (context.mounted) {
        showAdminMessage(context, 'Collector assigned.');
      }
    } catch (error) {
      if (context.mounted) {
        showAdminMessage(context, 'Could not assign collector: $error');
      }
    }
  }
}
