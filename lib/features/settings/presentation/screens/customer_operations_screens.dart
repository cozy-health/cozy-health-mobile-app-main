import 'package:intl/intl.dart';
import '../../../../core/routing/app_router.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/widgets/motion_widgets.dart';
import '../../../../core/widgets/wellness_panel.dart';
import 'report_problem_screen.dart';
import '../widgets/settings_reference_scaffold.dart';
import 'package:cozy_health/core/widgets/skeleton_loader.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/theme/cozy_colors.dart';
import '../../../../core/widgets/app_pressable.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/security_blur.dart';
import '../../data/customer_operations.dart';

class _Action extends StatelessWidget {
  const _Action(this.label, this.onPressed);
  final String label;
  final VoidCallback? onPressed;
  @override
  Widget build(BuildContext context) {
    final tokens = context.cozyColors.wellness;
    return AppPressable(
      label: label,
      onPressed: onPressed,
      child: Container(
        constraints: BoxConstraints(minHeight: tokens.touch),
        padding: EdgeInsets.all(tokens.small),
        alignment: Alignment.centerLeft,
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
            color: onPressed == null
                ? Theme.of(context).disabledColor
                : Theme.of(context).colorScheme.primary,
          ),
        ),
      ),
    );
  }
}

class SupportInboxScreen extends StatefulWidget {
  const SupportInboxScreen({super.key, this.repository});
  final CustomerOperations? repository;
  @override
  State<SupportInboxScreen> createState() => _SupportInboxScreenState();
}

class _SupportInboxScreenState extends State<SupportInboxScreen> {
  late final _repository = widget.repository ?? CustomerOperations();
  OperationsPage<SupportCase>? _items;
  int _page = 1, _load = 0;
  String? _error;
  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final load = ++_load;
    setState(() {
      _items = null;
      _error = null;
    });
    try {
      final value = await _repository.support(_page);
      if (mounted && _repository.current && load == _load) {
        setState(() => _items = value);
      }
    } catch (_) {
      if (mounted && load == _load) {
        setState(
          () => _error = 'Could not load your conversations. Please retry.',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => SecurityBlur(
    child: SettingsReferenceScaffold(
      appBar: AppBar(title: const Text('Support conversations')),
      body: FadeIn(
        loading: _items == null && _error == null,
        child: ListView(
          padding: EdgeInsets.all(context.cozyColors.wellness.page),
          children: [
            if (_error != null)
              WellnessPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Semantics(liveRegion: true, child: Text(_error!)),
                    const SizedBox(height: 8),
                    AppButton(
                      text: 'Refresh conversations',
                      role: AppButtonRole.secondary,
                      onPressed: _refresh,
                    ),
                  ],
                ),
              ),
            if (_items == null && _error == null) const ScreenSkeleton(),
            if (_items case final page?) ...[
              if (page.items.isEmpty)
                WellnessPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'No support conversations',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const Text('Your support messages will appear here.'),
                    ],
                  ),
                ),
              for (final item in page.items)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _CaseCard(
                    item,
                    onOpen: () async {
                      await Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => SupportConversationScreen(
                            id: item.id,
                            repository: _repository,
                          ),
                        ),
                      );
                      if (mounted && _repository.current) _refresh();
                    },
                  ),
                ),
              const SizedBox(height: 4),
              const _BluePanel(
                icon: Icons.shield_outlined,
                title: 'Not read in real time',
                text: 'If you feel unsafe, reach someone you trust.',
              ),
              const SizedBox(height: 12),
              AppButton(
                text: 'Contact us',
                onPressed: () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const ReportProblemScreen(),
                    ),
                  );
                  if (mounted && _repository.current) _refresh();
                },
              ),
            ],
            if (_page > 1 || (_items?.lastPage ?? 1) > 1)
              Row(
                children: [
                  Expanded(
                    child: _Action(
                      'Previous page',
                      _items != null && _page > 1
                          ? () {
                              _page--;
                              _refresh();
                            }
                          : null,
                    ),
                  ),
                  Expanded(
                    child: _Action(
                      'Next page',
                      _items != null && _page < (_items?.lastPage ?? 1)
                          ? () {
                              _page++;
                              _refresh();
                            }
                          : null,
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    ),
  );
}

class SupportConversationScreen extends StatefulWidget {
  const SupportConversationScreen({
    super.key,
    required this.id,
    this.repository,
  });
  final int id;
  final CustomerOperations? repository;
  @override
  State<SupportConversationScreen> createState() =>
      _SupportConversationScreenState();
}

class _SupportConversationScreenState extends State<SupportConversationScreen> {
  late final _repository = widget.repository ?? CustomerOperations();
  final _body = TextEditingController();
  SupportCase? _thread;
  String? _error, _notice, _sentBody;
  bool _needsThreadRefresh = false;
  String _requestId = const Uuid().v4();
  bool _busy = false;
  int _load = 0;
  @override
  void initState() {
    super.initState();
    _refresh();
  }

  @override
  void dispose() {
    _body.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final load = ++_load;
    setState(() {
      _error = null;
      _busy = true;
    });
    try {
      final value = await _repository.conversation(widget.id);
      if (mounted && _repository.current && load == _load) {
        setState(() {
          _thread = value;
          _needsThreadRefresh = false;
        });
      }
    } catch (_) {
      if (mounted && load == _load) {
        setState(
          () => _error =
              'Could not refresh. Your draft is still here; please retry.',
        );
      }
    } finally {
      if (mounted && load == _load) setState(() => _busy = false);
    }
  }

  Future<void> _send() async {
    final thread = _thread, body = _body.text.trim();
    if (_busy || _needsThreadRefresh || thread == null || body.isEmpty) return;
    if (_sentBody != body) {
      _requestId = const Uuid().v4();
      _sentBody = body;
    }
    setState(() {
      _busy = true;
      _error = null;
      _notice = null;
    });
    try {
      final value = await _repository.reply(
        widget.id,
        thread.version,
        body,
        _requestId,
      );
      if (!mounted || !_repository.current) return;
      _body.clear();
      _sentBody = null;
      setState(() {
        _thread = value;
        _notice = 'Reply saved. Support will see it in this conversation.';
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _needsThreadRefresh = true;
          _error =
              'Could not confirm your reply. Your draft is still here. Refresh the conversation before retrying.';
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => SecurityBlur(
    child: SettingsReferenceScaffold(
      appBar: AppBar(title: const Text('Support conversation')),
      body: ListView(
        padding: EdgeInsets.all(context.cozyColors.wellness.page),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        children: [
          if (_busy) const LinearProgressIndicator(),
          if (_error != null) ...[
            _OperationNotice(_error!, error: true),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 12),
          AppButton(
            text: 'Refresh conversation',
            role: _needsThreadRefresh || _thread == null && _error != null
                ? AppButtonRole.primary
                : AppButtonRole.secondary,
            onPressed: _busy ? null : _refresh,
          ),
          const SizedBox(height: 12),
          if (_notice != null) ...[
            _OperationNotice(_notice!),
            const SizedBox(height: 12),
          ],
          if (_thread case final thread?) ...[
            Text(thread.subject, style: Theme.of(context).textTheme.titleLarge),
            Text('Status: ${thread.status}'),
            Padding(
              padding: EdgeInsets.symmetric(
                vertical: context.cozyColors.wellness.gap,
              ),
              child: _ConversationMessage(
                author: 'You',
                message: thread.message,
              ),
            ),
            for (final reply in thread.messages)
              Padding(
                padding: EdgeInsets.symmetric(
                  vertical: context.cozyColors.wellness.small,
                ),
                child: _ConversationMessage(
                  author: reply.author == 'customer' ? 'You' : 'Support',
                  message: reply.body,
                  support: reply.author != 'customer',
                ),
              ),
            TextField(
              key: const ValueKey('support-reply'),
              controller: _body,
              enabled: !_busy,
              maxLength: 10000,
              minLines: 3,
              maxLines: 8,
              decoration: const InputDecoration(labelText: 'Your reply'),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),
            AppButton(
              text: 'Send reply',
              onPressed:
                  _busy || _needsThreadRefresh || _body.text.trim().isEmpty
                  ? null
                  : _send,
              key: const ValueKey('support-send'),
            ),
          ],
        ],
      ),
    ),
  );
}

class _OperationNotice extends StatelessWidget {
  const _OperationNotice(this.text, {this.error = false});

  final String text;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: error ? colors.errorContainer : colors.secondaryContainer,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Text(
            text,
            style: TextStyle(
              color: error
                  ? colors.onErrorContainer
                  : colors.onSecondaryContainer,
            ),
          ),
        ),
      ),
    );
  }
}

class _ConversationMessage extends StatelessWidget {
  const _ConversationMessage({
    required this.author,
    required this.message,
    this.support = false,
  });
  final String author, message;
  final bool support;

  @override
  Widget build(BuildContext context) => WellnessPanel(
    tinted: support,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(author, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 4),
        Text(message),
      ],
    ),
  );
}

class PrivacyRequestsScreen extends StatefulWidget {
  const PrivacyRequestsScreen({
    super.key,
    this.repository,
    this.onDeviceExport,
  });
  final CustomerOperations? repository;
  final VoidCallback? onDeviceExport;
  @override
  State<PrivacyRequestsScreen> createState() => _PrivacyRequestsScreenState();
}

class _PrivacyRequestsScreenState extends State<PrivacyRequestsScreen> {
  bool get _exportOnly => widget.onDeviceExport != null;
  late final _repository = widget.repository ?? CustomerOperations();
  final _password = TextEditingController(), _value = TextEditingController();
  String _kind = 'export', _field = 'name', _requestId = const Uuid().v4();
  String? _error, _notice, _payloadKey;
  bool _confirmed = false, _busy = false;
  int _page = 1;
  OperationsPage<CustomerPrivacyRequest>? _items;
  @override
  void initState() {
    super.initState();
    _refresh();
  }

  @override
  void dispose() {
    _password.dispose();
    _value.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final value = await _repository.privacy(_page, onlyExports: _exportOnly);
      if (mounted && _repository.current) setState(() => _items = value);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Could not load your privacy requests. Please retry.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _submit() async {
    if (_busy ||
        !_confirmed ||
        _password.text.isEmpty ||
        (_kind == 'correction' && _value.text.trim().isEmpty)) {
      return;
    }
    final key = '$_kind:$_field:${_value.text.trim()}';
    if (_payloadKey != key) {
      _requestId = const Uuid().v4();
      _payloadKey = key;
    }
    setState(() {
      _busy = true;
      _error = null;
      _notice = null;
    });
    try {
      await _repository.requestPrivacy(
        kind: _kind,
        password: _password.text,
        requestId: _requestId,
        changes: _kind == 'correction' ? {_field: _value.text.trim()} : null,
      );
      if (!mounted || !_repository.current) return;
      _password.clear();
      _value.clear();
      _confirmed = false;
      _payloadKey = null;
      setState(() {
        _list = true;
        _notice =
            'Request received for review. Your account has not been deleted or changed by submitting this request.';
      });
      await _refresh();
    } catch (_) {
      if (mounted) {
        setState(
          () => _error =
              'Could not confirm your request. Check your current password and verified email, then retry. Your entered correction is still here.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _download(CustomerPrivacyRequest request) async {
    if (_busy || _password.text.isEmpty) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final bytes = await _repository.download(request.id, _password.text);
      if (!mounted || !_repository.current) return;
      _password.clear();
      final box = context.findRenderObject() as RenderBox?;
      final result = await SharePlus.instance.share(
        ShareParams(
          files: [XFile.fromData(bytes, mimeType: 'application/zip')],
          fileNameOverrides: ['cozy-account-data.zip'],
          sharePositionOrigin: box == null
              ? null
              : box.localToGlobal(Offset.zero) & box.size,
        ),
      );
      if (mounted && _repository.current) {
        setState(
          () => _notice = result.status == ShareResultStatus.success
              ? 'Export shared.'
              : 'Export prepared. Sharing was not confirmed.',
        );
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _error =
              'Could not download or share the export. Check your current password and retry.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  bool _list = false;

  static String _name(String kind) => switch (kind) {
    'export' => 'Account data export',
    'correction' => 'Profile correction',
    'deletion' => 'Account deletion',
    _ => kind,
  };

  Widget _passwordField() => TextField(
    key: const ValueKey('privacy-password'),
    controller: _password,
    enabled: !_busy,
    obscureText: true,
    enableSuggestions: false,
    autocorrect: false,
    decoration: const InputDecoration(labelText: 'Current password'),
    onChanged: (_) => setState(() {}),
  );

  @override
  Widget build(BuildContext context) => SecurityBlur(
    child: PopScope(
      canPop: !_list,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) setState(() => _list = false);
      },
      child: SettingsReferenceScaffold(
        appBar: AppBar(
          title: Text(_list ? 'Your requests' : 'Privacy request'),
          leading: _list
              ? BackButton(onPressed: () => setState(() => _list = false))
              : null,
        ),
        body: ListView(
          key: ValueKey(_list),
          padding: EdgeInsets.all(context.cozyColors.wellness.page),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          children: [
            if (_busy) const LinearProgressIndicator(),
            if (_list && _error != null) _OperationNotice(_error!, error: true),
            if (_notice != null) _OperationNotice(_notice!),
            if (_busy || _error != null || _notice != null)
              const SizedBox(height: 12),
            ...(_list ? _requests() : _form()),
          ],
        ),
      ),
    ),
  );

  List<Widget> _form() => [
    Text(_name(_kind), style: Theme.of(context).textTheme.headlineSmall),
    const SizedBox(height: 8),
    const Text(
      'We review each request. Your password and verified email confirm it is you.',
    ),
    const SizedBox(height: 16),
    if (!_exportOnly)
      DropdownButtonFormField<String>(
        initialValue: _kind,
        isExpanded: true,
        decoration: const InputDecoration(labelText: 'Request type'),
        items: const [
          DropdownMenuItem(value: 'export', child: Text('Account-data export')),
          DropdownMenuItem(
            value: 'correction',
            child: Text('Profile correction'),
          ),
        ],
        onChanged: _busy
            ? null
            : (value) {
                if (value != null) {
                  setState(() {
                    _kind = value;
                    _confirmed = false;
                  });
                }
              },
      ),
    if (_kind == 'correction') ...[
      DropdownButtonFormField<String>(
        initialValue: _field,
        isExpanded: true,
        decoration: const InputDecoration(labelText: 'Profile field'),
        items: const [
          DropdownMenuItem(value: 'name', child: Text('Name')),
          DropdownMenuItem(value: 'username', child: Text('Username')),
          DropdownMenuItem(value: 'bio', child: Text('Bio')),
          DropdownMenuItem(value: 'timezone', child: Text('Timezone')),
          DropdownMenuItem(value: 'country_code', child: Text('Country code')),
        ],
        onChanged: _busy
            ? null
            : (value) {
                if (value != null) setState(() => _field = value);
              },
      ),
      TextField(
        controller: _value,
        enabled: !_busy,
        maxLength: 255,
        decoration: const InputDecoration(labelText: 'Correct value'),
        onChanged: (_) => setState(() {}),
      ),
    ],
    if (!_exportOnly) const SizedBox(height: 12),
    _passwordField(),
    CheckboxListTile(
      key: const ValueKey('privacy-confirm'),
      contentPadding: EdgeInsets.zero,
      controlAffinity: ListTileControlAffinity.leading,
      value: _confirmed,
      onChanged: _busy
          ? null
          : (value) => setState(() => _confirmed = value == true),
      title: Text(
        _kind == 'export'
            ? 'I want a copy of my account data'
            : 'I want to correct my profile',
      ),
    ),
    const SizedBox(height: 8),
    const _BluePanel(
      icon: Icons.download_rounded,
      title: 'What happens next',
      text: 'We check your request. You can follow it under Your requests.',
    ),
    const SizedBox(height: 16),
    // A failed request is explained beside the button that was pressed.
    if (_error != null) ...[
      _OperationNotice(_error!, error: true),
      const SizedBox(height: 12),
    ],
    AppButton(
      key: const ValueKey('privacy-submit'),
      text: 'Send request',
      onPressed:
          !_busy &&
              _confirmed &&
              _password.text.isNotEmpty &&
              (_kind != 'correction' || _value.text.trim().isNotEmpty)
          ? _submit
          : null,
    ),
    TextButton(
      key: const ValueKey('privacy-list'),
      onPressed: () => setState(() => _list = true),
      child: const Text('Your requests'),
    ),
    if (_exportOnly)
      TextButton(
        onPressed: widget.onDeviceExport,
        child: const Text('Export data saved on this device'),
      )
    else
      TextButton(
        onPressed: () => context.push(AppRouter.accountDeletion),
        child: const Text('Looking to delete your account?'),
      ),
  ];

  List<Widget> _requests() {
    final requests = (_items?.items ?? const <CustomerPrivacyRequest>[])
        .where((r) => !_exportOnly || r.kind == 'export')
        .toList();
    final ready = requests.any(
      (r) => r.kind == 'export' && r.status == 'completed',
    );
    return [
      if (_items != null && requests.isEmpty)
        WellnessPanel(
          child: Text(
            _exportOnly
                ? 'No export requests yet.'
                : 'No privacy requests yet.',
          ),
        ),
      if (ready) ...[_passwordField(), const SizedBox(height: 12)],
      for (final request in requests)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _RequestCard(
            request,
            name: _name(request.kind),
            onDownload:
                request.kind == 'export' && request.status == 'completed'
                ? (!_busy && _password.text.isNotEmpty
                      ? () => _download(request)
                      : null)
                : null,
          ),
        ),
      const _BluePanel(
        icon: Icons.lock_outline,
        title: 'Requests are reviewed',
        text: 'You do not need to send it again.',
      ),
      const SizedBox(height: 16),
      AppButton(
        text: 'Refresh',
        role: AppButtonRole.secondary,
        onPressed: _busy ? null : _refresh,
      ),
      if (_page > 1 || (_items?.lastPage ?? 1) > 1)
        Row(
          children: [
            Expanded(
              child: _Action(
                'Previous page',
                !_busy && _page > 1
                    ? () {
                        _page--;
                        _refresh();
                      }
                    : null,
              ),
            ),
            Expanded(
              child: _Action(
                'Next page',
                !_busy && _page < (_items?.lastPage ?? 1)
                    ? () {
                        _page++;
                        _refresh();
                      }
                    : null,
              ),
            ),
          ],
        ),
    ];
  }
}

/// A quiet explanation in a tinted block.
class _BluePanel extends StatelessWidget {
  const _BluePanel({
    required this.icon,
    required this.title,
    required this.text,
  });
  final IconData icon;
  final String title, text;

  @override
  Widget build(BuildContext context) => WellnessPanel(
    tinted: true,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Column(
        children: [
          CircleAvatar(
            radius: 40,
            backgroundColor: Theme.of(context).colorScheme.surface,
            child: Icon(icon, size: 36, color: wellnessAccentInk(context)),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Text(text, textAlign: TextAlign.center),
        ],
      ),
    ),
  );
}

class _RoundIcon extends StatelessWidget {
  const _RoundIcon(this.icon);
  final IconData icon;

  @override
  Widget build(BuildContext context) => CircleAvatar(
    radius: 28,
    backgroundColor: context.cozyColors.wellness.accentPanel(
      Theme.of(context).colorScheme,
    ),
    child: Icon(icon, color: wellnessAccentInk(context)),
  );
}

class _CaseCard extends StatelessWidget {
  const _CaseCard(this.item, {required this.onOpen});
  final SupportCase item;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final date = item.updatedAt;
    final status = item.status.isEmpty
        ? ''
        : '${item.status[0].toUpperCase()}${item.status.substring(1).replaceAll('_', ' ')}';
    return WellnessPanel(
      child: ListTile(
        key: ValueKey('support-case-${item.id}'),
        contentPadding: EdgeInsets.zero,
        leading: const _RoundIcon(Icons.chat_bubble_outline_rounded),
        title: Text(item.subject),
        subtitle: Text(
          [
            status,
            if (date != null) DateFormat('d MMMM').format(date.toLocal()),
          ].join(' · '),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: onOpen,
      ),
    );
  }
}

/// Sent, in review, answered. A stopped request says so in words.
class _RequestCard extends StatelessWidget {
  const _RequestCard(this.request, {required this.name, this.onDownload});
  final CustomerPrivacyRequest request;
  final String name;
  final VoidCallback? onDownload;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), colors = theme.colorScheme;
    final step = switch (request.status) {
      'pending' => 1,
      'processing' || 'held' => 2,
      _ => 3,
    };
    final date = request.createdAt;
    return WellnessPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const _RoundIcon(Icons.download_rounded),
            title: Text(name),
            subtitle: date == null
                ? null
                : Text('Sent ${DateFormat('d MMMM').format(date.toLocal())}'),
          ),
          for (final (number, title, detail) in [
            (1, 'Sent', 'We have your request.'),
            (
              2,
              'In review',
              request.status == 'held'
                  ? 'On hold. We need more time to check it.'
                  : 'Our team is checking it.',
            ),
            (
              3,
              switch (request.status) {
                'declined' => 'Declined',
                'failed' => 'Could not be completed',
                _ => 'Answered',
              },
              request.outcome ?? 'The result shows here.',
            ),
          ])
            Semantics(
              label: number <= step ? 'Reached' : 'Not reached yet',
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  radius: 18,
                  backgroundColor: number <= step
                      ? colors.primary
                      : colors.outlineVariant,
                  child: CircleAvatar(
                    radius: number <= step ? 18 : 16,
                    backgroundColor: number <= step
                        ? colors.primary
                        : colors.surface,
                    child: Text(
                      '$number',
                      style: TextStyle(
                        color: number <= step
                            ? colors.onPrimary
                            : colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
                title: Text(title),
                subtitle: Text(detail),
              ),
            ),
          if (request.kind == 'export' && request.status == 'completed')
            AppButton(text: 'Download approved export', onPressed: onDownload),
        ],
      ),
    );
  }
}
