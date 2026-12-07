import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:garbage_collection_app/constants/app_colors.dart';
import 'package:garbage_collection_app/services/waste_issue_service.dart';
import 'package:garbage_collection_app/models/waste_issue_model.dart';

class MyIssuesScreen extends StatefulWidget {
  const MyIssuesScreen({super.key});

  @override
  State<MyIssuesScreen> createState() => _MyIssuesScreenState();
}

class _MyIssuesScreenState extends State<MyIssuesScreen> {
  String _selectedFilter = 'all';
  final _service = WasteIssueService();

  @override
  Widget build(BuildContext context) {
    final _ = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text('My Waste Reports', style: GoogleFonts.nunito(fontWeight: FontWeight.w800)),
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Wrap(
              spacing: 8,
              children: ['all', 'reported', 'acknowledged', 'in_progress', 'resolved', 'rejected'].map((filter) {
                final isSelected = _selectedFilter == filter;
                return FilterChip(
                  label: Text(filter[0].toUpperCase() + filter.substring(1).replaceAll('_', ' ')),
                  selected: isSelected,
                  onSelected: (selected) => setState(() => _selectedFilter = filter),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: StreamBuilder<List<WasteIssue>>(
              stream: _service.getUserIssues(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                var issues = snapshot.data ?? [];
                if (_selectedFilter != 'all') {
                  issues = issues.where((i) => i.status == _selectedFilter).toList();
                }

                if (issues.isEmpty) {
                  return Center(
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Icon(Icons.info_outline, size: 48, color: Colors.grey),
                      const SizedBox(height: 16),
                      Text('No waste reports yet', style: GoogleFonts.nunito(fontSize: 16, fontWeight: FontWeight.w700)),
                    ]),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: issues.length,
                  itemBuilder: (context, index) {
                    final issue = issues[index];
                    final emoji = {'overflowing_bin': '🗑️', 'missed_pickup': '⏰', 'damaged_container': '📦', 'illegal_dumping': '⚠️', 'other': '❓'}[issue.type] ?? '📋';
                    return Card(
                      margin: const EdgeInsets.symmetric(vertical: 8),
                      child: ListTile(
                        leading: Text(emoji, style: const TextStyle(fontSize: 24)),
                        title: Text(issue.title, style: GoogleFonts.nunito(fontWeight: FontWeight.w700)),
                        subtitle: Text(issue.statusDisplay, style: GoogleFonts.nunito(fontSize: 12)),
                        trailing: issue.isUserEditable ? Icon(Icons.edit, color: AppColors.primaryGreen) : null,
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
