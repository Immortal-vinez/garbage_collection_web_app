import 'package:flutter/material.dart';
import 'package:garbage_collection_app/data/local_db.dart';
import 'package:garbage_collection_app/screens/admin/admin_widgets.dart';

class AdminSubscriptionPlansTab extends StatelessWidget {
  const AdminSubscriptionPlansTab({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _editPlan(context),
        icon: const Icon(Icons.add),
        label: const Text('Add plan'),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: LocalDatabase.instance
            .collection('subscription_plans')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const AdminMessage(
              icon: Icons.error_outline,
              message: 'Unable to load subscription plans.',
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final plans = snapshot.data!.docs;
          if (plans.isEmpty) {
            return const AdminMessage(
              icon: Icons.receipt_long_outlined,
              message: 'No plans yet. Add a plan and set its collection price.',
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
            itemCount: plans.length,
            itemBuilder: (context, index) {
              final plan = plans[index];
              final data = plan.data();
              final frequency = _frequencyLabel(data['frequency']);
              final isActive = data['isActive'] == true;
              return Card(
                margin: const EdgeInsets.symmetric(vertical: 6),
                child: ListTile(
                  leading: const Icon(Icons.recycling_outlined),
                  title: Text('${data['name'] ?? 'Unnamed plan'}'),
                  subtitle: Text(
                    'ZMW ${data['price'] ?? '—'} • $frequency • ${isActive ? 'Available' : 'Unavailable'}',
                  ),
                  trailing: PopupMenuButton<String>(
                    onSelected: (action) {
                      if (action == 'edit') {
                        _editPlan(context, planId: plan.id, initialData: data);
                      } else {
                        _setPlanActive(context, plan.id, !isActive);
                      }
                    },
                    itemBuilder: (_) => [
                      const PopupMenuItem(
                        value: 'edit',
                        child: Text('Edit plan'),
                      ),
                      PopupMenuItem(
                        value: 'toggle',
                        child: Text(isActive ? 'Deactivate' : 'Activate'),
                      ),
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

  Future<void> _editPlan(
    BuildContext context, {
    String? planId,
    Map<String, dynamic>? initialData,
  }) async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _SubscriptionPlanDialog(
        title: planId == null ? 'Add subscription plan' : 'Edit plan',
        initialData: initialData,
      ),
    );

    if (result != null) {
      final payload = {
        ...result,
        'isActive': initialData?['isActive'] != false,
        'updatedAt': FieldValue.serverTimestamp(),
      };
      try {
        final plans = LocalDatabase.instance.collection('subscription_plans');
        if (planId == null) {
          await plans.add({
            ...payload,
            'createdAt': FieldValue.serverTimestamp(),
          });
        } else {
          await plans.doc(planId).update(payload);
        }
        if (context.mounted) showAdminMessage(context, 'Plan saved.');
      } catch (error) {
        if (context.mounted) {
          showAdminMessage(context, 'Could not save plan: $error');
        }
      }
    }
  }

  Future<void> _setPlanActive(
    BuildContext context,
    String planId,
    bool isActive,
  ) async {
    try {
      await LocalDatabase.instance
          .collection('subscription_plans')
          .doc(planId)
          .update({
            'isActive': isActive,
            'updatedAt': FieldValue.serverTimestamp(),
          });
      if (context.mounted) {
        showAdminMessage(
          context,
          isActive ? 'Plan activated.' : 'Plan deactivated.',
        );
      }
    } catch (error) {
      if (context.mounted) {
        showAdminMessage(context, 'Could not update plan: $error');
      }
    }
  }

  String _frequencyLabel(Object? frequency) {
    switch (frequency) {
      case 'weekly':
        return 'Every week';
      case 'bi_weekly':
        return 'Every 2 weeks';
      case 'monthly':
        return 'Once per month';
      default:
        return 'Frequency not set';
    }
  }
}

class _SubscriptionPlanDialog extends StatefulWidget {
  const _SubscriptionPlanDialog({
    required this.title,
    required this.initialData,
  });

  final String title;
  final Map<String, dynamic>? initialData;

  @override
  State<_SubscriptionPlanDialog> createState() =>
      _SubscriptionPlanDialogState();
}

class _SubscriptionPlanDialogState extends State<_SubscriptionPlanDialog> {
  static const _frequencies = {
    'weekly': 'Every week',
    'bi_weekly': 'Every 2 weeks',
    'monthly': 'Once per month',
  };

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _priceController;
  late String _frequency;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.initialData?['name'] as String? ?? '',
    );
    _priceController = TextEditingController(
      text: widget.initialData?['price']?.toString() ?? '',
    );
    final savedFrequency = widget.initialData?['frequency'] as String?;
    _frequency = _frequencies.containsKey(savedFrequency)
        ? savedFrequency!
        : 'weekly';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(context, {
      'name': _nameController.text.trim(),
      'price': double.parse(_priceController.text.trim()),
      'frequency': _frequency,
    });
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: Form(
      key: _formKey,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Subscription type / plan name',
                border: OutlineInputBorder(),
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Enter a plan name'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _priceController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Collection price (ZMW)',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                final parsed = double.tryParse(value?.trim() ?? '');
                if (parsed == null || !parsed.isFinite || parsed < 0) {
                  return 'Enter a valid non-negative price';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _frequency,
              decoration: const InputDecoration(
                labelText: 'Collection frequency',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final entry in _frequencies.entries)
                  DropdownMenuItem(value: entry.key, child: Text(entry.value)),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _frequency = value);
              },
            ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(onPressed: _save, child: const Text('Save')),
    ],
  );
}
