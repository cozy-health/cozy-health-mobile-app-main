import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/models/journal_entry.dart';
import '../../../../core/widgets/wellness_panel.dart';
import '../../../../core/widgets/wellness_sheet.dart';

/// Picks a whole entry. The journal's own share flow then shows the preview.
class ProviderJournalPicker extends StatelessWidget {
  const ProviderJournalPicker({super.key, required this.entries});
  final List<JournalEntry> entries;

  @override
  Widget build(BuildContext context) => WellnessSheet(
    title: 'Choose a journal entry',
    children: [
      const Text('Your whole entry is sent. You see it first.'),
      const SizedBox(height: 16),
      if (entries.isEmpty) const Text('You have no journal entries yet.'),
      for (final entry in entries)
        WellnessSheetOption(
          label: entry.title?.trim().isNotEmpty == true
              ? entry.title!.trim()
              : entry.type == 'voice'
              ? 'Voice note'
              : 'Journal entry',
          subtitle: [
            DateFormat('d MMMM').format(entry.createdAt.toLocal()),
            if (entry.body.trim().isNotEmpty) _snippet(entry.body.trim()),
          ].join(' · '),
          onPressed: () => Navigator.pop(context, entry),
        ),
      WellnessAction(label: 'Cancel', onPressed: () => Navigator.pop(context)),
    ],
  );

  static String _snippet(String body) {
    final line = body.replaceAll(RegExp(r'\s+'), ' ');
    return line.characters.length > 40 ? '${line.characters.take(40)}…' : line;
  }
}
