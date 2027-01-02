import '../../../home/presentation/widgets/feature_tour.dart';
import 'journal_saved_screen.dart';
import '../../../notifications/presentation/widgets/notification_bell.dart';
import '../../../../core/data/mood_recording_catalog.dart';
import '../../../../core/utils/haptics.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/safety_help_action.dart';
import '../../../../core/widgets/cozy_adaptive_layout.dart';
import '../../../../core/widgets/wellness_sheet.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/theme/cozy_colors.dart';
import '../../../../core/widgets/plan_access_prompt.dart';
import '../../../../core/widgets/wellness_panel.dart';
import '../widgets/journal_share_flow.dart';
import '../../../../core/storage/token_storage.dart';
import 'package:cozy_health/core/theme/app_surface.dart';
import 'package:cozy_health/core/widgets/skeleton_loader.dart';
import 'package:cozy_health/core/widgets/app_snackbar.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/mood_artwork.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/security_gate.dart';

import 'package:uuid/uuid.dart';
import '../../../../core/audio/voice_audio.dart';
import '../../../../core/audio/voice_player.dart';
import '../../../../core/audio/voice_recorder_popup.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../crisis/presentation/screens/crisis_screens.dart';
import '../../../crisis/services/crisis_detector.dart';
import '../../../../core/repositories/journal_repository.dart';
import '../../../../core/models/journal_entry.dart';
import '../../../../core/models/sync_item.dart';
import '../../../../core/repositories/mood_repository.dart';
import '../../../../core/services/local_db_service.dart';

enum JournalViewState { populated, empty, loading }

class JournalScreen extends StatefulWidget {
  const JournalScreen({
    super.key,
    this.viewState = JournalViewState.populated,
    this.openCompose = false,
    this.recordVoiceOnOpen = false,
    this.initialPrompt,
  });

  final JournalViewState viewState;
  final bool openCompose;
  final bool recordVoiceOnOpen;
  final JournalPrompt? initialPrompt;

  @override
  State<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends State<JournalScreen>
    with SingleTickerProviderStateMixin {
  final CrisisDetector _crisisDetector = const CrisisDetector();
  late final AnimationController _entranceController;

  String _filter = 'All';
  final Set<String> _activeTags = {};
  String _dateRange = 'All time';
  final JournalRepository _repo = JournalRepository();
  String? _openEntryId;
  String? _openEntryOwner;
  int? _openEntryGeneration;

  void _selectEntry(JournalEntry entry) => setState(() {
    _openEntryId = entry.id;
    _openEntryOwner = LocalDbService().activeUserId;
    _openEntryGeneration = TokenStorage.generation;
  });

  /// Large flat screens show entries side by side.
  bool _isGridTablet(BuildContext context) =>
      MediaQuery.sizeOf(context).shortestSide > 600 &&
      !CozyDuoLayout.sideNavigation(context) &&
      CozyDuoLayout.separatingFold(context) == null;

  void _closeEntry() => setState(() {
    _openEntryId = null;
    _openEntryOwner = null;
    _openEntryGeneration = null;
  });

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (MediaQuery.of(context).disableAnimations) {
        _entranceController.value = 1;
      } else {
        _entranceController.forward();
      }
      if (widget.recordVoiceOnOpen) unawaited(_openVoiceRecording());
      if (widget.openCompose) {
        unawaited(
          _openEditor(
            type: widget.initialPrompt == null ? 'free' : 'guided',
            prompt: widget.initialPrompt,
          ),
        );
      }
    });
  }

  @override
  void dispose() {
    _entranceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.viewState == JournalViewState.loading) {
      return const _JournalLoading();
    }

    final side = CozyDuoLayout.sideControls(
      context,
      MediaQuery.sizeOf(context),
    );
    const barHeight = 84.0;
    final top = MediaQuery.paddingOf(context).top + (side ? 0 : barHeight);
    final theme = Theme.of(context);
    final canvas = context.cozyColors.wellness.canvas(
      theme.brightness,
      MediaQuery.highContrastOf(context),
    );
    return CozyDuoPage(
      backgroundColor: canvas,
      toolbar: AppBar(
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: canvas,
        toolbarHeight: barHeight,
        titleSpacing: 20,
        centerTitle: false,
        automaticallyImplyLeading: false,
        leading: Navigator.of(context).canPop() ? const BackButton() : null,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Your journal',
              style: AppTextStyles.heading1.copyWith(
                color: theme.colorScheme.onSurface,
                fontSize: context.cozyColors.wellness.tabTitle,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              'Private to you',
              style: context.cozyColors.wellness.subtitleStyle.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        actions: [
          IconButton.outlined(
            tooltip: 'Search journal',
            onPressed: () =>
                _openSearch(LocalDbService().getAllJournalEntries()),
            icon: const Icon(Icons.search_rounded),
          ),
          const SizedBox(width: 4),
          const NotificationBell(),
          const SizedBox(width: 12),
        ],
      ),
      body: CozyContentWidth(
        maxWidth: 1100,
        child: SafeArea(
          child: StreamBuilder<List<JournalEntry>>(
            stream: _repo.watchJournalEntries(),
            initialData: LocalDbService().getAllJournalEntries(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting &&
                  !snapshot.hasData) {
                return const _JournalLoading();
              }

              final allEntries = snapshot.data ?? const [];
              final entries = _filteredEntries(allEntries);
              final weekAgo = DateTime.now().subtract(const Duration(days: 7));
              final thisWeek = entries
                  .where((e) => e.createdAt.isAfter(weekAgo))
                  .toList();
              final earlier = entries
                  .where((e) => !e.createdAt.isAfter(weekAgo))
                  .toList();

              if (allEntries.isEmpty) {
                final theme = Theme.of(context);
                final dark = theme.brightness == Brightness.dark;
                return Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: ColoredBox(
                            color: dark
                                ? AppColors.surfaceSubtleDark
                                : AppColors.surfaceSubtle,
                            child: EmptyState(
                              onOfflineRetry: () => _repo.fetchJournalEntries(),
                              title: 'A private space for your thoughts',
                              primaryCtaLabel: 'Write your first entry',
                              onPrimaryCta: () => _openEditor(type: 'free'),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }
              final ownerMatches =
                  _openEntryOwner == LocalDbService().activeUserId &&
                  _openEntryGeneration == TokenStorage.generation;
              final openEntry = ownerMatches
                  ? allEntries
                        .where((entry) => entry.id == _openEntryId)
                        .firstOrNull
                  : null;
              final grid = _isGridTablet(context);
              Widget entryDetail() => SecurityGate(
                journal: true,
                child: JournalEntryDetailScreen(
                  key: ValueKey(openEntry!.id),
                  entry: openEntry,
                  onBack: _closeEntry,
                  onEntryAction: (action) =>
                      _applyEntryAction(openEntry, action),
                ),
              );
              final list = RefreshIndicator.adaptive(
                onRefresh: () async => _repo.fetchJournalEntries(),
                child: ListView(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    12,
                    20,
                    wellnessFloatingClearance(context),
                  ),
                  children: [
                    if (_activeTags.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        children: _activeTags
                            .map(
                              (tag) => Chip(
                                label: Text('#$tag'),
                                onDeleted: () =>
                                    setState(() => _activeTags.remove(tag)),
                              ),
                            )
                            .toList(),
                      ),
                    ],
                    ScreenGuide(
                      id: 'journal',
                      title: 'Start an entry here',
                      message:
                          'Write or record what is on your mind. Only you can see it.',
                      onShow: _showEntryTypePicker,
                      child: AppButton(
                        text: '+ New entry',
                        onPressed: _showEntryTypePicker,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        for (final type in ['All', 'Free', 'Guided', 'Voice'])
                          ChoiceChip(
                            label: Text(type),
                            selected: _filter == type,
                            showCheckmark: false,
                            backgroundColor: theme.colorScheme.surface,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                context.cozyColors.wellness.chipRadius,
                              ),
                            ),
                            labelStyle: theme.textTheme.labelMedium?.copyWith(
                              fontSize: context.cozyColors.wellness.label,
                              fontWeight: FontWeight.w600,
                              color: _filter == type
                                  ? wellnessAccentInk(context)
                                  : theme.colorScheme.onSurface,
                            ),
                            selectedColor: context.cozyColors.wellness
                                .accentPanel(theme.colorScheme),
                            side: BorderSide(
                              color: _filter == type
                                  ? wellnessAccentInk(context)
                                  : theme.colorScheme.outlineVariant,
                            ),
                            onSelected: (_) => setState(() => _filter = type),
                          ),
                        IconButton.outlined(
                          tooltip: 'Tags and date range',
                          onPressed: _showFilterSheet,
                          icon: const Icon(Icons.tune, size: 20),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    if (entries.isEmpty)
                      _NoMatches(filter: _filter)
                    else ...[
                      if (thisWeek.isNotEmpty) ...[
                        _EntrySection(
                          title: 'This week',
                          entries: thisWeek,
                          controller: _entranceController,
                          start: 0,
                          onTap: _selectEntry,
                          selectedId: openEntry?.id,
                          grid: grid,
                          onMore: _showEntryMenu,
                          onDelete: _deleteEntry,
                        ),
                        const SizedBox(height: 16),
                      ],
                      if (earlier.isNotEmpty)
                        _EntrySection(
                          title: 'Earlier',
                          entries: earlier,
                          controller: _entranceController,
                          start: thisWeek.length,
                          onTap: _selectEntry,
                          selectedId: openEntry?.id,
                          grid: grid,
                          onMore: _showEntryMenu,
                          onDelete: _deleteEntry,
                        ),
                    ],
                  ],
                ),
              );
              if (grid) {
                return PopScope(
                  canPop: openEntry == null,
                  onPopInvokedWithResult: (didPop, _) {
                    if (!didPop && openEntry != null) _closeEntry();
                  },
                  child: openEntry == null
                      ? list
                      : Center(
                          child: SizedBox(width: 600, child: entryDetail()),
                        ),
                );
              }
              return LayoutBuilder(
                builder: (context, box) {
                  final split =
                      CozyDuoLayout.panes(context, box.biggest, top: top) !=
                      null;
                  return PopScope(
                    canPop: split || openEntry == null,
                    onPopInvokedWithResult: (didPop, _) {
                      if (!didPop && openEntry != null) _closeEntry();
                    },
                    child: CozyDuoListDetail(
                      top: top,
                      listFraction: .38,
                      showDetail: openEntry != null,
                      list: list,
                      detail: openEntry == null
                          ? const Center(child: Text('Choose a journal entry'))
                          : SecurityGate(
                              journal: true,
                              child: JournalEntryDetailScreen(
                                key: ValueKey(openEntry.id),
                                entry: openEntry,
                                onBack: _closeEntry,
                                onEntryAction: (action) =>
                                    _applyEntryAction(openEntry, action),
                              ),
                            ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }

  List<JournalEntry> _filteredEntries(List<JournalEntry> allEntries) {
    return allEntries.where((entry) {
      final typeMatches =
          _filter == 'All' ||
          (_filter == 'Free' && entry.type == 'free') ||
          (_filter == 'Guided' && entry.type == 'guided') ||
          (_filter == 'Voice' && entry.type == 'voice');
      final tagMatches =
          _activeTags.isEmpty || (entry.tags ?? []).any(_activeTags.contains);
      final dateMatches = switch (_dateRange) {
        'Last 7 days' => entry.createdAt.isAfter(
          DateTime.now().subtract(const Duration(days: 7)),
        ),
        'Last 30 days' => entry.createdAt.isAfter(
          DateTime.now().subtract(const Duration(days: 30)),
        ),
        _ => true,
      };
      return typeMatches && tagMatches && dateMatches;
    }).toList();
  }

  /// Set when a save succeeded and the saved page should follow the editor.
  JournalEntry? _justSaved;

  Future<bool> _saveEntry(JournalEntry entry, {bool isNew = false}) async {
    if (!await ensurePlanAccess(
      context,
      entry.type == 'voice' ? 'voice' : 'written_journal',
    )) {
      return false;
    }
    final signal = _crisisDetector.analyze(entry.body);
    final shouldShowCrisisSupport = _crisisDetector.canTrigger(
      'journal',
      signal,
    );
    // Save a detector match even while the support prompt is on cooldown.
    // Existing flags are retained; historical entries are not reclassified.
    final entryToSave = signal != CrisisSignal.none
        ? JournalEntry(
            id: entry.id,
            type: entry.type,
            title: entry.title,
            body: entry.body,
            voiceUrl: entry.voiceUrl,
            localVoicePath: entry.localVoicePath,
            voiceDuration: entry.voiceDuration,
            transcription: entry.transcription,
            promptId: entry.promptId,
            promptText: entry.promptText,
            tags: entry.tags,
            linkedMoodEntryId: entry.linkedMoodEntryId,
            wordCount: entry.wordCount,
            createdAt: entry.createdAt,
            updatedAt: entry.updatedAt,
            isDraft: entry.isDraft,
            isCrisisFlagged: true,
          )
        : entry;

    try {
      await _repo.save(entryToSave);
    } catch (_) {
      if (mounted) {
        AppSnackbar.show(
          context,
          AppSnackbar.error(
            "We couldn't save your entry. Your words are still here.",
          ),
        );
      }
      return false;
    }

    if (!mounted) return true;
    if (shouldShowCrisisSupport) {
      _crisisDetector.markTriggered('journal');
      await showCrisisSupportOverlay(context, signal: signal);
      return true;
    }

    if (isNew) {
      _justSaved = entry;
      return true;
    }
    AppSnackbar.show(
      context,
      AppSnackbar.saved(type: 'journal_entry', id: entry.id),
    );
    return true;
  }

  Future<void> _openEditor({
    required String type,
    JournalPrompt? prompt,
    JournalEntry? existing,
  }) async {
    if (!await ensurePlanAccess(
          context,
          type == 'voice' ? 'voice' : 'written_journal',
        ) ||
        !mounted) {
      return;
    }
    final entry = await Navigator.of(context).push<JournalEntry>(
      MaterialPageRoute(
        builder: (_) => SecurityGate(
          journal: true,
          child: JournalEditorScreen(
            onSave: (entry) => _saveEntry(entry, isNew: existing == null),
            type: type,
            prompt: prompt,
            existing: existing,
          ),
        ),
      ),
    );
    if (entry != null) await _saveEntry(entry);
    await _showSaved(type: type);
  }

  Future<void> _showSaved({required String type}) async {
    final saved = _justSaved;
    _justSaved = null;
    if (saved == null || !mounted) return;
    final next = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => SecurityGate(
          journal: true,
          child: JournalSavedScreen(entry: saved),
        ),
      ),
    );
    if (!mounted) return;
    if (next == 'read') await _openEntryDetail(saved);
    if (next == 'another') {
      type == 'voice'
          ? await _openVoiceRecording()
          : await _openEditor(type: type);
    }
  }

  Future<void> _openPromptLibrary() async {
    final prompt = await Navigator.of(context).push<JournalPrompt>(
      MaterialPageRoute(
        builder: (_) =>
            const SecurityGate(journal: true, child: GuidedPromptsScreen()),
      ),
    );
    if (prompt != null) {
      await _openEditor(type: 'guided', prompt: prompt);
    }
  }

  Future<void> _openVoiceRecording() async {
    final id = const Uuid().v4();
    final owner = LocalDbService().activeUserId;
    await showVoiceRecorder(
      context,
      journal: true,
      onConfirm: (audio) async {
        if (owner != LocalDbService().activeUserId) {
          throw StateError('Account changed');
        }
        final path = await VoiceAudio.save(audio, id);
        final now = DateTime.now();
        final saved = await _saveEntry(
          JournalEntry(
            id: id,
            type: 'voice',
            title: 'Voice note',
            body: '',
            voiceUrl: path,
            localVoicePath: path,
            voiceDuration: audio.duration,
            tags: [],
            wordCount: 0,
            createdAt: now,
            updatedAt: now,
          ),
          isNew: true,
        );
        if (!saved) throw StateError('Could not save journal');
      },
    );
    await _showSaved(type: 'voice');
  }

  Future<void> _openSearch(List<JournalEntry> allEntries) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => SecurityGate(
          journal: true,
          child: JournalSearchScreen(
            entries: allEntries,
            onOpen: _openEntryDetail,
          ),
        ),
      ),
    );
  }

  Future<void> _openEntryDetail(JournalEntry entry) async {
    final result = await Navigator.of(context).push<_EntryAction>(
      MaterialPageRoute(
        builder: (_) => SecurityGate(
          journal: true,
          child: JournalEntryDetailScreen(entry: entry),
        ),
      ),
    );

    if (result != null && mounted) {
      await _applyEntryAction(entry, result.action);
    }
  }

  Future<void> _applyEntryAction(JournalEntry entry, String action) async {
    if (action == 'edit') {
      await _openEditor(type: entry.type, existing: entry);
    }
    if (action == 'tag') _showAddTagSheet(entry);
    if (action == 'delete') _deleteEntry(entry);
  }

  void _showEntryTypePicker() {
    showWellnessSheet<void>(
      context: context,
      builder: (context) => _EntryTypePicker(
        onFree: () {
          Navigator.pop(context);
          _openEditor(type: 'free');
        },
        onGuided: () {
          Navigator.pop(context);
          _openPromptLibrary();
        },
        onVoice: () {
          Navigator.pop(context);
          _openVoiceRecording();
        },
      ),
    );
  }

  void _showEntryMenu(JournalEntry entry) {
    showWellnessSheet<void>(
      context: context,
      builder: (context) => _EntryMoreSheet(
        onEdit: () {
          Navigator.pop(context);
          _openEditor(type: entry.type, existing: entry);
        },
        onShare: () {
          Navigator.pop(context);
          showJournalShareFlow(this.context, entry);
        },
        onAddTag: () {
          Navigator.pop(context);
          _showAddTagSheet(entry);
        },
        onDelete: () {
          Navigator.pop(context);
          _confirmDelete(entry);
        },
      ),
    );
  }

  void _showFilterSheet() {
    showWellnessSheet<void>(
      context: context,
      builder: (context) => _FilterSheet(
        selectedTags: _activeTags,
        dateRange: _dateRange,
        onApply: (tags, dateRange) {
          setState(() {
            _activeTags
              ..clear()
              ..addAll(tags);
            _dateRange = dateRange;
          });
          Navigator.pop(context);
        },
        onClear: () {
          setState(() {
            _activeTags.clear();
            _dateRange = 'All time';
          });
          Navigator.pop(context);
        },
      ),
    );
  }

  void _showAddTagSheet(JournalEntry entry) {
    final owner = LocalDbService.instance.activeUserId;
    final generation = TokenStorage.generation;
    showWellnessDialog<void>(
      context: context,
      builder: (context) => _AddTagSheet(
        onAdd: (tag) async {
          if (!mounted ||
              owner != LocalDbService.instance.activeUserId ||
              generation != TokenStorage.generation) {
            throw StateError('Journal session changed');
          }

          final updatedEntry = JournalEntry(
            id: entry.id,
            type: entry.type,
            title: entry.title,
            body: entry.body,
            voiceUrl: entry.voiceUrl,
            localVoicePath: entry.localVoicePath,
            voiceDuration: entry.voiceDuration,
            transcription: entry.transcription,
            promptId: entry.promptId,
            promptText: entry.promptText,
            tags: [...?(entry.tags), tag],
            linkedMoodEntryId: entry.linkedMoodEntryId,
            wordCount: entry.wordCount,
            createdAt: entry.createdAt,
            updatedAt: DateTime.now(),
            isDraft: entry.isDraft,
            isCrisisFlagged: entry.isCrisisFlagged,
          );

          await _repo.save(updatedEntry);
          AppHaptics.selection();
        },
      ),
    );
  }

  void _confirmDelete(JournalEntry entry) {
    showDialog<void>(
      context: context,
      builder: (context) => _DeleteConfirmation(
        onDelete: () {
          Navigator.pop(context);
          _deleteEntry(entry);
        },
      ),
    );
  }

  Future<void> _deleteEntry(JournalEntry entry) async {
    try {
      await _repo.deleteJournalEntry(entry.id);
    } catch (e) {
      debugPrint('Journal entry deletion failed: details withheld.');
      if (!mounted) return;
      AppSnackbar.show(
        context,
        AppSnackbar.fromLegacy(
          content: Text('Unable to delete entry. Try again.'),
        ),
      );
      return;
    }
    if (!mounted) return;
    AppSnackbar.show(
      context,
      SnackBar(
        content: const Text('Entry deleted.'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () async {
            try {
              await _repo.saveJournalEntry(entry);
            } catch (_) {
              if (mounted) {
                AppSnackbar.show(
                  context,
                  AppSnackbar.error('Unable to restore entry. Try again.'),
                );
              }
            }
          },
        ),
      ),
    );
  }
}

class JournalEditorScreen extends StatefulWidget {
  const JournalEditorScreen({
    super.key,
    required this.type,
    this.prompt,
    this.existing,
    this.onSave,
  });

  final String type;
  final JournalPrompt? prompt;
  final JournalEntry? existing;
  final Future<bool> Function(JournalEntry)? onSave;

  @override
  State<JournalEditorScreen> createState() => _JournalEditorScreenState();
}

class _JournalEditorScreenState extends State<JournalEditorScreen>
    with WidgetsBindingObserver {
  final _openedAt = DateTime.now();
  late final TextEditingController _controller;
  late final List<String> _tags;
  late final String _draftId;
  JournalEntry? _availableDraft;
  bool _showDraftPrompt = false;
  Timer? _autoSaveTimer;
  String _saveStatus = 'No draft yet';
  bool _saving = false;
  final _owner = LocalDbService.instance.activeUserId;
  final _sessionGeneration = TokenStorage.generation;
  StreamSubscription<void>? _sessionClearing, _sessionChanges, _accountChanges;
  bool _sessionEnded = false;
  bool get _active =>
      !_sessionEnded &&
      _owner == LocalDbService.instance.activeUserId &&
      _sessionGeneration == TokenStorage.generation;

  void _endSession() {
    if (!mounted || _sessionEnded) return;
    _autoSaveTimer?.cancel();
    _controller.clear();
    _tags.clear();
    setState(() {
      _sessionEnded = true;
      _availableDraft = null;
    });
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _draftId =
        widget.existing?.id ??
        'journal_draft_${widget.type}_${widget.prompt?.id ?? 'free'}';
    _availableDraft = widget.existing == null
        ? LocalDbService.instance.getJournalDraft(_draftId)
        : null;
    _showDraftPrompt = _availableDraft != null;
    _controller = TextEditingController(text: widget.existing?.body ?? '');
    _tags = [...(widget.existing?.tags ?? const <String>[])];
    if (_availableDraft != null) _saveStatus = 'Draft available';
    _sessionClearing = TokenStorage.sessionClearing.listen(
      (_) => _endSession(),
    );
    _sessionChanges = TokenStorage.sessionChanges.listen((_) => _endSession());
    _accountChanges = LocalDbService.instance.accountChanges.listen((_) {
      if (_owner != LocalDbService.instance.activeUserId) _endSession();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _autoSaveTimer?.cancel();
    unawaited(_sessionClearing?.cancel());
    unawaited(_sessionChanges?.cancel());
    unawaited(_accountChanges?.cancel());
    _controller.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      _saveDraftNow();
    }
  }

  @override
  Widget build(BuildContext context) => _active
      ? _buildProtected(context)
      : const Scaffold(
          body: Center(
            child: Text(
              'Your session changed. Reopen the journal to continue.',
            ),
          ),
        );

  Widget _buildProtected(BuildContext context) {
    final prompt =
        widget.prompt ??
        (widget.existing?.promptText == null
            ? null
            : JournalPrompt(
                id: widget.existing!.promptId ?? 'existing',
                category: widget.existing!.title ?? 'Journal entry',
                text: widget.existing!.promptText!,
              ));

    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final compactFooter =
        keyboardOpen && MediaQuery.textScalerOf(context).scale(14) > 21;
    final footer = _EditorFooter(
      keyboardOpen: keyboardOpen,
      tags: _tags,
      wordCount: _wordCount,
      status: _saveStatus,
      onAddTag: _addTag,
    );
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 24, 0),
              child: Row(
                children: [
                  IconButton.outlined(
                    tooltip: 'Back',
                    onPressed: _saving ? null : _finish,
                    icon: Icon(
                      Icons.arrow_back,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Your journal',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  const SafetyHelpAction(),
                  TextButton(
                    onPressed: _saving ? null : _finish,
                    child: _saving
                        ? const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                              SizedBox(width: 8),
                              Text('Saving…'),
                            ],
                          )
                        : const Text('Done'),
                  ),
                ],
              ),
            ),
            Expanded(
              flex: compactFooter ? 3 : 1,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  pageGutter,
                  12,
                  pageGutter,
                  16,
                ),
                children: [
                  Text(
                    _detailDate(widget.existing?.createdAt ?? _openedAt),
                    style: _captionStyle(context),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Your reflection',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (prompt != null) ...[
                    SizedBox(height: 16),
                    _PromptPinnedCard(prompt: prompt),
                  ],
                  if (_showDraftPrompt && _availableDraft != null) ...[
                    SizedBox(height: 16),
                    _DraftRestoreCard(
                      draft: _availableDraft!,
                      onResume: _resumeDraft,
                      onDiscard: () => _discardDraft(),
                    ),
                  ],
                  SizedBox(height: 16),
                  TextField(
                    key: const ValueKey('journal-editor-body'),
                    controller: _controller,
                    autofocus: true,
                    minLines: 10,
                    maxLines: null,
                    keyboardType: TextInputType.multiline,
                    style: Theme.of(context).textTheme.bodyLarge!.copyWith(
                      fontSize: 18,
                      height: 1.6,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Start writing...',
                      filled: false,
                      contentPadding: EdgeInsets.zero,
                      hintStyle: Theme.of(context).textTheme.bodyLarge!
                          .copyWith(
                            color:
                                Theme.of(context).brightness == Brightness.dark
                                ? AppColors.textSubtleDark
                                : AppColors.textSubtleLight,
                          ),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      disabledBorder: InputBorder.none,
                      errorBorder: InputBorder.none,
                      focusedErrorBorder: InputBorder.none,
                    ),
                    onChanged: (_) => _scheduleAutoSave(),
                  ),
                ],
              ),
            ),
            if (compactFooter)
              Flexible(child: SingleChildScrollView(child: footer))
            else
              footer,
          ],
        ),
      ),
    );
  }

  int get _wordCount {
    final text = _controller.text.trim();
    if (text.isEmpty) return 0;
    return text.split(RegExp(r'\s+')).length;
  }

  void _resumeDraft() {
    final draft = _availableDraft;
    if (draft == null) return;
    setState(() {
      _controller.text = draft.body;
      _tags
        ..clear()
        ..addAll(draft.tags ?? <String>[]);
      _showDraftPrompt = false;
      _saveStatus = 'Draft restored';
    });
  }

  Future<void> _discardDraft() async {
    if (!_active) return;
    await LocalDbService.instance.deleteJournalDraft(_draftId);
    if (!mounted) return;
    setState(() {
      _availableDraft = null;
      _showDraftPrompt = false;
      _saveStatus = 'No draft yet';
    });
  }

  void _addTag() {
    if (!_active) return;
    showWellnessDialog<void>(
      context: context,
      builder: (context) => _AddTagSheet(
        onAdd: (tag) async {
          if (!mounted || !_active) {
            throw StateError('Journal session changed');
          }
          setState(() => _tags.add(tag));
          AppHaptics.selection();
        },
      ),
    );
  }

  void _scheduleAutoSave() {
    if (!_active) return;
    setState(() => _saveStatus = 'Saving draft...');
    _autoSaveTimer?.cancel();
    _autoSaveTimer = Timer(
      const Duration(milliseconds: 500),
      () => _saveDraftNow(),
    );
  }

  Future<void> _saveDraftNow() async {
    if (!_active) return;
    _autoSaveTimer?.cancel();
    final body = _controller.text.trim();
    if (body.isEmpty && _tags.isEmpty) {
      await LocalDbService.instance.deleteJournalDraft(_draftId);
      if (mounted) setState(() => _saveStatus = 'No draft yet');
      return;
    }

    try {
      await LocalDbService.instance.saveJournalDraft(
        JournalEntry(
          id: _draftId,
          type: widget.type,
          title:
              widget.prompt?.category ??
              widget.existing?.title ??
              'Journal entry',
          body: body,
          voiceUrl: widget.existing?.voiceUrl,
          localVoicePath: widget.existing?.localVoicePath,
          voiceDuration: widget.existing?.voiceDuration,
          transcription: widget.existing?.transcription,
          tags: _tags,
          promptId: widget.prompt?.id ?? widget.existing?.promptId,
          promptText: widget.prompt?.text ?? widget.existing?.promptText,
          createdAt: widget.existing?.createdAt ?? DateTime.now(),
          updatedAt: DateTime.now(),
          isDraft: true,
          wordCount: _wordCount,
        ),
      );

      if (mounted && _active) {
        setState(() => _saveStatus = 'Draft saved ${_timeNow()}');
      }
    } catch (_) {
      if (mounted && _active) {
        setState(
          () => _saveStatus =
              'Draft could not save. Keep this page open and retry.',
        );
      }
    }
  }

  Future<void> _finish() async {
    if (_saving || !_active) return;
    setState(() => _saving = true);
    _autoSaveTimer?.cancel();
    try {
      await _finishEntry();
    } catch (_) {
      if (mounted) {
        AppSnackbar.show(
          context,
          AppSnackbar.error(
            "We couldn't save your entry. Please try again.",
            onRetry: _finish,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _finishEntry() async {
    if (!_active) return;
    final body = _controller.text.trim();
    if (body.isEmpty && widget.existing == null) {
      await LocalDbService.instance.deleteJournalDraft(_draftId);
      if (!mounted) return;
      Navigator.pop(context);
      return;
    }

    final entry = JournalEntry(
      id:
          widget.existing?.id ??
          DateTime.now().microsecondsSinceEpoch.toString(),
      type: widget.type,
      title:
          widget.prompt?.category ?? widget.existing?.title ?? 'Journal entry',
      body: body,
      voiceUrl: widget.existing?.voiceUrl,
      localVoicePath: widget.existing?.localVoicePath,
      voiceDuration: widget.existing?.voiceDuration,
      transcription: widget.existing?.transcription,
      tags: _tags,
      promptId: widget.prompt?.id ?? widget.existing?.promptId,
      promptText: widget.prompt?.text ?? widget.existing?.promptText,
      createdAt: widget.existing?.createdAt ?? DateTime.now(),
      updatedAt: DateTime.now(),
      isDraft: false,
      wordCount: _wordCount,
    );
    if (widget.onSave != null && !await widget.onSave!(entry)) return;
    if (!_active) return;
    await LocalDbService.instance.deleteJournalDraft(_draftId);
    if (mounted && _active) {
      Navigator.pop(context, widget.onSave == null ? entry : null);
    }
  }
}

class GuidedPromptsScreen extends StatefulWidget {
  const GuidedPromptsScreen({super.key});

  @override
  State<GuidedPromptsScreen> createState() => _GuidedPromptsScreenState();
}

class _GuidedPromptsScreenState extends State<GuidedPromptsScreen> {
  String _category = 'All';

  final List<JournalPrompt> _prompts = const [
    JournalPrompt(
      id: 'gratitude-1',
      category: 'Gratitude',
      text: "What are three things you're grateful for today?",
    ),
    JournalPrompt(
      id: 'letgo-1',
      category: 'Letting go',
      text: "What's one thing you can let go of today?",
    ),
    JournalPrompt(
      id: 'reflection-1',
      category: 'Reflection',
      text: 'Describe a moment this week that felt peaceful.',
    ),
    JournalPrompt(
      id: 'anxiety-1',
      category: 'Anxiety',
      text: "What's been weighing on your mind?",
    ),
    JournalPrompt(
      id: 'growth-1',
      category: 'Growth',
      text: 'What did you learn about yourself recently?',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final prompts = _category == 'All'
        ? _prompts
        : _prompts.where((prompt) => prompt.category == _category).toList();

    return _JournalSubScaffold(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(pageGutter, 20, pageGutter, 24),
        children: [
          Text(
            'Need inspiration?',
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontSize: 24),
          ),
          const SizedBox(height: 8),
          Text(
            'Pick a prompt. Or write your own.',
            style: _captionStyle(context),
          ),
          SizedBox(height: 24),
          _PromptCategories(
            selected: _category,
            onChanged: (value) => setState(() => _category = value),
          ),
          SizedBox(height: 24),
          for (final prompt in prompts) ...[
            _PromptCard(
              prompt: prompt,
              onUse: () => Navigator.pop(context, prompt),
            ),
            SizedBox(height: 12),
          ],
          TextButton(
            onPressed: () => Navigator.pop(
              context,
              const JournalPrompt(
                id: 'custom',
                category: 'Custom',
                text: 'Your own prompt',
              ),
            ),
            child: const Text('Write your own prompt'),
          ),
        ],
      ),
    );
  }
}

// Compatibility entry point for existing routes; the recorder itself stays compact.
class JournalVoiceRecordingScreen extends StatelessWidget {
  const JournalVoiceRecordingScreen({super.key});
  @override
  Widget build(BuildContext context) =>
      const JournalScreen(recordVoiceOnOpen: true);
}

class JournalSearchScreen extends StatefulWidget {
  const JournalSearchScreen({
    super.key,
    required this.entries,
    required this.onOpen,
  });

  final List<JournalEntry> entries;
  final ValueChanged<JournalEntry> onOpen;

  @override
  State<JournalSearchScreen> createState() => _JournalSearchScreenState();
}

class _JournalSearchScreenState extends State<JournalSearchScreen> {
  final TextEditingController _controller = TextEditingController();
  String _query = '';
  final Set<String> _tags = {};
  String _dateRange = 'All time';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool get _filtered => _tags.isNotEmpty || _dateRange != 'All time';

  bool _matches(JournalEntry entry) {
    final haystack =
        '${entry.body} ${entry.title} ${(entry.tags ?? []).join(' ')}'
            .toLowerCase();
    final days = switch (_dateRange) {
      'Last 7 days' => 7,
      'Last 30 days' => 30,
      _ => null,
    };
    return haystack.contains(_query.toLowerCase()) &&
        (_tags.isEmpty || (entry.tags ?? []).any(_tags.contains)) &&
        (days == null ||
            entry.createdAt.isAfter(
              DateTime.now().subtract(Duration(days: days)),
            ));
  }

  void _applyFilter(Set<String> tags, String dateRange) {
    setState(() {
      _tags
        ..clear()
        ..addAll(tags);
      _dateRange = dateRange;
    });
    Navigator.pop(context);
  }

  void _showFilter() {
    showWellnessSheet<void>(
      context: context,
      builder: (context) => _FilterSheet(
        selectedTags: _tags,
        dateRange: _dateRange,
        onApply: _applyFilter,
        onClear: () => _applyFilter({}, 'All time'),
      ),
    );
  }

  void _clear() {
    _setQuery('');
    setState(() {
      _tags.clear();
      _dateRange = 'All time';
    });
  }

  @override
  Widget build(BuildContext context) {
    final browsing = _query.isEmpty && !_filtered;
    final matches = widget.entries.where(_matches).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final results = browsing ? matches.take(3).toList() : matches;

    return _JournalSubScaffold(
      child: ListView(
        padding: EdgeInsets.fromLTRB(pageGutter, 20, pageGutter, 24),
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  autofocus: true,
                  decoration: _inputDecoration(
                    context,
                    'Search journal...',
                  ).copyWith(prefixIcon: const Icon(Icons.search_rounded)),
                  onChanged: (value) => setState(() => _query = value),
                ),
              ),
              const SizedBox(width: 10),
              IconButton.outlined(
                tooltip: 'Filter',
                isSelected: _filtered,
                constraints: const BoxConstraints.tightFor(
                  width: 56,
                  height: 56,
                ),
                onPressed: _showFilter,
                icon: const Icon(Icons.tune_rounded),
              ),
            ],
          ),
          const SizedBox(height: 24),
          if (!browsing && results.isEmpty)
            EmptyState(
              title: _query.isEmpty
                  ? 'No entries match these filters.'
                  : "No entries match '$_query'.",
              primaryCtaLabel: 'Clear search',
              onPrimaryCta: _clear,
            )
          else ...[
            if (browsing && results.isNotEmpty) ...[
              Text(
                'Recent entries',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
            ],
            for (final entry in results) ...[
              _JournalEntryCard(
                entry: entry,
                onTap: () => widget.onOpen(entry),
                onMore: () {},
              ),
              const SizedBox(height: 12),
            ],
          ],
        ],
      ),
    );
  }

  void _setQuery(String value) {
    final clean = value.replaceAll('#', '');
    _controller.text = clean;
    setState(() => _query = clean);
  }
}

class JournalEntryDetailScreen extends StatelessWidget {
  const JournalEntryDetailScreen({
    super.key,
    required this.entry,
    this.onBack,
    this.onEntryAction,
  });

  final JournalEntry entry;
  final VoidCallback? onBack;
  final ValueChanged<String>? onEntryAction;

  void _action(BuildContext context, String action) {
    if (onEntryAction != null) {
      onEntryAction!(action);
    } else {
      Navigator.pop(context, _EntryAction(action));
    }
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<JournalEntry?>(
    stream: JournalRepository().watchEntryById(entry.id),
    initialData: entry,
    builder: (context, snapshot) =>
        _buildProtected(context, snapshot.data ?? entry),
  );

  Widget _buildProtected(BuildContext context, JournalEntry entry) {
    final linked = MoodRepository().currentEntries().where(
      (mood) => mood.id == entry.linkedMoodEntryId,
    );
    final mood = linked.isEmpty ? null : linked.first;
    return _JournalSubScaffold(
      onBack: onBack,
      action: IconButton(
        tooltip: 'More',
        onPressed: () => _showMenu(context),
        icon: const Icon(Icons.more_horiz),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                pageGutter,
                24,
                pageGutter,
                24,
              ),
              children: [
                Text(
                  _detailDate(entry.createdAt),
                  style: _captionStyle(context),
                ),
                if (mood != null) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      if (MoodArtwork.assetFor(mood.mood) != null) ...[
                        MoodArtwork(mood: mood.mood, size: 24),
                        const SizedBox(width: 8),
                      ],
                      Expanded(
                        child: Text(
                          '${mood.displayFeeling} | Intensity ${moodIntensityToDisplay(mood.intensity)} out of 5',
                          style: _captionStyle(context),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 12),
                if ((entry.title ?? '').trim().isNotEmpty &&
                    entry.title != 'Journal entry')
                  Text(
                    entry.title ?? '',
                    style: Theme.of(
                      context,
                    ).textTheme.headlineSmall?.copyWith(fontSize: 24),
                  ),
                const SizedBox(height: 12),
                if (entry.body.isNotEmpty)
                  Text(
                    entry.body,
                    style: Theme.of(context).textTheme.bodyLarge!.copyWith(
                      fontSize: 18,
                      height: 1.6,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  )
                else
                  Text(
                    '🎤 Voice note · ${_formatDuration(entry.voiceDuration ?? 0)}',
                    style: AppTextStyles.heading2.copyWith(
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                SizedBox(height: 24),
                _TagRow(tags: entry.tags ?? [], onAddTag: () {}, compact: true),
                if (entry.type == 'voice') ...[
                  SizedBox(height: 16),
                  if (entry.voiceUrl?.isNotEmpty == true ||
                      entry.localVoicePath?.isNotEmpty == true)
                    VoicePlayer(
                      journal: true,
                      source: entry.voiceUrl ?? '',
                      localPath: entry.localVoicePath,
                      duration: entry.voiceDuration ?? 0,
                    )
                  else
                    const Text('Audio is unavailable for this older entry.'),
                  if (entry.voiceUrl?.isNotEmpty == true ||
                      entry.localVoicePath?.isNotEmpty == true)
                    StreamBuilder<List<SyncItem>>(
                      stream: LocalDbService().watchPendingItems(),
                      initialData: LocalDbService().pendingItems,
                      builder: (context, snapshot) {
                        final pending =
                            snapshot.data?.any(
                              (item) =>
                                  item.type == 'journal_entry' &&
                                  item.recordId == entry.id,
                            ) ??
                            false;
                        final uploaded =
                            entry.voiceUrl?.startsWith('/audio-attachments/') ==
                            true;
                        return Text(
                          uploaded && !pending
                              ? 'Synced privately to your account'
                              : 'Saved on device - Waiting to sync',
                          style: _captionStyle(context),
                        );
                      },
                    ),
                  if (entry.transcription?.isNotEmpty == true)
                    Text(entry.transcription!),
                ],
                SizedBox(height: 32),
                Text(
                  'Last edited ${_detailDate(entry.updatedAt)}',
                  style: _captionStyle(context),
                ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              8,
              onBack == null
                  ? 20
                  : context.cozyColors.wellness.floatingSize +
                        2 * context.cozyColors.wellness.floatingInset,
              12,
            ),
            child: AppButton(
              text: 'Edit',
              onPressed: () => _action(context, 'edit'),
            ),
          ),
        ],
      ),
    );
  }

  void _showMenu(BuildContext context) {
    showWellnessSheet<void>(
      context: context,
      builder: (sheetContext) => _EntryMoreSheet(
        onEdit: () {
          Navigator.pop(sheetContext);
          _action(context, 'edit');
        },
        onShare: () {
          Navigator.pop(sheetContext);
          showJournalShareFlow(context, entry);
        },
        onAddTag: () {
          Navigator.pop(sheetContext);
          _action(context, 'tag');
        },
        onDelete: () {
          Navigator.pop(sheetContext);
          _action(context, 'delete');
        },
      ),
    );
  }
}

class _EntrySection extends StatelessWidget {
  const _EntrySection({
    required this.title,
    required this.entries,
    required this.controller,
    required this.start,
    required this.onTap,
    required this.onMore,
    required this.onDelete,
    this.selectedId,
    this.grid = false,
  });
  final bool grid;
  final String title;
  final String? selectedId;
  final List<JournalEntry> entries;
  final AnimationController controller;
  final int start;
  final ValueChanged<JournalEntry> onTap;
  final ValueChanged<JournalEntry> onMore;
  final ValueChanged<JournalEntry> onDelete;
  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: context.cozyColors.wellness.sectionStyle(context)),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, box) {
            final columns = !grid ? 1 : (box.maxWidth >= 900 ? 3 : 2);
            return Wrap(
              spacing: 12,
              children: [
                for (var i = 0; i < entries.length; i++)
                  SizedBox(
                    width: (box.maxWidth - 12 * (columns - 1)) / columns,
                    child: _AnimatedIn(
                      controller: controller,
                      index: start + i,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Dismissible(
                          key: ValueKey(entries[i].id),
                          direction: DismissDirection.endToStart,
                          onDismissed: (_) => onDelete(entries[i]),
                          background: Container(
                            color: Theme.of(context).colorScheme.errorContainer,
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.all(16),
                            child: Icon(
                              Icons.delete_outline,
                              color: Theme.of(
                                context,
                              ).colorScheme.onErrorContainer,
                            ),
                          ),
                          child: _JournalEntryCard(
                            entry: entries[i],
                            selected: entries[i].id == selectedId,
                            onTap: () => onTap(entries[i]),
                            onMore: () => onMore(entries[i]),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _JournalEntryCard extends StatelessWidget {
  const _JournalEntryCard({
    required this.entry,
    required this.onTap,
    required this.onMore,
    this.selected = false,
  });
  final JournalEntry entry;
  final VoidCallback onTap;
  final VoidCallback onMore;
  final bool selected;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: '${_shortDate(entry.createdAt)}. ${entry.cardTitle}.',
    child: Material(
      color: selected
          ? Color.alphaBlend(
              Theme.of(context).colorScheme.primary.withValues(alpha: 0.12),
              Theme.of(context).colorScheme.surface,
            )
          : Theme.of(context).colorScheme.surface,
      shape: AppSurface.shape(context, BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        onLongPress: onMore,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          constraints: BoxConstraints(
            minHeight: context.cozyColors.wellness.tileHeight,
          ),
          padding: EdgeInsets.only(
            left: context.cozyColors.wellness.gap,
            bottom: context.cozyColors.wellness.gap,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _shortDate(entry.createdAt),
                      style: TextStyle(
                        fontSize: context.cozyColors.wellness.tabCaption,
                        fontWeight: FontWeight.w600,
                        color: wellnessAccentInk(context),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'More options',
                    onPressed: onMore,
                    icon: const Icon(Icons.more_horiz),
                  ),
                ],
              ),
              Padding(
                padding: EdgeInsets.only(
                  right: context.cozyColors.wellness.gap,
                ),
                child: DefaultTextStyle(
                  style: Theme.of(context).textTheme.bodyMedium!
                      .merge(context.cozyColors.wellness.bodyStyle)
                      .copyWith(
                        color: context.cozyColors.wellness.primaryText(context),
                      ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.cardTitle,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if ((entry.title?.isNotEmpty ?? false) &&
                          entry.body != entry.cardTitle) ...[
                        const SizedBox(height: 8),
                        Text(
                          entry.body,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _DraftRestoreCard extends StatelessWidget {
  const _DraftRestoreCard({
    required this.draft,
    required this.onResume,
    required this.onDiscard,
  });

  final JournalEntry draft;
  final VoidCallback onResume;
  final VoidCallback onDiscard;

  @override
  Widget build(BuildContext context) {
    final time =
        '${draft.updatedAt.hour.toString().padLeft(2, '0')}:${draft.updatedAt.minute.toString().padLeft(2, '0')}';

    return _WarmPanel(
      color: AppColors.primarySoft,
      borderColor: Theme.of(context).colorScheme.primary.withValues(alpha: .28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'You have a draft from $time.',
            style: AppTextStyles.body1.copyWith(
              color: Theme.of(context).colorScheme.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 8),
          Text(
            draft.body.isEmpty ? 'Tags saved without body text.' : draft.body,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.body2.copyWith(
              color: Theme.of(context).brightness == Brightness.dark
                  ? AppColors.textMutedDark
                  : AppColors.textMutedLight,
            ),
          ),
          SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _PrimaryButton(label: 'Resume', onPressed: onResume),
              ),
              SizedBox(width: 12),
              Expanded(
                child: AppButton(
                  text: 'Discard',
                  role: AppButtonRole.destructive,
                  onPressed: onDiscard,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _JournalLoading extends StatelessWidget {
  const _JournalLoading();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.fromLTRB(pageGutter, pageGutter, pageGutter, 24),
          children: [
            Row(
              children: [
                _SkeletonBox(width: 120, height: 32),
                const Spacer(),
                _SkeletonCircle(size: 24),
              ],
            ),
            SizedBox(height: 24),
            _SkeletonBox(height: 88, radius: 20),
            SizedBox(height: 24),
            Row(
              children: [
                _SkeletonBox(width: 60, height: 36),
                SizedBox(width: 8),
                _SkeletonBox(width: 70, height: 36),
                SizedBox(width: 8),
                _SkeletonBox(width: 84, height: 36),
              ],
            ),
            SizedBox(height: 32),
            _SkeletonBox(width: 80, height: 20),
            SizedBox(height: 12),
            _SkeletonBox(height: 100, radius: 16),
            SizedBox(height: 12),
            _SkeletonBox(height: 100, radius: 16),
            SizedBox(height: 12),
            _SkeletonBox(height: 100, radius: 16),
          ],
        ),
      ),
    );
  }
}

class _EntryTypePicker extends StatelessWidget {
  const _EntryTypePicker({
    required this.onFree,
    required this.onGuided,
    required this.onVoice,
  });
  final VoidCallback onFree, onGuided, onVoice;
  @override
  Widget build(BuildContext context) => WellnessSheet(
    title: 'Start a journal entry',
    children: [
      WellnessSheetOption(
        label: 'Write freely',
        icon: Icons.edit_outlined,
        outlined: false,
        subtitle: 'Start a blank entry and write your thoughts.',
        onPressed: onFree,
      ),
      WellnessSheetOption(
        label: 'Write with a prompt',
        icon: Icons.lightbulb_outline_rounded,
        outlined: false,
        subtitle: 'Choose a question to help you get started.',
        onPressed: onGuided,
      ),
      WellnessSheetOption(
        label: 'Record a voice note',
        icon: Icons.mic_none_rounded,
        outlined: false,
        subtitle: 'Record your thoughts using your microphone.',
        onPressed: onVoice,
      ),
    ],
  );
}

class _PromptCategories extends StatelessWidget {
  const _PromptCategories({required this.selected, required this.onChanged});

  final String selected;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final dividerColor = Theme.of(context).dividerTheme.color;
    const categories = [
      'All',
      'Gratitude',
      'Reflection',
      'Letting go',
      'Growth',
      'Anxiety',
    ];
    return Wrap(
      spacing: 8,
      runSpacing: 10,
      children: categories.map((category) {
        final active = selected == category;
        return ChoiceChip(
          label: Text(category),
          selected: active,
          onSelected: (_) => onChanged(category),
          selectedColor: AppColors.primarySubtle,
          backgroundColor: colorScheme.surface,
          side: BorderSide(
            color: active
                ? Theme.of(context).colorScheme.primary
                : dividerColor ?? Theme.of(context).colorScheme.outlineVariant,
          ),
        );
      }).toList(),
    );
  }
}

class _PromptCard extends StatelessWidget {
  const _PromptCard({required this.prompt, required this.onUse});

  final JournalPrompt prompt;
  final VoidCallback onUse;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onUse,
        borderRadius: BorderRadius.circular(18),
        child: _WarmPanel(
          child: SizedBox(
            width: double.infinity,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  prompt.category,
                  style: AppTextStyles.body2.copyWith(
                    color: wellnessAccentInk(context),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  prompt.text,
                  style: AppTextStyles.body1.copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PromptPinnedCard extends StatelessWidget {
  const _PromptPinnedCard({required this.prompt});

  final JournalPrompt prompt;

  @override
  Widget build(BuildContext context) {
    return _WarmPanel(
      color: AppColors.primarySubtle,
      borderColor: Theme.of(context).colorScheme.primary.withValues(alpha: .15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '💡 ${prompt.category}',
            style: AppTextStyles.body2.copyWith(
              color: wellnessAccentInk(context),
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 12),
          Text(
            '"${prompt.text}"',
            style: AppTextStyles.body1.copyWith(
              color: Theme.of(context).colorScheme.onSurface,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterSheet extends StatefulWidget {
  const _FilterSheet({
    required this.selectedTags,
    required this.dateRange,
    required this.onApply,
    required this.onClear,
  });

  final Set<String> selectedTags;
  final String dateRange;
  final void Function(Set<String>, String) onApply;
  final VoidCallback onClear;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late final Set<String> _tags = {...widget.selectedTags};
  late String _dateRange = widget.dateRange;

  @override
  Widget build(BuildContext context) {
    const tags = ['work', 'family', 'sleep', 'mood', 'health', 'self'];
    const ranges = ['Last 7 days', 'Last 30 days', 'All time'];
    final w = context.cozyColors.wellness;
    final heading = Theme.of(
      context,
    ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600);
    Widget chips(List<Widget> children) => Padding(
      padding: EdgeInsets.only(top: w.small, bottom: w.gap),
      child: Wrap(spacing: w.small, runSpacing: w.small, children: children),
    );
    return WellnessSheet(
      title: 'Filter',
      children: [
        Text('Date range', style: heading),
        chips([
          for (final range in ranges)
            ChoiceChip(
              label: Text(range),
              selected: _dateRange == range,
              showCheckmark: false,
              onSelected: (_) => setState(() => _dateRange = range),
            ),
        ]),
        Text('Tags', style: heading),
        chips([
          for (final tag in tags)
            FilterChip(
              label: Text('#$tag'),
              selected: _tags.contains(tag),
              onSelected: (on) =>
                  setState(() => on ? _tags.add(tag) : _tags.remove(tag)),
            ),
        ]),
        _PrimaryButton(
          label: 'Apply filters',
          onPressed: () => widget.onApply(_tags, _dateRange),
        ),
        SizedBox(height: w.small),
        _SecondaryButton(label: 'Clear all', onPressed: widget.onClear),
      ],
    );
  }
}

class _EntryMoreSheet extends StatelessWidget {
  const _EntryMoreSheet({
    required this.onEdit,
    required this.onShare,
    required this.onAddTag,
    required this.onDelete,
  });
  final VoidCallback onEdit, onShare, onAddTag, onDelete;
  @override
  Widget build(BuildContext context) => WellnessSheet(
    title: 'Entry actions',
    children: [
      WellnessSheetOption(
        label: 'Edit entry',
        icon: Icons.edit_outlined,
        outlined: false,
        subtitle: 'Change this entry.',
        onPressed: onEdit,
      ),
      WellnessSheetOption(
        label: 'Add a tag',
        icon: Icons.sell_outlined,
        outlined: false,
        subtitle: 'Add a label to help find this entry later.',
        onPressed: onAddTag,
      ),
      WellnessSheetOption(
        label: 'Share with provider',
        icon: Icons.ios_share_rounded,
        outlined: false,
        subtitle: 'Send a reviewed copy to a provider you choose.',
        onPressed: onShare,
      ),
      WellnessSheetOption(
        label: 'Delete entry',
        icon: Icons.delete_outline_rounded,
        outlined: false,
        subtitle: 'Remove this entry from your journal.',
        destructive: true,
        onPressed: onDelete,
      ),
    ],
  );
}

class _DeleteConfirmation extends StatelessWidget {
  const _DeleteConfirmation({required this.onDelete});

  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      shape: const RoundedRectangleBorder(),
      child: _WarmPanel(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Delete this entry?',
              style: AppTextStyles.heading2.copyWith(
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            SizedBox(height: 12),
            Text(
              "This can't be undone.",
              style: AppTextStyles.body1.copyWith(
                color: Theme.of(context).brightness == Brightness.dark
                    ? AppColors.textMutedDark
                    : AppColors.textMutedLight,
              ),
            ),
            SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: onDelete,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.error,
                  foregroundColor: AppColors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Text('Delete'),
              ),
            ),
            SizedBox(height: 12),
            _SecondaryButton(
              label: 'Cancel',
              onPressed: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddTagSheet extends StatefulWidget {
  const _AddTagSheet({required this.onAdd});
  final Future<void> Function(String) onAdd;
  @override
  State<_AddTagSheet> createState() => _AddTagSheetState();
}

class _AddTagSheetState extends State<_AddTagSheet> {
  final _controller = TextEditingController();
  bool _busy = false;
  String? _error;
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) return;
    final tag = _controller.text.trim().replaceAll('#', '');
    if (tag.isEmpty) {
      setState(() => _error = 'Enter a tag name.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onAdd(tag);
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not save tag. Try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => WellnessSheet(
    title: 'Add a tag',
    busy: _busy,
    children: [
      const Text('Add a label to help find this entry later.'),
      TextField(
        key: const ValueKey('journal-tag-input'),
        controller: _controller,
        autofocus: true,
        enabled: !_busy,
        decoration: InputDecoration(
          labelText: 'Tag name',
          hintText: 'e.g. Reflection',
          errorText: _error,
        ),
      ),
      const SizedBox(height: 12),
      WellnessAction(
        key: const ValueKey('journal-tag-save'),
        label: 'Save tag',
        onPressed: _busy ? null : _save,
      ),
    ],
  );
}

class _TagRow extends StatelessWidget {
  const _TagRow({
    required this.tags,
    required this.onAddTag,
    this.compact = false,
  });

  final List<String> tags;
  final VoidCallback onAddTag;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (final tag in tags)
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 8 : 12,
              vertical: compact ? 4 : 8,
            ),
            decoration: BoxDecoration(
              border: AppSurface.border(context),
              color: AppSurface.tint(context, AppColors.primarySubtle),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Text(
              '#$tag',
              style: AppTextStyles.body2.copyWith(
                color: wellnessAccentInk(context),
                fontSize: compact ? 12 : 14,
              ),
            ),
          ),
        if (!compact)
          TextButton(onPressed: onAddTag, child: const Text('+ Add tag')),
      ],
    );
  }
}

class _EditorFooter extends StatelessWidget {
  const _EditorFooter({
    required this.keyboardOpen,
    required this.tags,
    required this.wordCount,
    required this.status,
    required this.onAddTag,
  });

  final List<String> tags;
  final bool keyboardOpen;
  final int wordCount;
  final String status;
  final VoidCallback onAddTag;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 16,
          runSpacing: 6,
          children: [
            if (keyboardOpen || tags.isEmpty)
              TextButton(
                onPressed: onAddTag,
                child: Text(tags.isEmpty ? '+ Add tag' : '${tags.length} tags'),
              )
            else
              _TagRow(tags: tags, onAddTag: onAddTag),
            Wrap(
              spacing: 6,
              children: [
                Text('$wordCount words', style: _captionStyle(context)),
                Text('·', style: _captionStyle(context)),
                Semantics(
                  liveRegion: true,
                  child: Text(status, style: _captionStyle(context)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _JournalSubScaffold extends StatelessWidget {
  const _JournalSubScaffold({required this.child, this.action, this.onBack});

  final Widget child;
  final Widget? action;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 16, 0),
              child: Row(
                children: [
                  IconButton.outlined(
                    tooltip: 'Back',
                    onPressed: onBack ?? () => Navigator.pop(context),
                    icon: Icon(
                      Icons.arrow_back,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const Spacer(),
                  if (action != null) action!,
                ],
              ),
            ),
            Expanded(child: child),
          ],
        ),
      ),
    );
  }
}

class _NoMatches extends StatelessWidget {
  const _NoMatches({required this.filter});

  final String filter;

  @override
  Widget build(BuildContext context) {
    return _WarmPanel(
      child: Text(
        filter == 'All' ? 'No entries yet.' : 'No entries match this filter.',
        style: AppTextStyles.body1.copyWith(
          color: Theme.of(context).brightness == Brightness.dark
              ? AppColors.textMutedDark
              : AppColors.textMutedLight,
        ),
      ),
    );
  }
}

class _WarmPanel extends StatelessWidget {
  const _WarmPanel({
    required this.child,
    this.color,
    this.borderColor,
    this.padding = const EdgeInsets.all(20),
  });

  final Widget child;
  final Color? color;
  final Color? borderColor;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: color != null && color!.a < 1
            ? AppSurface.tint(context, color!)
            : color ?? colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.fromBorderSide(
          AppSurface.side(context, color: borderColor),
        ),
      ),
      child: child,
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  const _PrimaryButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: Theme.of(context).colorScheme.primary,
          foregroundColor: AppColors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: Text(label),
      ),
    );
  }
}

class _SecondaryButton extends StatelessWidget {
  const _SecondaryButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: Theme.of(context).colorScheme.onSurface,
          side: BorderSide(color: Theme.of(context).dividerColor),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: Text(label),
      ),
    );
  }
}

class _AnimatedIn extends StatelessWidget {
  const _AnimatedIn({
    required this.controller,
    required this.child,
    required this.index,
  });
  final AnimationController controller;
  final Widget child;
  final int index;
  @override
  Widget build(BuildContext context) {
    final w = context.cozyColors.wellness;
    if (MediaQuery.disableAnimationsOf(context) || index >= w.staggerLimit) {
      return child;
    }
    final delay =
        index * w.stagger.inMilliseconds / controller.duration!.inMilliseconds;
    final interval = Interval(delay, delay + .5, curve: Curves.easeOutCubic);
    return AnimatedBuilder(
      animation: controller,
      child: child,
      builder: (context, child) {
        final value = interval.transform(controller.value);
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, w.small * (1 - value)),
            child: child,
          ),
        );
      },
    );
  }
}

class _SkeletonBox extends StatelessWidget {
  const _SkeletonBox({this.width, required this.height, this.radius = 12});

  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return SkeletonLoader(width: width, height: height, radius: radius);
  }
}

class _SkeletonCircle extends StatelessWidget {
  const _SkeletonCircle({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SkeletonLoader(width: size, height: size, radius: size / 2);
  }
}

extension on JournalEntry {
  String get cardTitle {
    return switch (type) {
      'voice' => '🎤 Voice note',
      'guided' => '✎ Guided · $title',
      'free' => body.isEmpty ? 'Tap to write' : body,
      _ => title ?? body,
    };
  }
}

class JournalPrompt {
  const JournalPrompt({
    required this.id,
    required this.category,
    required this.text,
  });

  final String id;
  final String category;
  final String text;
}

class _EntryAction {
  const _EntryAction(this.action);

  final String action;
}

TextStyle _captionStyle(BuildContext context) => AppTextStyles.body2.copyWith(
  color: Theme.of(context).colorScheme.onSurfaceVariant,
  fontSize: 14,
  fontWeight: FontWeight.w500,
);

InputDecoration _inputDecoration(BuildContext context, String hint) {
  return InputDecoration(
    hintText: hint,
    hintStyle: AppTextStyles.body1.copyWith(
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    ),
    filled: true,
    fillColor: Theme.of(context).colorScheme.surfaceContainer,
    contentPadding: EdgeInsets.all(16),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(
        color: Theme.of(context).colorScheme.outlineVariant,
      ),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: AppColors.primary, width: 1.5),
    ),
  );
}

String _timeNow() {
  final now = DateTime.now();
  final hour = now.hour.toString().padLeft(2, '0');
  final minute = now.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}

String _detailDate(DateTime date) =>
    DateFormat('d MMMM y · h:mm a').format(date);

String _shortDate(DateTime date) {
  final today = DateUtils.isSameDay(date, DateTime.now());
  return DateFormat(today ? "'Today', d MMMM" : 'EEE, d MMMM').format(date);
}

String _formatDuration(int seconds) {
  final minutes = seconds ~/ 60;
  final remainder = (seconds % 60).toString().padLeft(2, '0');
  return '$minutes:$remainder';
}
