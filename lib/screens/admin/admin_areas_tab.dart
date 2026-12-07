import 'package:garbage_collection_app/data/local_db.dart';
import 'package:flutter/material.dart';
import 'package:garbage_collection_app/screens/admin/admin_widgets.dart';

class AdminAreasTab extends StatelessWidget {
  final LocalDatabase firestore;

  const AdminAreasTab({super.key, required this.firestore});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _editArea(context),
        icon: const Icon(Icons.add_location_alt_outlined),
        label: const Text('Add area'),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: firestore.collection('service_areas').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const AdminMessage(
              icon: Icons.error_outline,
              message: 'Unable to load service areas. Please try again.',
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final areas = snapshot.data!.docs;
          if (areas.isEmpty) {
            return const AdminMessage(
              icon: Icons.location_off_outlined,
              message: 'No service areas yet. Add an area to get started.',
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
            itemCount: areas.length,
            itemBuilder: (context, index) {
              final area = areas[index];
              final data = area.data();
              const weekdays = [
                'Sunday',
                'Monday',
                'Tuesday',
                'Wednesday',
                'Thursday',
                'Friday',
                'Saturday',
              ];
              final weekday = data['collectionDayOfWeek'];
              final subtitle = [
                data['city'],
                data['address'],
                data['notes'],
                if (weekday is int && weekday >= 0 && weekday < weekdays.length)
                  'Weekly collections: ${weekdays[weekday]}',
                if (data['collectionDayOfMonth'] is int)
                  'Monthly collections: day ${data['collectionDayOfMonth']}',
                data['collectionTimeFrame'],
              ].whereType<String>().where((part) => part.isNotEmpty).join('\n');
              return Card(
                margin: const EdgeInsets.symmetric(vertical: 6),
                child: ListTile(
                  leading: const Icon(Icons.location_on_outlined),
                  title: Text('${data['name'] ?? 'Unnamed service area'}'),
                  subtitle: subtitle.isEmpty ? null : Text(subtitle),
                  trailing: PopupMenuButton<String>(
                    onSelected: (action) {
                      if (action == 'edit') {
                        _editArea(context, areaId: area.id, initialData: data);
                      } else {
                        _deleteArea(context, area.id);
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'edit', child: Text('Edit')),
                      PopupMenuItem(value: 'delete', child: Text('Delete')),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _editArea(
    BuildContext context, {
    String? areaId,
    Map<String, dynamic>? initialData,
  }) async {
    final savedDayOfWeek = initialData?['collectionDayOfWeek'];
    var collectionDayOfWeek =
        savedDayOfWeek is int && savedDayOfWeek >= 0 && savedDayOfWeek <= 6
        ? savedDayOfWeek
        : 1;
    final savedDayOfMonth = initialData?['collectionDayOfMonth'];
    var collectionDayOfMonth =
        savedDayOfMonth is int && savedDayOfMonth >= 1 && savedDayOfMonth <= 28
        ? savedDayOfMonth
        : 1;
    const timeFrames = [
      '08:00 - 10:00',
      '10:00 - 12:00',
      '12:00 - 14:00',
      '14:00 - 16:00',
    ];
    final savedTimeFrame = initialData?['collectionTimeFrame'];
    var collectionTimeFrame =
        savedTimeFrame is String && timeFrames.contains(savedTimeFrame)
        ? savedTimeFrame
        : timeFrames.first;
    final name = TextEditingController(
      text: initialData?['name'] as String? ?? '',
    );
    final city = TextEditingController(
      text: initialData?['city'] as String? ?? '',
    );
    final address = TextEditingController(
      text: initialData?['address'] as String? ?? '',
    );
    final notes = TextEditingController(
      text: initialData?['notes'] as String? ?? '',
    );
    final formKey = GlobalKey<FormState>();
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(areaId == null ? 'Add service area' : 'Edit service area'),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AdminTextField(
                  controller: name,
                  label: 'Area name',
                  isRequired: true,
                ),
                AdminTextField(
                  controller: city,
                  label: 'City or community',
                  isRequired: true,
                ),
                AdminTextField(
                  controller: address,
                  label: 'Address or landmark',
                ),
                AdminTextField(controller: notes, label: 'Notes'),
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  initialValue: collectionDayOfWeek,
                  decoration: const InputDecoration(
                    labelText: 'Weekly collection day',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 0, child: Text('Sunday')),
                    DropdownMenuItem(value: 1, child: Text('Monday')),
                    DropdownMenuItem(value: 2, child: Text('Tuesday')),
                    DropdownMenuItem(value: 3, child: Text('Wednesday')),
                    DropdownMenuItem(value: 4, child: Text('Thursday')),
                    DropdownMenuItem(value: 5, child: Text('Friday')),
                    DropdownMenuItem(value: 6, child: Text('Saturday')),
                  ],
                  onChanged: (value) {
                    if (value != null) collectionDayOfWeek = value;
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  initialValue: collectionDayOfMonth,
                  decoration: const InputDecoration(
                    labelText: 'Monthly collection day',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (var day = 1; day <= 28; day++)
                      DropdownMenuItem(value: day, child: Text('Day $day')),
                  ],
                  onChanged: (value) {
                    if (value != null) collectionDayOfMonth = value;
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: collectionTimeFrame,
                  decoration: const InputDecoration(
                    labelText: 'Collection time',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: '08:00 - 10:00',
                      child: Text('08:00 - 10:00'),
                    ),
                    DropdownMenuItem(
                      value: '10:00 - 12:00',
                      child: Text('10:00 - 12:00'),
                    ),
                    DropdownMenuItem(
                      value: '12:00 - 14:00',
                      child: Text('12:00 - 14:00'),
                    ),
                    DropdownMenuItem(
                      value: '14:00 - 16:00',
                      child: Text('14:00 - 16:00'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) collectionTimeFrame = value;
                  },
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(dialogContext, true);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (saved == true) {
      final payload = {
        'name': name.text.trim(),
        'city': city.text.trim(),
        'address': address.text.trim(),
        'notes': notes.text.trim(),
        'collectionDayOfWeek': collectionDayOfWeek,
        'collectionDayOfMonth': collectionDayOfMonth,
        'collectionTimeFrame': collectionTimeFrame,
        'updatedAt': FieldValue.serverTimestamp(),
      };
      try {
        if (areaId == null) {
          await firestore.collection('service_areas').add({
            ...payload,
            'createdAt': FieldValue.serverTimestamp(),
          });
        } else {
          await firestore
              .collection('service_areas')
              .doc(areaId)
              .update(payload);
        }
        if (context.mounted) {
          showAdminMessage(context, 'Service area saved.');
        }
      } catch (error) {
        if (context.mounted) {
          showAdminMessage(context, 'Could not save service area: $error');
        }
      }
    }

    name.dispose();
    city.dispose();
    address.dispose();
    notes.dispose();
  }

  Future<void> _deleteArea(BuildContext context, String areaId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete service area?'),
        content: const Text(
          'This removes the area from the service area list.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await firestore.collection('service_areas').doc(areaId).delete();
      if (context.mounted) {
        showAdminMessage(context, 'Service area deleted.');
      }
    } catch (error) {
      if (context.mounted) {
        showAdminMessage(context, 'Could not delete service area: $error');
      }
    }
  }
}
