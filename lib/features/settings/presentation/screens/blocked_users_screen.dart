import '../../../../core/utils/motion.dart';
import '../../../../core/widgets/wellness_panel.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/motion_widgets.dart';
import '../../../../core/widgets/cozy_dialog.dart';
import 'package:cozy_health/core/widgets/skeleton_loader.dart';
import 'package:flutter/material.dart';
import '../../../../core/api/api_client.dart';
import '../../../../core/services/local_db_service.dart';

class BlockedUsersScreen extends StatefulWidget {
  const BlockedUsersScreen({super.key, this.blockedUsers});
  final List<String>? blockedUsers;
  @override
  State<BlockedUsersScreen> createState() => _BlockedUsersScreenState();
}

class _BlockedUsersScreenState extends State<BlockedUsersScreen> {
  final _owner = LocalDbService().activeUserId;
  List<Map<String, dynamic>> _rows = [];
  bool _busy = true;
  Object? _leaving;
  String? _error;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    if (widget.blockedUsers != null) {
      setState(() {
        _rows = [
          for (final name in widget.blockedUsers!) {'name': name},
        ];
        _busy = false;
      });
      return;
    }
    try {
      final rows = <Map<String, dynamic>>[];
      var page = 1, last = 1;
      do {
        final response = await ApiClient().get(
          '/community/blocked',
          query: {'page': page, 'per_page': 50},
        );
        final data = response.data['data'] as Map;
        rows.addAll(
          (data['data'] as List).map(
            (row) => Map<String, dynamic>.from(row as Map),
          ),
        );
        last = (data['last_page'] as num).toInt();
        page++;
      } while (page <= last);
      if (mounted && _owner == LocalDbService().activeUserId) {
        setState(() => _rows = rows);
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _error =
              'Could not load blocked users. Community may be unavailable.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _unblock(Map row) async {
    if (row['id'] == null || _owner != LocalDbService().activeUserId) return;
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => CozyDialog(
        title: Text('Unblock ${row['name']}?'),
        content: const Text(
          'They may be able to interact with you in community again.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Unblock'),
          ),
        ],
      ),
    );
    if (yes != true) return;
    try {
      await ApiClient().delete('/community/users/${row['id']}/block');
      if (!mounted) return;
      // The row fades and closes up before it leaves the list.
      setState(() => _leaving = row['id']);
      await Future<void>.delayed(
        shouldReduceMotion(context)
            ? Duration.zero
            : const Duration(milliseconds: 200),
      );
      if (mounted) {
        setState(() => _rows.removeWhere((item) => item['id'] == _leaving));
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not unblock this person. Please retry.');
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Blocked users')),
    body: FadeIn(
      loading: _busy,
      child: _busy
          ? const ScreenSkeleton()
          : ListView(
              padding: const EdgeInsets.all(pageGutter),
              children: [
                if (_rows.isEmpty && _error == null)
                  SizedBox(height: MediaQuery.sizeOf(context).height * .2),
                if (_error != null) ...[
                  Text(_error!),
                  TextButton(onPressed: _load, child: const Text('Try again')),
                ],
                if (_rows.isEmpty && _error == null)
                  const EmptyState(
                    title: 'No one is blocked',
                    subtitle: 'People you block will appear here.',
                    icon: Icons.group_outlined,
                  ),
                for (final row in _rows)
                  AnimatedSize(
                    key: ValueKey('blocked-${row['id']}-${row['name']}'),
                    duration: const Duration(milliseconds: 200),
                    child: row['id'] != null && row['id'] == _leaving
                        ? const SizedBox(width: double.infinity)
                        : Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: WellnessPanel(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    leading: const CircleAvatar(
                                      child: Icon(Icons.person_outline),
                                    ),
                                    title: Text('${row['name']}'),
                                  ),
                                  const SizedBox(height: 8),
                                  OutlinedButton(
                                    onPressed: row['id'] == null
                                        ? null
                                        : () => _unblock(row),
                                    style: OutlinedButton.styleFrom(
                                      minimumSize: const Size.fromHeight(56),
                                    ),
                                    child: const Text('Unblock'),
                                  ),
                                ],
                              ),
                            ),
                          ),
                  ),
                if (_rows.isNotEmpty)
                  const WellnessPanel(
                    tinted: true,
                    child: Column(
                      children: [
                        Icon(Icons.shield_outlined, size: 36),
                        SizedBox(height: 12),
                        Text(
                          'What blocking does',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Their posts are hidden from you. You can unblock them here at any time.',
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    ),
  );
}
