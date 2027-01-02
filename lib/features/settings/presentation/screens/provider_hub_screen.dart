import '../../../home/presentation/widgets/feature_tour.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/security_gate.dart';
import '../../../../core/models/journal_entry.dart';
import '../widgets/provider_journal_picker.dart';
import '../../../../core/widgets/motion_widgets.dart';
import '../../../../core/widgets/safety_help_action.dart';
import '../../../../core/widgets/cozy_adaptive_layout.dart';
import 'package:cozy_health/core/widgets/skeleton_loader.dart';
import '../../../journal/presentation/widgets/journal_share_flow.dart';
import '../../../../core/widgets/wellness_sheet.dart';
import '../../../../core/widgets/plan_access_prompt.dart';
import '../../../../core/services/network_status.dart';
import 'dart:async';
import '../../../../core/audio/voice_audio.dart';
import '../../../../core/services/local_db_service.dart';
import '../../../../core/audio/voice_player.dart';
import '../../../../core/audio/voice_recorder_popup.dart';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/api/api_client.dart';
import '../../../../core/api/response_data.dart';
import 'provider_screen.dart';
import '../widgets/shared_record_card.dart';
import '../../data/settings_service.dart';
import 'provider_access_log_screen.dart';
import 'provider_resources_screen.dart';
import 'package:intl/intl.dart' show DateFormat;
import '../../../../core/theme/cozy_colors.dart';
import '../../../../core/widgets/app_pressable.dart';
import '../../../../core/widgets/wellness_panel.dart';
import '../widgets/provider_record_picker.dart';

class ProviderHubScreen extends StatefulWidget {
  const ProviderHubScreen({
    super.key,
    this.apiClient,
    this.settingsService,
    this.onLeaveChat,
    this.onChatChanged,
  });
  final VoidCallback? onLeaveChat;
  final ValueChanged<bool>? onChatChanged;
  final ApiClient? apiClient;
  final SettingsService? settingsService;
  @override
  State<ProviderHubScreen> createState() => _ProviderHubScreenState();
}

class _ProviderHubScreenState extends State<ProviderHubScreen>
    with WidgetsBindingObserver {
  late final ApiClient _api;
  late final SettingsService _settings;
  final _draft = TextEditingController();
  final _scopeChanges = ValueNotifier<int>(0);
  Timer? _timer;
  StreamSubscription<void>? _account;
  String? _owner;
  bool get _offline => networkOffline.value == true;
  bool get _current => mounted && _owner == LocalDbService().activeUserId;
  Future<void> _loadCache() async {
    final owner = _owner;
    final settings = await LocalDbService().settingsBox();
    if (!_current || owner != _owner) return;
    final cached = settings.get('provider_conversations_v1');
    if (cached is Map) {
      final threads = _maps(cached['threads'] ?? []);
      final selected =
          threads.where((t) => t['id'] == _thread?['id']).firstOrNull ??
          threads.firstOrNull;
      setState(() {
        _threads = threads;
        _thread = selected;
        _messages = _maps(
          (cached['messages'] as Map?)?[selected?['id'].toString()] ?? [],
        );
        _loading = false;
      });
    }
  }

  Future<void> _saveCache() async {
    final owner = _owner;
    final settings = await LocalDbService().settingsBox();
    if (!_current || owner != _owner) return;
    final cached = settings.get('provider_conversations_v1');
    final messages = <String, dynamic>{
      if (cached is Map && cached['messages'] is Map)
        ...Map<String, dynamic>.from(cached['messages'] as Map),
      if (_thread != null)
        _thread!['id'].toString(): _messages.length > 500
            ? _messages.sublist(_messages.length - 500)
            : _messages,
    };
    final allowed = _threads.map((t) => t['id'].toString()).toSet();
    messages.removeWhere((id, _) => !allowed.contains(id));
    await settings.put('provider_conversations_v1', {
      'threads': _threads,
      'messages': messages,
    });
  }

  void _connectionChanged() {
    if (!_current) return;
    setState(() {});
    if (!_offline) _refresh();
  }

  Future<void> _start() async {
    try {
      await _loadCache();
    } catch (_) {
      /* A first visit has no cache. */
    }
    if (_current) await _refresh();
  }

  final _seenMessages = <Object?>{};
  List<Map<String, dynamic>> _threads = [], _messages = [], _selected = [];
  Map<String, dynamic>? _activeThread, _pending;
  Map<String, dynamic>? get _thread => _activeThread;
  set _thread(Map<String, dynamic>? value) {
    final changed = (_activeThread == null) != (value == null);
    _activeThread = value;
    if (changed && widget.onChatChanged != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onChatChanged?.call(_activeThread != null);
      });
    }
  }

  bool _loading = true,
      _busy = false,
      _sending = false,
      _more = false,
      _active = true;
  String? _error, _sendError, _recordError;
  Map<String, dynamic>? _connection;
  int _requestSerial = 0;
  String get _path => '/provider-conversations/${_thread!['id']}';
  List<Map<String, dynamic>> _maps(dynamic data) =>
      (data as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
  @override
  void initState() {
    super.initState();
    _api = widget.apiClient ?? ApiClient.instance;
    _settings = widget.settingsService ?? SettingsService(apiClient: _api);
    WidgetsBinding.instance.addObserver(this);
    _owner = LocalDbService().activeUserId;
    _draft.addListener(_draftChanged);
    networkOffline.addListener(_connectionChanged);
    _account = LocalDbService().accountChanges.listen((_) {
      if (!mounted || _owner == LocalDbService().activeUserId) return;
      setState(() {
        _owner = LocalDbService().activeUserId;
        _threads = [];
        _messages = [];
        _thread = null;
        _selected = [];
        _pending = null;
        _draft.clear();
        _requestSerial++;
        _busy = false;
        _loading = true;
        _sending = false;
        _more = false;
        _error = _sendError = _recordError = null;
        _connection = null;
      });
      _scopeChanges.value++;
      unawaited(_start());
    });
    unawaited(_start());
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (_active) _refresh();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _active = state == AppLifecycleState.resumed;
    if (_active) _refresh();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _account?.cancel();
    networkOffline.removeListener(_connectionChanged);
    WidgetsBinding.instance.removeObserver(this);
    _draft.dispose();
    _scopeChanges.dispose();
    super.dispose();
  }

  void _draftChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _refresh() async {
    if (_busy || !_current) return;
    if (_offline) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    final owner = _owner;
    final request = ++_requestSerial;
    _busy = true;
    try {
      final threads = _maps(
        responseMap(await _api.get('/provider-conversations'))['data'],
      );
      if (!_current) return;
      if (owner != _owner) return;
      final oldId = _thread?['id'];
      final thread =
          threads.where((t) => t['id'] == oldId).firstOrNull ??
          threads.firstOrNull;
      if (oldId != thread?['id']) {
        _messages = [];
        _selected = [];
        _pending = null;
        _sendError = _recordError = null;
        _more = false;
        _draft.clear();
        _scopeChanges.value++;
      }
      setState(() {
        _threads = threads;
        _thread = thread;
      });
      if (thread != null) {
        final page = responseMap(
          await _api.get(
            '$_path/messages',
            query: {if (_messages.isNotEmpty) 'since': _messages.last['id']},
          ),
        );
        if (!_current) return;
        if (owner != _owner) return;
        final incoming = _maps(page['data']);
        setState(() {
          if (_messages.isEmpty) _more = page['has_more'] == true;
          final combined = {
            for (final row in [..._messages, ...incoming]) row['id']: row,
          };
          _messages = combined.values.toList();
        });
        if (incoming.isNotEmpty) {
          await _api.post(
            '$_path/read',
            body: {'through': incoming.last['id']},
          );
        }
      } else {
        _messages = [];
      }
      await _saveCache();
      if (_current && owner == _owner) setState(() => _error = null);
      if (_current && owner == _owner && thread == null) {
        final connection = await _settings.getProvider();
        if (_current && owner == _owner) {
          setState(() => _connection = connection);
        }
      }
    } catch (_) {
      if (_current && owner == _owner && request == _requestSerial) {
        setState(() {
          _error = _messages.isEmpty
              ? 'Unable to load your provider. Please try again.'
              : 'Messages may be out of date. Please refresh.';
        });
      }
    } finally {
      if (mounted && owner == _owner && request == _requestSerial) {
        setState(() {
          _busy = false;
          _loading = false;
        });
      }
    }
  }

  Future<void> _older() async {
    if (_offline || !_current) return;
    final owner = _owner;
    final threadId = _thread?['id'];
    try {
      final page = responseMap(
        await _api.get(
          '$_path/messages',
          query: {'before': _messages.first['id']},
        ),
      );
      if (_current && owner == _owner && threadId == _thread?['id']) {
        setState(() {
          _messages = [..._maps(page['data']), ..._messages];
          _more = page['has_more'] == true;
        });
        await _saveCache();
      }
    } catch (_) {
      if (_current && owner == _owner && threadId == _thread?['id']) {
        setState(() => _error = 'Unable to load earlier messages.');
      }
    }
  }

  Future<void> _send() async {
    if (!await ensurePlanAccess(context, 'provider_chat') || !mounted) return;
    if (_offline ||
        !_current ||
        _sending ||
        (_draft.text.trim().isEmpty && _selected.isEmpty)) {
      return;
    }
    final owner = _owner;
    final threadId = _thread?['id'];
    final payload = {
      'content': _draft.text.trim(),
      'records': _selected
          .map((r) => {'type': r['type'], 'id': r['id']})
          .toList(),
    };
    if (_pending == null ||
        _pending!['content'] != payload['content'] ||
        _pending!['records'].toString() != payload['records'].toString()) {
      _pending = {...payload, 'client_id': const Uuid().v4()};
    }
    setState(() {
      _sending = true;
      _sendError = null;
    });
    try {
      await _api.post('$_path/messages', body: _pending);
      if (!_current || owner != _owner || threadId != _thread?['id']) return;
      setState(() {
        _pending = null;
        _draft.clear();
        _selected = [];
      });
      await _refresh();
    } catch (_) {
      if (_current && owner == _owner && threadId == _thread?['id']) {
        setState(
          () => _sendError =
              'Message was not confirmed. Tap Retry send to try again.',
        );
      }
    } finally {
      if (_current && owner == _owner && threadId == _thread?['id']) {
        setState(() => _sending = false);
      }
    }
  }

  Future<void> _recordVoice(BuildContext anchor) async {
    if (_offline || !_current) return;
    final threadId = _thread?['id'] as int?;
    if (threadId == null) return;
    final ownerPath = '/provider-conversations/$threadId';
    var clientId = const Uuid().v4();
    final owner = LocalDbService().activeUserId;
    String? attachmentId, recordedPath;
    await showVoiceRecorder(
      anchor,
      journal: false,
      onConfirm: (audio) async {
        if (_offline) throw StateError('Reconnect before sending a message.');
        if (owner != LocalDbService().activeUserId ||
            threadId != _thread?['id']) {
          throw StateError('Account changed');
        }
        if (recordedPath != audio.path) {
          attachmentId = null;
          clientId = const Uuid().v4();
          recordedPath = audio.path;
        }
        attachmentId ??= await VoiceAudio.upload(
          audio: audio,
          clientId: clientId,
          conversationId: threadId,
          api: _api,
        );
        if (owner != LocalDbService().activeUserId ||
            threadId != _thread?['id']) {
          throw StateError('Account changed');
        }
        if (_offline) throw StateError('Reconnect before sending a message.');
        await _api.post(
          '$ownerPath/messages',
          body: {'client_id': clientId, 'audio_attachment_id': attachmentId},
        );
        await _refresh();
      },
    );
  }

  Future<void> _pick(String type) async {
    if (_offline || !_current || _selected.length >= 10) return;
    if (type == 'journals') return _shareJournal();
    final owner = _owner, id = _thread?['id'];
    final choice = await showWellnessSheet<Map<String, dynamic>>(
      context: context,
      builder: (_) => ProviderRecordPicker(
        api: _api,
        path: _path,
        type: type,
        title: type == 'moods' ? 'a check-in' : 'an assessment result',
        isCurrent: () => _current && owner == _owner && id == _thread?['id'],
        selected: List.of(_selected),
        scopeChanges: _scopeChanges,
      ),
    );
    if (!_current ||
        owner != _owner ||
        id != _thread?['id'] ||
        choice == null) {
      return;
    }
    if (_selected.length >= 10 ||
        _selected.any(
          (r) => r['id'] == choice['id'] && r['type'] == choice['type'],
        )) {
      return;
    }
    // A half-written message must not go out by surprise with the record.
    final alone = _draft.text.trim().isEmpty && _selected.isEmpty;
    final confirmed = await _preview(
      choice,
      action: alone ? 'Send' : 'Add to message',
    );
    if (confirmed != true ||
        !_current ||
        owner != _owner ||
        id != _thread?['id']) {
      return;
    }
    setState(() => _selected.add(choice));
    if (alone && _draft.text.trim().isEmpty) await _send();
  }

  Future<void> _shareJournal() async {
    final owner = _owner, id = _thread?['id'];
    final entries = LocalDbService().journalBox.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    // A page, not a sheet: the journal lock needs the whole screen to cover it.
    final entry = await Navigator.of(context).push<JournalEntry>(
      MaterialPageRoute(
        builder: (_) => SecurityGate(
          journal: true,
          child: Scaffold(
            body: SafeArea(
              child: SingleChildScrollView(
                child: ProviderJournalPicker(entries: entries),
              ),
            ),
          ),
        ),
      ),
    );
    if (!mounted ||
        entry == null ||
        !_current ||
        owner != _owner ||
        id != _thread?['id']) {
      return;
    }
    await showJournalShareFlow(context, entry, apiClient: _api);
    if (_current && owner == _owner) await _refresh();
  }

  Future<bool?> _preview(Map<String, dynamic> record, {String? action}) {
    final owner = _owner, threadId = _thread?['id'];
    return Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ListenableBuilder(
          listenable: _scopeChanges,
          builder: (context, _) {
            final valid =
                _current && owner == _owner && threadId == _thread?['id'];
            return Scaffold(
              appBar: AppBar(title: const Text('Record preview')),
              body: SafeArea(
                child: ListView(
                  padding: EdgeInsets.all(context.cozyColors.wellness.page),
                  children: valid
                      ? [
                          Text(
                            'Check what your provider will receive.',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          const SizedBox(height: 8),
                          SharedRecordCard(record: record, preview: true),
                        ]
                      : const [
                          Text(
                            'The account or conversation changed. Close this preview and reopen it.',
                          ),
                        ],
                ),
              ),
              bottomNavigationBar: SafeArea(
                minimum: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (valid && action != null) ...[
                      AppButton(
                        text: action,
                        onPressed: () => Navigator.pop(context, true),
                      ),
                      const SizedBox(height: 8),
                    ],
                    AppButton(
                      text: action == null || !valid ? 'Done' : 'Cancel',
                      role: AppButtonRole.tertiary,
                      onPressed: () => Navigator.pop(context, false),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  String _recordCategory(String type) => switch (type) {
    'moods' => 'Mood check-in',
    'journals' => 'Journal entry',
    'quizzes' => 'Assessment result',
    _ => 'Record',
  };

  Future<void> _manage() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProviderScreen(settingsService: _settings),
      ),
    );
    if (mounted) _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final w = context.cozyColors.wellness;
    final t = Theme.of(context);
    final canvas = w.canvas(t.brightness, MediaQuery.highContrastOf(context));
    return Scaffold(
      backgroundColor: canvas,
      body: SafeArea(
        child: CozyDuoListDetail(
          top: MediaQuery.paddingOf(context).top,
          listFraction: .34,
          showDetail: true,
          detailBackground: canvas,
          list: _providerList(),
          detail: CozyContentWidth(
            maxWidth: 720,
            child: LayoutBuilder(
              builder: (context, box) {
                final compact = box.maxHeight < 400;
                final showBack = _thread != null && widget.onLeaveChat != null;
                final scrollSafetyNote =
                    (compact && showBack) ||
                    MediaQuery.textScalerOf(context).scale(14) > 21;
                final name = _thread?['name']?.toString() ?? 'Your provider';
                return Column(
                  children: [
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        w.small,
                        compact ? 0 : w.small,
                        w.small,
                        compact ? 0 : w.contentGap,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          // On short screens the note is hidden, so keep Help here.
                          SizedBox(
                            width: 72,
                            child: showBack
                                ? Row(
                                    children: [
                                      BackButton(onPressed: widget.onLeaveChat),
                                    ],
                                  )
                                : compact && !scrollSafetyNote
                                ? const Center(child: SafetyHelpAction())
                                : null,
                          ),
                          Expanded(child: _who(name, compact: compact)),
                          SizedBox(
                            width: 72,
                            child: _thread == null ? null : _providerMenu(),
                          ),
                        ],
                      ),
                    ),
                    if (!compact && !scrollSafetyNote)
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: w.page),
                        child: const SafetyHelpAction(providerNote: true),
                      ),
                    Expanded(
                      child: FadeIn(
                        loading: _loading && _threads.isEmpty,
                        child: _loading && _threads.isEmpty
                            ? const ScreenSkeleton()
                            : _thread == null
                            ? _connectionState(showSafetyNote: scrollSafetyNote)
                            : _conversation(showSafetyNote: scrollSafetyNote),
                      ),
                    ),
                    if (_thread != null) _composer(),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  /// Avatar and name. Opens the provider's page once there is a conversation.
  Widget _who(String name, {required bool compact}) {
    final t = Theme.of(context), c = t.colorScheme;
    final ready = _thread != null;
    final w = context.cozyColors.wellness;
    final avatar = Container(
      width: w.providerSize,
      height: w.providerSize,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            w.accentPanel(c),
            t.brightness == Brightness.dark
                ? w.tabFill(true)
                : w.providerGradientEnd,
          ],
        ),
      ),
      child: ready
          ? Text(
              _initials(name),
              style: t.textTheme.titleLarge?.copyWith(
                color: t.brightness == Brightness.dark
                    ? w.tabInk(true)
                    : c.primary,
                fontWeight: FontWeight.w600,
              ),
            )
          : Icon(
              Icons.medical_services_outlined,
              color: wellnessAccentInk(context),
            ),
    );
    final pill = Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              name,
              style: t.textTheme.titleSmall,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (ready) const Icon(Icons.chevron_right, size: 18),
        ],
      ),
    );
    final content = compact
        ? pill
        : Column(
            mainAxisSize: MainAxisSize.min,
            children: [avatar, const SizedBox(height: 6), pill],
          );
    if (!ready) return Center(child: content);
    return Center(
      child: AppPressable(
        key: const ValueKey('provider-profile'),
        label: 'Open $name profile',
        onPressed: _openProfile,
        child: content,
      ),
    );
  }

  String _initials(String name) {
    final words = name
        .replaceFirst(RegExp(r'^(Dr|Mr|Mrs|Ms)\.?\s+'), '')
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .take(2);
    final letters = words.map((word) => word.characters.first).join();
    return letters.isEmpty ? '?' : letters.toUpperCase();
  }

  Widget _providerMenu() => PopupMenuButton<String>(
    tooltip: 'Provider options',
    icon: const Icon(Icons.more_horiz),
    onSelected: (value) {
      if (value == 'switch') {
        _chooseProvider();
      } else if (value == 'settings') {
        _manage();
      } else {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => ProviderAccessLogScreen(settingsService: _settings),
          ),
        );
      }
    },
    itemBuilder: (_) => [
      if (_threads.length > 1)
        PopupMenuItem(
          value: 'switch',
          enabled: !_sending && !_busy,
          child: const _MenuRow(Icons.swap_horiz_rounded, 'Switch provider'),
        ),
      PopupMenuItem(
        value: 'settings',
        enabled: !_offline,
        child: const _MenuRow(Icons.settings_outlined, 'Connection settings'),
      ),
      PopupMenuItem(
        value: 'log',
        enabled: !_offline,
        child: const _MenuRow(
          Icons.description_outlined,
          'Provider access log',
        ),
      ),
    ],
  );

  /// Everything about this connection that is not a message.
  Future<void> _openProfile() async {
    final owner = _owner;
    final id = _thread?['id'];
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (page) => ListenableBuilder(
          listenable: _scopeChanges,
          builder: (page, _) => StatefulBuilder(
            builder: (page, refresh) {
              final t = Theme.of(page), w = page.cozyColors.wellness;
              // Never show one account's records to the next one.
              if (!_current || owner != _owner || id != _thread?['id']) {
                return Scaffold(
                  appBar: AppBar(),
                  body: const Center(
                    child: Text('Account changed. Reopen this screen.'),
                  ),
                );
              }
              final name = _thread!['name'].toString();
              final records = _messages
                  .expand((m) => _maps(m['records'] ?? []))
                  .toList();
              Widget row(String label, IconData icon, VoidCallback? onTap) =>
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Material(
                      color: t.colorScheme.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(color: t.colorScheme.outlineVariant),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: ListTile(
                        minTileHeight: 60,
                        leading: Icon(icon, color: wellnessAccentInk(context)),
                        title: Text(label),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: onTap,
                      ),
                    ),
                  );
              return Scaffold(
                backgroundColor: w.canvas(
                  t.brightness,
                  MediaQuery.highContrastOf(page),
                ),
                appBar: AppBar(backgroundColor: Colors.transparent),
                body: SafeArea(
                  child: ListView(
                    padding: EdgeInsets.all(w.page),
                    children: [
                      Center(
                        child: CircleAvatar(
                          radius: 40,
                          backgroundColor: t.colorScheme.primary,
                          foregroundColor: t.colorScheme.onPrimary,
                          child: Text(
                            _initials(name),
                            style: const TextStyle(fontSize: 24),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        name,
                        textAlign: TextAlign.center,
                        style: t.textTheme.headlineSmall,
                      ),
                      Text(
                        'Your provider',
                        textAlign: TextAlign.center,
                        style: t.textTheme.bodySmall,
                      ),
                      const SizedBox(height: 24),
                      Text('Shared by you', style: t.textTheme.titleMedium),
                      const SizedBox(height: 10),
                      if (records.isEmpty)
                        const WellnessPanel(
                          child: Text(
                            'No records shared in this conversation yet.',
                          ),
                        )
                      else
                        for (final record in records)
                          SharedRecordCard(record: record),
                      if (_more)
                        WellnessAction(
                          label: 'Load earlier shared records',
                          onPressed: _offline || _busy
                              ? null
                              : () async {
                                  await _older();
                                  if (page.mounted) refresh(() {});
                                },
                        ),
                      const SizedBox(height: 24),
                      row(
                        'Resources from $name',
                        Icons.menu_book_outlined,
                        () => Navigator.of(page).push(
                          MaterialPageRoute<void>(
                            builder: (_) => ProviderResourcesScreen(
                              settingsService: _settings,
                            ),
                          ),
                        ),
                      ),
                      row(
                        'Connection settings',
                        Icons.tune,
                        _offline ? null : _manage,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _providerList() => ListView(
    padding: EdgeInsets.all(
      context.cozyColors.wellness.page,
    ).copyWith(bottom: wellnessFloatingClearance(context)),
    children: [
      Text('Conversations', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 12),
      for (final thread in _threads)
        ListTile(
          title: Text(thread['name'].toString()),
          selected: thread['id'] == _thread?['id'],
          onTap: _sending || _busy
              ? null
              : () => _selectProvider(thread['id'] as int, _owner),
        ),
      if (_threads.isEmpty) const Text('Connected providers appear here.'),
    ],
  );

  Widget _connectionState({required bool showSafetyNote}) {
    final w = context.cozyColors.wellness, t = Theme.of(context);
    final pending = (_connection?['provider'] as Map?)?['status'] == 'pending';
    final linked = _connection?['has_provider'] == true;
    final title = _error != null
        ? 'Connection unavailable'
        : pending
        ? 'Invitation pending'
        : linked
        ? 'Your provider is connected'
        : 'Connect a provider';
    return ListView(
      padding: EdgeInsets.all(
        w.page,
      ).copyWith(bottom: wellnessFloatingClearance(context)),
      children: [
        if (showSafetyNote) const SafetyHelpAction(providerNote: true),
        WellnessPanel(
          tinted: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: t.textTheme.headlineSmall),
              SizedBox(height: w.small),
              Text(
                _error ??
                    (pending
                        ? 'Review your invitation to check its status or request a new code.'
                        : linked
                        ? 'Your conversation couldn’t be loaded.'
                        : 'Connect with your provider to send messages and share the records you choose.'),
              ),
              SizedBox(height: w.sectionSpacing),
              if (_error == null && !linked && !pending && !_offline)
                ScreenGuide(
                  id: 'provider',
                  title: 'Connect your provider here',
                  message:
                      'Your provider gives you a code. Nothing is shared until you choose.',
                  onShow: _manage,
                  child: WellnessAction(
                    label: _error != null || linked
                        ? 'Try again'
                        : pending
                        ? 'Review invitation'
                        : 'Connect provider',
                    filled: true,
                    onPressed: _offline
                        ? null
                        : _error != null || linked
                        ? _refresh
                        : _manage,
                  ),
                )
              else
                WellnessAction(
                  label: _error != null || linked
                      ? 'Try again'
                      : pending
                      ? 'Review invitation'
                      : 'Connect provider',
                  filled: true,
                  onPressed: _offline
                      ? null
                      : _error != null || linked
                      ? _refresh
                      : _manage,
                ),
            ],
          ),
        ),
        SizedBox(height: w.sectionSpacing),
        const Text('You choose what to share'),
        SizedBox(height: w.small),
        const Text(
          'Connecting a provider does not automatically share your mood records or journal entries.',
        ),
        if (_offline) ...[
          SizedBox(height: w.gap),
          const Text('You are offline. Reconnect to manage your connection.'),
        ],
      ],
    );
  }

  Future<void> _chooseProvider() async {
    final owner = _owner;
    final id = await showWellnessSheet<int>(
      context: context,
      builder: (context) => ListenableBuilder(
        listenable: _scopeChanges,
        builder: (context, _) => WellnessSheet(
          title: 'Choose a provider',
          children: [
            const Text(
              'Messages and shared records belong to the selected conversation.',
            ),
            SizedBox(height: context.cozyColors.wellness.gap),
            if (!_current || owner != _owner)
              const Text(
                'The account changed. Close this chooser and reopen it.',
              )
            else
              for (final thread in _threads)
                WellnessSheetOption(
                  label: thread['name'].toString(),
                  selected: thread['id'] == _thread?['id'],
                  onPressed: () => Navigator.pop(context, thread['id']),
                ),
            const SizedBox(height: 12),
            WellnessAction(
              label: 'Cancel',
              onPressed: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
    await _selectProvider(id, owner);
  }

  Future<void> _selectProvider(int? id, String? owner) async {
    if (!_current || owner != _owner || id == null || _sending || _busy) return;
    final chosen = _threads.where((t) => t['id'] == id).firstOrNull;
    if (chosen == null || chosen['id'] == _thread?['id']) return;
    setState(() {
      _thread = chosen;
      _messages = [];
      _selected = [];
      _pending = null;
      _sendError = _recordError = _error = null;
      _draft.clear();
      _more = false;
      _scopeChanges.value++;
    });
    if (_offline) {
      await _loadCache();
    } else {
      await _refresh();
    }
  }

  Widget _notice(
    String text, {
    VoidCallback? retry,
    String label = 'Try again',
  }) => Padding(
    padding: EdgeInsets.only(bottom: context.cozyColors.wellness.contentGap),
    child: WellnessPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(liveRegion: true, child: Text(text)),
          if (retry != null) WellnessAction(label: label, onPressed: retry),
        ],
      ),
    ),
  );

  Widget _conversation({required bool showSafetyNote}) {
    final w = context.cozyColors.wellness, t = Theme.of(context);
    final children = <Widget>[
      if (_more)
        WellnessAction(
          label: 'Load earlier messages',
          onPressed: _offline || _busy ? null : _older,
        ),
      if (_offline)
        _notice(
          'You are offline. Saved conversations are available to read. Reconnect to send messages.',
        ),
      if (_error != null && !_offline)
        _notice(_error!, retry: _busy ? null : _refresh),
      if (_messages.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 48),
          child: Column(
            children: [
              CircleAvatar(
                radius: 48,
                backgroundColor: t.colorScheme.primary.withValues(alpha: .12),
                child: Icon(
                  Icons.forum_outlined,
                  size: 44,
                  color: wellnessAccentInk(context),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Start a conversation',
                textAlign: TextAlign.center,
                style: t.textTheme.titleLarge,
              ),
              SizedBox(height: w.small),
              const Text(
                'Send a message or share a check-in with your connected provider.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
    ];
    DateTime? last;
    for (final m in _messages) {
      final records = _maps(m['records'] ?? []);
      final date = DateTime.tryParse('${m['created_at']}')?.toLocal();
      // Shared record content intentionally exposes no timestamps or IDs.
      if (records.isEmpty &&
          date != null &&
          (last == null ||
              date.year != last.year ||
              date.month != last.month ||
              date.day != last.day)) {
        children.add(
          Padding(
            padding: EdgeInsets.symmetric(vertical: w.contentGap),
            child: Center(
              child: Text(
                DateFormat('EEE HH:mm').format(date),
                style: t.textTheme.bodySmall,
              ),
            ),
          ),
        );
        last = date;
      }
      children.add(
        ArriveIn(
          key: ValueKey('arrive-${m['id']}'),
          animate: _seenMessages.add(m['id']),
          child: _message(m),
        ),
      );
    }
    if (_recordError != null) {
      children.add(
        _notice(
          _recordError!,
          retry: () => setState(() => _recordError = null),
          label: 'Dismiss',
        ),
      );
    }
    if (_sendError != null) {
      children.add(
        _notice(
          _sendError!,
          retry: _offline || _sending ? null : _send,
          label: 'Try again',
        ),
      );
    }
    if (_selected.isNotEmpty) children.add(_selectedRecords());
    if (showSafetyNote) {
      children.add(const SafetyHelpAction(providerNote: true));
    }
    return Align(
      alignment: Alignment.topCenter,
      child: ListView(
        shrinkWrap: true,
        reverse: true,
        padding: EdgeInsets.symmetric(horizontal: w.page, vertical: w.small),
        children: children.reversed.toList(),
      ),
    );
  }

  Widget _message(Map<String, dynamic> m) {
    final w = context.cozyColors.wellness, c = Theme.of(context).colorScheme;
    final mine = m['sender'] == 'patient', records = _maps(m['records'] ?? []);
    // Plain text of my own gets the solid bubble; cards and audio keep a light one.
    final solid = mine && records.isEmpty && m['audio'] is! Map;
    return Padding(
      padding: EdgeInsets.only(bottom: w.contentGap),
      child: Align(
        alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
        child: Row(
          mainAxisAlignment: mine
              ? MainAxisAlignment.end
              : MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (!mine && records.isEmpty) ...[
              CircleAvatar(
                radius: w.label,
                backgroundColor: w.accentPanel(c),
                child: Text(
                  _initials(_thread?['name']?.toString() ?? ''),
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: wellnessAccentInk(context),
                  ),
                ),
              ),
              SizedBox(width: w.small),
            ],
            Flexible(
              child: Container(
                constraints: records.isEmpty
                    ? BoxConstraints(maxWidth: mine ? 250 : 282)
                    : null,
                width: records.isNotEmpty ? double.infinity : null,
                padding: records.isEmpty
                    ? EdgeInsets.symmetric(
                        horizontal: w.gap,
                        vertical: w.contentGap,
                      )
                    : EdgeInsets.zero,
                decoration: BoxDecoration(
                  color: records.isNotEmpty
                      ? Colors.transparent
                      : solid
                      ? c.primary
                      : mine
                      ? w.accentPanel(c)
                      : c.surface,
                  border: records.isEmpty && !mine
                      ? Border.all(color: c.outlineVariant)
                      : null,
                  borderRadius: BorderRadius.circular(w.messageRadius),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ...records.map(
                      (r) => r['type'] == 'journal_shares'
                          ? _JournalCopyCard(
                              label:
                                  (r['data'] as Map?)?['label']?.toString() ??
                                  'Shared journal entry',
                              unavailable: r['unavailable'] == true,
                              onOpen: _offline
                                  ? null
                                  : () => showSharedJournalCopy(
                                      context,
                                      linkId: _thread!['id'].toString(),
                                      shareId: r['id'].toString(),
                                    ),
                            )
                          : SharedRecordCard(record: r),
                    ),
                    if (m['audio'] is Map)
                      VoicePlayer(
                        key: ValueKey(m['id']),
                        source:
                            '/audio-attachments/${(m['audio'] as Map)['id']}',
                        duration: (m['audio'] as Map)['duration'] as int? ?? 0,
                        api: _api,
                      ),
                    if ((m['content'] ?? '').toString().isNotEmpty)
                      Text(
                        m['content'].toString(),
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: solid ? c.onPrimary : c.onSurface,
                          height: 1.35,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _recordTitle(Map<String, dynamic> r) {
    final data = r['data'] as Map? ?? {};
    return '${_recordCategory(r['type'].toString())}${data['title'] != null
        ? ' · ${data['title']}'
        : data['mood'] != null
        ? ' · ${data['mood']}'
        : ''}';
  }

  Widget _selectedRecords() {
    final w = context.cozyColors.wellness;
    return WellnessPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${_selected.length} of 10 records selected'),
          for (final r in _selected)
            Row(
              children: [
                Expanded(
                  child: AppPressable(
                    label: 'Preview ${_recordTitle(r)}',
                    onPressed: () => _preview(r),
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: w.contentGap),
                      child: Text(_recordTitle(r)),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Remove ${_recordTitle(r)}',
                  onPressed: _sending
                      ? null
                      : () => setState(() => _selected.remove(r)),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _shareRecordButton() {
    final enabled = !_offline && !_sending && _current && _selected.length < 10;
    final flags = _thread!['consent_flags'] as Map? ?? {};
    final theme = Theme.of(context);
    const types = {
      'moods': Icons.check_circle_outline_rounded,
      'journals': Icons.article_outlined,
      'quizzes': Icons.format_list_bulleted_rounded,
    };
    return PopupMenuButton<String>(
      enabled: enabled,
      tooltip: 'Share a record',
      style: IconButton.styleFrom(
        side: BorderSide(color: theme.colorScheme.outlineVariant),
        backgroundColor: theme.colorScheme.surface,
      ),
      icon: Icon(
        Icons.add_rounded,
        color: enabled ? wellnessAccentInk(context) : null,
      ),
      color: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      constraints: const BoxConstraints(minWidth: 250, maxWidth: 280),
      position: PopupMenuPosition.over,
      offset: Offset(
        0,
        types.keys.every((type) => flags[type] == true) ? -178 : -226,
      ),
      onSelected: _pick,
      itemBuilder: (_) => [
        for (final MapEntry(key: type, value: icon) in types.entries) ...[
          if (type != 'moods') const PopupMenuDivider(height: 1),
          PopupMenuItem(
            value: type,
            enabled: flags[type] == true,
            child: Row(
              children: [
                Expanded(child: Text(_recordCategory(type))),
                Icon(
                  flags[type] == true ? icon : Icons.lock_outline,
                  size: 20,
                  color: flags[type] == true
                      ? wellnessAccentInk(context)
                      : theme.disabledColor,
                ),
              ],
            ),
          ),
        ],
        if (types.keys.any((type) => flags[type] != true)) ...[
          const PopupMenuDivider(height: 1),
          PopupMenuItem(
            enabled: false,
            height: 40,
            child: Text(
              'Turn on sharing in Connection settings.',
              style: theme.textTheme.bodySmall,
            ),
          ),
        ],
      ],
    );
  }

  Widget _composer() {
    final w = context.cozyColors.wellness, c = Theme.of(context).colorScheme;
    final enabled = !_offline && !_sending && _current;
    final canSend =
        enabled && (_draft.text.trim().isNotEmpty || _selected.isNotEmpty);
    final label = _sending
        ? 'Sending…'
        : _pending != null
        ? 'Try again'
        : 'Send';
    final input = TextField(
      key: const ValueKey('provider-message-input'),
      controller: _draft,
      enabled: enabled,
      minLines: 1,
      maxLines: 4,
      maxLength: 5000,
      style: Theme.of(context).textTheme.bodyMedium,
      decoration: InputDecoration(
        hintText: 'Write a message…',
        filled: true,
        fillColor: c.surface,
        counterText: '',
        contentPadding: EdgeInsets.all(w.contentGap),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(w.tileRadius),
          borderSide: BorderSide(color: c.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(w.tileRadius),
          borderSide: BorderSide(color: c.outlineVariant),
        ),
      ),
    );
    final share = _shareRecordButton();
    final voice = Builder(
      builder: (anchor) => IconButton(
        tooltip: 'Record voice message',
        style: IconButton.styleFrom(
          side: BorderSide(color: c.outlineVariant),
          backgroundColor: c.surface,
        ),
        icon: const Icon(Icons.mic_none_rounded),
        onPressed: enabled ? () => _recordVoice(anchor) : null,
      ),
    );
    final send = Tooltip(
      message: label,
      child: AppPressable(
        key: const ValueKey('provider-send'),
        label: label,
        onPressed: canSend ? _send : null,
        child: Container(
          width: w.touch,
          height: w.touch,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: canSend ? c.primary : c.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(w.tileRadius),
          ),
          child: _sending
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Icon(
                  Icons.arrow_upward_rounded,
                  color: canSend ? c.onPrimary : c.onSurfaceVariant,
                ),
        ),
      ),
    );
    return Container(
      padding: EdgeInsets.symmetric(horizontal: w.page, vertical: w.small),
      child: Row(
        children: [
          share,
          SizedBox(width: w.small),
          Expanded(child: input),
          SizedBox(width: w.small),
          voice,
          send,
        ],
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow(this.icon, this.label);
  final IconData icon;
  final String label;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
      const SizedBox(width: 12),
      Flexible(child: Text(label)),
    ],
  );
}

/// The server keeps the title and words out of the chat, so this names neither.
class _JournalCopyCard extends StatelessWidget {
  const _JournalCopyCard({
    required this.label,
    required this.unavailable,
    required this.onOpen,
  });
  final String label;
  final bool unavailable;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), ink = wellnessAccentInk(context);
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.colorScheme.primary),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Journal entry',
            style: theme.textTheme.labelLarge?.copyWith(color: ink),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              unavailable ? Icons.lock_outline : Icons.article_outlined,
              color: ink,
            ),
            title: Text(unavailable ? 'No longer shared' : label),
            subtitle: Text(
              unavailable
                  ? 'Your provider can no longer open it.'
                  : 'Whole entry shared',
            ),
          ),
          if (!unavailable)
            TextButton(
              onPressed: onOpen,
              child: const Text('View or stop sharing'),
            ),
        ],
      ),
    );
  }
}
