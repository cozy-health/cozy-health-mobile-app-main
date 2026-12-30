import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/models/journal_entry.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/blocking_layout.dart';
import '../../../../core/widgets/state_art.dart';
import '../../../../core/widgets/wellness_panel.dart';

/// Shown once after a new entry is saved. Pops 'read', 'another' or null.
class JournalSavedScreen extends StatelessWidget {
  const JournalSavedScreen({super.key, required this.entry});
  final JournalEntry entry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget row(String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      // The value drops under its label when both cannot share a line.
      child: SizedBox(
        width: double.infinity,
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 16,
          children: [
            Text(label, style: theme.textTheme.bodySmall),
            Text(value, style: theme.textTheme.titleSmall),
          ],
        ),
      ),
    );
    return Scaffold(
      body: BlockingLayout(
        art: const StateArt.asset('assets/svg/journaling.svg'),
        title: 'Journal saved',
        message: 'Your words are kept for you.',
        actions: [
          AppButton(text: 'Done', onPressed: () => Navigator.pop(context)),
          const SizedBox(height: 8),
          AppButton(
            text: 'Read entry',
            role: AppButtonRole.secondary,
            onPressed: () => Navigator.pop(context, 'read'),
          ),
          const SizedBox(height: 8),
          AppButton(
            text: 'Write another',
            role: AppButtonRole.tertiary,
            onPressed: () => Navigator.pop(context, 'another'),
          ),
        ],
        children: [
          const SizedBox(height: 20),
          WellnessPanel(
            child: Column(
              children: [
                row('Entry', entry.title ?? 'Journal entry'),
                row(
                  'Saved',
                  'Today, ${DateFormat.jm().format(entry.updatedAt.toLocal())}',
                ),
                row('Who can see it', 'Only you'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
