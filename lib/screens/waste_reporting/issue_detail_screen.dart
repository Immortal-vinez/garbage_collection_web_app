import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:garbage_collection_app/models/waste_issue_model.dart';

class IssueDetailScreen extends StatelessWidget {
  final WasteIssue issue;

  const IssueDetailScreen({super.key, required this.issue});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text('Issue Details', style: GoogleFonts.nunito(fontWeight: FontWeight.w800))),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(issue.title, style: GoogleFonts.nunito(fontSize: 20, fontWeight: FontWeight.w800, color: colors.onSurface)),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                Chip(label: Text(issue.statusDisplay)),
                Chip(label: Text('Priority: ${issue.priority.toUpperCase()}')),
                Chip(label: Text(issue.typeDisplay)),
              ],
            ),
            const SizedBox(height: 20),
            Text('Description', style: GoogleFonts.nunito(fontSize: 16, fontWeight: FontWeight.w700, color: colors.onSurface)),
            const SizedBox(height: 8),
            Text(issue.description, style: GoogleFonts.nunito(color: colors.onSurfaceVariant)),
            const SizedBox(height: 20),
            Text('Location: ${issue.location['address'] ?? 'No address'}', style: GoogleFonts.nunito(fontWeight: FontWeight.w600)),
            if (issue.resolution != null) ...[
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: Colors.green[50], borderRadius: BorderRadius.circular(8)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Resolution', style: GoogleFonts.nunito(fontWeight: FontWeight.w700, color: Colors.green[800])),
                  const SizedBox(height: 8),
                  Text(issue.resolution ?? '', style: GoogleFonts.nunito()),
                ]),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
