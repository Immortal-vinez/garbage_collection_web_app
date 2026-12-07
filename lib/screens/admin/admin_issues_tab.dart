import 'package:garbage_collection_app/data/local_auth.dart';
import 'package:flutter/material.dart';
import 'package:garbage_collection_app/models/waste_issue_model.dart';
import 'package:garbage_collection_app/screens/admin/admin_widgets.dart';
import 'package:garbage_collection_app/services/waste_issue_service.dart';

class AdminIssuesTab extends StatefulWidget {
  const AdminIssuesTab({super.key});

  @override
  State<AdminIssuesTab> createState() => _AdminIssuesTabState();
}

class _AdminIssuesTabState extends State<AdminIssuesTab> {
  static const _statuses = [
    'all',
    'reported',
    'acknowledged',
    'in_progress',
    'resolved',
    'rejected',
  ];
  static const _typeEmoji = {
    'overflowing_bin': '🗑️',
    'missed_pickup': '⏰',
    'damaged_container': '📦',
    'illegal_dumping': '⚠️',
    'other': '❓',
  };

  String _statusFilter = 'all';

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Wrap(
            spacing: 8,
            children: _statuses.map((status) {
              return FilterChip(
                label: Text(status[0].toUpperCase() + status.substring(1)),
                selected: _statusFilter == status,
                onSelected: (_) => setState(() => _statusFilter = status),
              );
            }).toList(),
          ),
        ),
        Expanded(
          child: StreamBuilder<List<WasteIssue>>(
            stream: WasteIssueService().getAllIssuesAdmin(
              statusFilter: _statusFilter == 'all' ? null : _statusFilter,
            ),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const AdminMessage(
                  icon: Icons.error_outline,
                  message: 'Unable to load waste issues.',
                );
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              final issues = snapshot.data ?? [];
              if (issues.isEmpty) {
                return const AdminMessage(
                  icon: Icons.info_outline,
                  message: 'No waste issues reported yet.',
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: issues.length,
                itemBuilder: (context, index) {
                  final issue = issues[index];
                  final emoji = _typeEmoji[issue.type] ?? '📋';

                  return Card(
                    margin: const EdgeInsets.symmetric(vertical: 6),
                    child: ExpansionTile(
                      leading: Text(emoji, style: const TextStyle(fontSize: 20)),
                      title: Text(issue.title),
                      subtitle: Text(
                        '${issue.typeDisplay} • ${issue.statusDisplay}',
                      ),
                      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      expandedCrossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AdminInfo(
                          label: 'User ID',
                          value: issue.userId,
                          labelWidth: 90,
                        ),
                        AdminInfo(
                          label: 'Type',
                          value: issue.typeDisplay,
                          labelWidth: 90,
                        ),
                        AdminInfo(
                          label: 'Priority',
                          value: issue.priority.toUpperCase(),
                          labelWidth: 90,
                        ),
                        AdminInfo(
                          label: 'Description',
                          value: issue.description,
                          labelWidth: 90,
                        ),
                        AdminInfo(
                          label: 'Location',
                          value: '${issue.location['address'] ?? 'Unknown'}',
                          labelWidth: 90,
                        ),
                        if (issue.resolution != null)
                          AdminInfo(
                            label: 'Resolution',
                            value: issue.resolution!,
                            labelWidth: 90,
                          ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            OutlinedButton(
                              onPressed: () =>
                                  _updateStatus(context, issue.id, 'acknowledged'),
                              child: const Text('Acknowledge'),
                            ),
                            OutlinedButton(
                              onPressed: () =>
                                  _updateStatus(context, issue.id, 'in_progress'),
                              child: const Text('In Progress'),
                            ),
                            OutlinedButton(
                              onPressed: () =>
                                  _updateStatus(context, issue.id, 'resolved'),
                              child: const Text('Resolve'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Future<void> _updateStatus(
    BuildContext context,
    String issueId,
    String newStatus,
  ) async {
    try {
      await WasteIssueService().updateIssueStatusAdmin(
        issueId: issueId,
        newStatus: newStatus,
        adminId: LocalAuth.instance.currentUser?.uid,
      );
      if (context.mounted) {
        showAdminMessage(context, 'Issue status updated.');
      }
    } catch (error) {
      if (context.mounted) {
        showAdminMessage(context, 'Error: $error');
      }
    }
  }
}
