import '../../../../core/widgets/app_button.dart';
import 'package:intl/intl.dart';
import '../../../../core/widgets/friendly_error.dart';
import '../../../../core/widgets/state_art.dart';
import 'package:flutter/material.dart';
import '../../../../core/services/local_db_service.dart';
import '../../../../core/theme/cozy_colors.dart';
import '../../../../core/widgets/wellness_panel.dart';
import '../../data/community_moderation_state.dart';

class CommunityModerationScreen extends StatefulWidget {
  const CommunityModerationScreen({super.key, this.state});
  final CommunityModerationState? state;
  @override
  State<CommunityModerationScreen> createState() =>
      _CommunityModerationScreenState();
}

class _CommunityModerationScreenState extends State<CommunityModerationScreen> {
  late final CommunityModerationState _state;
  final _owner = LocalDbService().activeUserId;
  final _controllers = <String, TextEditingController>{};
  String? _busy, _message, _appealing;
  @override
  void initState() {
    super.initState();
    _state = widget.state ?? CommunityModerationState.instance;
    _state.addListener(_changed);
    _state.refresh();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _state.removeListener(_changed);
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _submit(String id) async {
    if (_busy != null || _owner != LocalDbService().activeUserId) return;
    final message = _controllers[id]?.text.trim() ?? '';
    if (message.length < 5 || message.length > 2000) {
      setState(() => _message = 'Write between 5 and 2000 characters.');
      return;
    }
    setState(() {
      _busy = id;
      _message = null;
    });
    try {
      await _state.appeal(id, message);
      if (mounted && _owner == LocalDbService().activeUserId) {
        setState(() {
          _appealing = null;
          _message = 'Appeal submitted. Your status will update after review.';
        });
      }
    } catch (_) {
      if (mounted && _owner == LocalDbService().activeUserId) {
        setState(
          () => _message =
              'Could not submit the appeal. Your text is preserved; refresh and retry.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = context.cozyColors.wellness;
    final sameOwner = _owner == LocalDbService().activeUserId;
    final data = sameOwner ? _state.data : null;
    final decisions = data?['decisions'] is List
        ? (data!['decisions'] as List).whereType<Map>().toList()
        : <Map>[];
    final appeals = data?['appeals'] is List
        ? (data!['appeals'] as List).whereType<Map>().toList()
        : <Map>[];
    final open = _appealing;
    final target = decisions.where((d) => '${d['id']}' == open).firstOrNull;
    final notice = _state.error ?? _message;
    if (sameOwner && target != null) return _appealPage(target, notice);
    return Scaffold(
      appBar: AppBar(title: const Text('Moderation decisions')),
      body: SafeArea(
        child: RefreshIndicator.adaptive(
          onRefresh: () async => _state.refresh(),
          child: ListView(
            padding: EdgeInsets.all(w.page),
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              if (!sameOwner)
                const Text(
                  'Your account changed. Close this screen and reopen it to continue.',
                )
              else ...[
                if (_state.error case final error?)
                  FriendlyError(title: error, onRetry: _state.refresh),
                if (_message case final message?) ...[
                  Semantics(liveRegion: true, child: Text(message)),
                  SizedBox(height: w.gap),
                ],
                if (data == null && _state.error == null)
                  const Text('Loading moderation status...'),
                if (data != null && decisions.isEmpty) ...[
                  const SizedBox(height: 160),
                  const Center(child: StateArt.done()),
                  const SizedBox(height: 24),
                  Text(
                    'Nothing here',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'No moderation decisions.',
                    textAlign: TextAlign.center,
                  ),
                ],
                for (final decision in decisions) ...[
                  _card(
                    decision,
                    appeals
                        .where((row) => row['decision_id'] == decision['id'])
                        .toList(),
                  ),
                  SizedBox(height: w.gap),
                ],
                if (decisions.isNotEmpty)
                  Text(
                    'You can appeal each decision once. No reply time is promised.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  static String _title(Map decision) => switch (decision['kind']) {
    'ban' => 'Posting paused',
    'comment' => 'Comment removed',
    _ => 'Post removed',
  };

  static String? _day(Object? value) {
    final date = DateTime.tryParse('${value ?? ''}');
    return date == null
        ? null
        : DateFormat('d MMMM yyyy').format(date.toLocal());
  }

  Widget _card(Map decision, List<Map> appeals) {
    final theme = Theme.of(context), id = '${decision['id']}';
    final active = decision['status'] == 'active';
    return WellnessPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          Text(_title(decision), style: theme.textTheme.titleMedium),
          Text('${decision['reason'] ?? ''}', style: theme.textTheme.bodySmall),
          if (_day(decision['created_at']) case final day?)
            Text(day, style: theme.textTheme.bodySmall),
          if (!active) Text('Status: ${decision['status']}'),
          if (_day(decision['expires_at']) case final day?) Text('Ends $day'),
          if (decision['kind'] == 'ban' && active)
            const Text(
              'Reading, reporting, blocking and appeals remain available.',
            ),
          for (final appeal in appeals) ...[
            Text('Appeal: ${appeal['status']}'),
            if (appeal['outcome'] != null) Text('${appeal['outcome']}'),
          ],
          if (active && appeals.isEmpty)
            AppButton(
              text: 'Appeal',
              role: AppButtonRole.secondary,
              onPressed: () => setState(() {
                _appealing = id;
                _message = null;
              }),
            ),
        ],
      ),
    );
  }

  Widget _appealPage(Map decision, String? notice) {
    final theme = Theme.of(context), id = '${decision['id']}';
    final page = context.cozyColors.wellness.page;
    void back() => setState(() => _appealing = null);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && _busy == null) back();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: BackButton(onPressed: _busy == null ? back : null),
          title: const Text('Appeal'),
        ),
        body: SafeArea(
          child: ListView(
            padding: EdgeInsets.all(page),
            children: [
              WellnessPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_title(decision), style: theme.textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Text(
                      '${decision['reason'] ?? ''}',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Tell us why this was a mistake',
                style: theme.textTheme.titleSmall,
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _controllers.putIfAbsent(
                  id,
                  TextEditingController.new,
                ),
                minLines: 6,
                maxLines: 10,
                maxLength: 2000,
                enabled: _busy == null,
                decoration: const InputDecoration(
                  hintText: 'Write your reason',
                ),
              ),
              if (notice != null)
                Semantics(liveRegion: true, child: Text(notice)),
              const SizedBox(height: 24),
              WellnessAction(
                label: _busy == id ? 'Submitting appeal...' : 'Submit appeal',
                filled: true,
                onPressed: _busy == null ? () => _submit(id) : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
