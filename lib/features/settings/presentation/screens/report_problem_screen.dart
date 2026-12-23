import '../../../../core/theme/app_spacing.dart';
import '../widgets/settings_reference_scaffold.dart';
import 'package:cozy_health/core/widgets/app_snackbar.dart';
import 'package:flutter/material.dart';
import '../../../../core/api/api_client.dart';
import '../../../../core/services/local_db_service.dart';
import '../../../../core/widgets/security_blur.dart';
import 'package:uuid/uuid.dart';

class ReportProblemScreen extends StatefulWidget {
  const ReportProblemScreen({super.key, this.feedback = false});
  final bool feedback;
  @override
  State<ReportProblemScreen> createState() => _ReportProblemScreenState();
}

class _ReportProblemScreenState extends State<ReportProblemScreen> {
  final _message = TextEditingController();
  final _owner = LocalDbService().activeUserId;
  bool _busy = false;
  String? _error;
  String _category = 'General';
  late bool _idea = widget.feedback;
  String _requestId = const Uuid().v4();
  String? _lastPayload;
  Future<void> _submit() async {
    if (_owner != LocalDbService().activeUserId ||
        _busy ||
        _message.text.trim().isEmpty) {
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final payload = '$_idea:$_category:${_message.text.trim()}';
    if (_lastPayload != payload) {
      _requestId = const Uuid().v4();
      _lastPayload = payload;
    }
    try {
      await ApiClient().post(
        '/support/reports',
        data: {
          'subject': '${_idea ? 'Feedback' : 'Problem report'}: $_category',
          'message': _message.text.trim(),
          'request_id': _requestId,
        },
      );
      if (!mounted || _owner != LocalDbService().activeUserId) return;
      AppSnackbar.show(
        context,
        const SnackBar(content: Text('Your report was received. Thank you.')),
      );
      Navigator.of(context).pop();
    } catch (_) {
      if (mounted) {
        setState(
          () => _error =
              'Could not submit. Your message is still here; please retry.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      SecurityBlur(child: _buildReport(context));

  Widget _buildReport(BuildContext context) => SettingsReferenceScaffold(
    appBar: AppBar(title: const Text('Contact us')),
    body: SafeArea(
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(pageGutter),
              children: [
                SegmentedButton<bool>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: false, label: Text('A problem')),
                    ButtonSegment(value: true, label: Text('An idea')),
                  ],
                  selected: {_idea},
                  onSelectionChanged: _busy
                      ? null
                      : (value) => setState(() => _idea = value.first),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _category,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: [
                    for (final name in [
                      'General',
                      'Bug',
                      'Feature request',
                      'Account',
                    ])
                      DropdownMenuItem(value: name, child: Text(name)),
                  ],
                  onChanged: _busy
                      ? null
                      : (value) =>
                            setState(() => _category = value ?? 'General'),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _message,
                  enabled: !_busy,
                  onChanged: (_) => setState(() {}),
                  maxLength: 10000,
                  minLines: 6,
                  maxLines: 14,
                  decoration: InputDecoration(
                    hintText: _idea
                        ? 'What would you like to see?'
                        : 'What happened, and on which screen?',
                  ),
                ),
                Text(
                  'Support messages are not read in real time. If you feel unsafe, reach someone you trust.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(_error!),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _busy || _message.text.trim().isEmpty
                    ? null
                    : _submit,
                child: Text(_busy ? 'Sending…' : 'Send'),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
