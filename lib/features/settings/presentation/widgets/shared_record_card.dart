import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/data/mood_recording_catalog.dart';
import '../../../../core/theme/cozy_colors.dart';
import '../../../../core/widgets/wellness_panel.dart';

String _humanize(Object? value) =>
    (value?.toString().trim().replaceAll(RegExp(r'[_-]+'), ' ') ?? '')
        .split(RegExp(r'\s+'))
        .where((s) => s.isNotEmpty)
        .map((s) => '${s[0].toUpperCase()}${s.substring(1)}')
        .join(' ');

Map _data(Map record) => record['data'] as Map? ?? const {};

/// The record's own name, never an internal ID.
String sharedRecordTitle(Map record) {
  if (record['unavailable'] == true) return 'Record unavailable';
  final data = _data(record);
  switch (record['type']) {
    case 'moods':
      final mood = _humanize(data['mood']);
      return mood.isEmpty
          ? 'A moment to check in'
          : 'Feeling ${mood.toLowerCase()}';
    case 'journals':
      final title = data['title']?.toString().trim() ?? '';
      return title.isEmpty ? 'Untitled journal' : title;
    case 'quizzes':
      final title = data['quiz_title']?.toString().trim() ?? '';
      if (title.isNotEmpty) return title;
      return data['quiz_slug']?.toString().replaceAll('-', ' ').toUpperCase() ??
          'Assessment';
    case 'notes':
      return 'A note for your care';
  }
  return 'Shared record';
}

/// The day of the record in words, or null when it is unknown.
String? sharedRecordDay(Map record) {
  if (record['unavailable'] == true) return null;
  final data = _data(record);
  final date = DateTime.tryParse(
    '${data['completed_at'] ?? data['created_at'] ?? ''}',
  );
  return date == null ? null : DateFormat('d MMMM').format(date.toLocal());
}

List<(String, String)> _rows(Map record) {
  if (record['unavailable'] == true) return const [];
  final data = _data(record);
  final strength = num.tryParse('${data['intensity']}');
  return switch (record['type']) {
    'moods' => [
      if (strength != null)
        ('Strength', '${moodIntensityToDisplay(strength.round())} of 5'),
    ],
    'journals' => [
      ('Type', data['type'] == 'voice' ? 'Voice journal' : 'Written journal'),
      if (data['word_count'] != null) ('Words', '${data['word_count']}'),
    ],
    'quizzes' => [
      if (data['score'] != null)
        (
          'Score',
          '${data['score']}${data['maximum_score'] == null ? '' : ' of ${data['maximum_score']}'}',
        ),
      if (_humanize(data['interpretation']).isNotEmpty)
        ('Result', _humanize(data['interpretation'])),
    ],
    _ => const [],
  };
}

/// Explicit, consent-filtered record presentation. Internal IDs and raw
/// timestamps never become display fields, in previews or shared history.
class SharedRecordCard extends StatefulWidget {
  const SharedRecordCard({
    super.key,
    required this.record,
    this.preview = false,
  });

  final Map<String, dynamic> record;
  final bool preview;

  @override
  State<SharedRecordCard> createState() => _SharedRecordCardState();
}

class _SharedRecordCardState extends State<SharedRecordCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final record = widget.record;
    final unavailable = record['unavailable'] == true;
    final type = record['type']?.toString() ?? '';
    final theme = Theme.of(context), text = theme.textTheme;
    final colors = theme.colorScheme;
    final ink = wellnessAccentInk(context);
    final (label, icon) = switch (type) {
      'moods' => ('Mood check-in', Icons.check_circle_outline_rounded),
      'journals' => ('Journal summary', Icons.article_outlined),
      'quizzes' => ('Assessment result', Icons.format_list_bulleted_rounded),
      'notes' => ('Note', Icons.notes_outlined),
      _ => ('Shared record', Icons.description_outlined),
    };
    final content = unavailable
        ? 'Access has changed or this record was removed.'
        : (switch (type) {
                'moods' => _data(record)['note'],
                'notes' => _data(record)['body'],
                _ => null,
              }?.toString().trim() ??
              '');
    final long = content.length > 180 || '\n'.allMatches(content).length > 3;
    final day = sharedRecordDay(record);
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: widget.preview ? colors.outlineVariant : colors.primary,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              children: [
                Text(label, style: text.labelLarge?.copyWith(color: ink)),
                if (day != null) Text(day, style: text.bodySmall),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: context.cozyColors.wellness.accentPanel(colors),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  unavailable ? Icons.lock_outline : icon,
                  size: 22,
                  color: ink,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(sharedRecordTitle(record), style: text.titleMedium),
              ),
            ],
          ),
          for (final (name, value) in _rows(record))
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: text.bodySmall),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      value,
                      textAlign: TextAlign.end,
                      style: text.titleSmall,
                    ),
                  ),
                ],
              ),
            ),
          if (content.isNotEmpty) ...[
            const SizedBox(height: 10),
            if (type == 'moods' && !unavailable)
              Text('Note', style: text.bodySmall),
            Text(
              content,
              maxLines: _expanded || !long ? null : 4,
              overflow: _expanded || !long
                  ? TextOverflow.visible
                  : TextOverflow.ellipsis,
              style: text.bodyMedium,
            ),
            if (long)
              TextButton(
                onPressed: () => setState(() => _expanded = !_expanded),
                child: Text(_expanded ? 'Show less' : 'Read more'),
              ),
          ],
        ],
      ),
    );
  }
}
