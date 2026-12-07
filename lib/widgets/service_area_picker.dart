import 'package:flutter/material.dart';
import 'package:garbage_collection_app/data/local_db.dart';

class ServiceAreaSelection {
  const ServiceAreaSelection({required this.id, required this.name});

  final String id;
  final String name;
}

class ServiceAreaPicker extends StatefulWidget {
  const ServiceAreaPicker({
    super.key,
    required this.selectedAreaId,
    required this.onChanged,
  });

  final String? selectedAreaId;
  final ValueChanged<ServiceAreaSelection?> onChanged;

  @override
  State<ServiceAreaPicker> createState() => _ServiceAreaPickerState();
}

class _ServiceAreaPickerState extends State<ServiceAreaPicker> {
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _areas;

  @override
  void initState() {
    super.initState();
    _areas = LocalDatabase.instance.collection('service_areas').snapshots();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _areas,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Text('Unable to load service areas.');
        }
        if (!snapshot.hasData) {
          return const LinearProgressIndicator();
        }

        final areas = snapshot.data!.docs;
        if (areas.isEmpty) {
          return const Text('No service areas are available yet.');
        }
        final selectedAreaExists = areas.any(
          (area) => area.id == widget.selectedAreaId,
        );

        return DropdownButtonFormField<String>(
          key: ValueKey(widget.selectedAreaId),
          isExpanded: true,
          initialValue: selectedAreaExists ? widget.selectedAreaId : null,
          decoration: const InputDecoration(
            labelText: 'Pickup service area',
            border: OutlineInputBorder(),
          ),
          hint: const Text('Select your area'),
          items: areas.map((area) {
            final data = area.data();
            final name = data['name'] as String? ?? 'Unnamed area';
            final city = data['city'] as String?;
            return DropdownMenuItem(
              value: area.id,
              child: Text(
                city == null || city.isEmpty ? name : '$name - $city',
                overflow: TextOverflow.ellipsis,
              ),
            );
          }).toList(),
          onChanged: (areaId) {
            if (areaId == null) {
              widget.onChanged(null);
              return;
            }
            final area = areas.firstWhere((item) => item.id == areaId);
            widget.onChanged(
              ServiceAreaSelection(
                id: area.id,
                name: area.data()['name'] as String? ?? 'Unnamed area',
              ),
            );
          },
        );
      },
    );
  }
}
