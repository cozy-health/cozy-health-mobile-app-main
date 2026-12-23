import '../../../../core/theme/app_spacing.dart';
import '../widgets/settings_reference_scaffold.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/routing/app_router.dart';
import 'package:share_plus/share_plus.dart';
import '../../../../core/services/local_db_service.dart';
import '../../../../core/storage/token_storage.dart';
import '../../../../core/widgets/wellness_panel.dart';

class DataExportScreen extends StatefulWidget {
  const DataExportScreen({super.key, this.local, this.tokens, this.sharing});

  final LocalDbService? local;
  final TokenStorage? tokens;
  final SharePlus? sharing;
  @override
  State<DataExportScreen> createState() => _DataExportScreenState();
}

class _DataExportScreenState extends State<DataExportScreen> {
  bool _busy = false;
  String? _status;
  Future<void> _export() async {
    if (_busy) return;
    final local = widget.local ?? LocalDbService();
    final tokens = widget.tokens ?? TokenStorage();
    final owner = local.activeUserId;
    final generation = TokenStorage.generation;
    bool active() =>
        mounted &&
        owner == local.activeUserId &&
        generation == TokenStorage.generation;
    setState(() {
      _busy = true;
      _status = null;
    });
    try {
      if (owner == null || owner.startsWith('guest_')) {
        if (active()) {
          setState(() => _status = 'Sign in to export your account data.');
        }
        return;
      }
      final token = await tokens.getToken();
      if (!active()) return;
      if (token == null) {
        setState(() => _status = 'Sign in to export your account data.');
        return;
      }
      final payload = {
        'exported_at': DateTime.now().toUtc().toIso8601String(),
        'scope':
            'Records currently saved on this device. Cloud-only records and audio files are not included.',
        'profile': local.getUserProfile()?.toJson(),
        'moods': local.getAllMoodEntries().map((row) => row.toJson()).toList(),
        'journals': local
            .getAllJournalEntries()
            .map((row) => row.toJson()..remove('local_voice_path'))
            .toList(),
        'conversations': local
            .getAllChatConversations()
            .map((row) => row.toJson())
            .toList(),
        'messages': local.chatMessageBox.values
            .map((row) => row.toJson())
            .toList(),
      };
      final box = await local.settingsBox();
      if (!active()) return;
      final currentToken = await tokens.getToken();
      if (!active() || currentToken == null) return;
      final result = await (widget.sharing ?? SharePlus.instance).share(
        ShareParams(
          files: [
            XFile.fromData(
              utf8.encode(const JsonEncoder.withIndent('  ').convert(payload)),
              mimeType: 'application/json',
            ),
          ],
          fileNameOverrides: ['cozy-device-data.json'],
        ),
      );
      if (!active()) return;
      if (result.status == ShareResultStatus.success) {
        await box.put(
          'last_device_export',
          DateTime.now().toUtc().toIso8601String(),
        );
        if (!active()) return;
        setState(() => _status = 'Export shared.');
      } else {
        setState(
          () => _status =
              'The share sheet closed. No download or delivery has been confirmed.',
        );
      }
    } catch (_) {
      if (active()) {
        setState(
          () => _status = 'Could not create or share the export. Please retry.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => SettingsReferenceScaffold(
    appBar: AppBar(title: const Text('Your data')),
    body: ListView(
      padding: const EdgeInsets.all(pageGutter),
      children: [
        _card(
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Copy saved on this phone',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Account details, mood logs, journals and conversations on this device. Audio and cloud-only records are not included.',
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _busy ? null : _export,
                  child: Text(_busy ? 'Preparing…' : 'Create and share file'),
                ),
                if (_status != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(_status!),
                  ),
              ],
            ),
          ),
        ),
        _request(Icons.download_outlined, 'Ask for your full account data'),
        _request(Icons.person_outline, 'Correct your profile details'),
      ],
    ),
  );

  Widget _card(Widget child) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Material(
      color: Theme.of(context).colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    ),
  );

  Widget _request(IconData icon, String title) => _card(
    ListTile(
      leading: Icon(icon, color: wellnessAccentInk(context)),
      title: Text(title),
      subtitle: const Text('Reviewed by our team.'),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => context.push(AppRouter.privacyRequests),
    ),
  );
}
