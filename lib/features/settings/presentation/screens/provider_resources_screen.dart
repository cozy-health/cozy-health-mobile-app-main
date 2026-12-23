import '../../../../core/widgets/state_art.dart';
import 'package:cozy_health/core/widgets/skeleton_loader.dart';
import '../../../../core/services/network_status.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/settings_service.dart';
import '../../../../core/theme/cozy_colors.dart';
import '../../../../core/services/local_db_service.dart';
import '../../../../core/widgets/wellness_panel.dart';

class ProviderResourcesScreen extends StatefulWidget {
  const ProviderResourcesScreen({
    super.key,
    this.settingsService,
    this.embedded = false,
  });
  final SettingsService? settingsService;
  final bool embedded;

  @override
  State<ProviderResourcesScreen> createState() =>
      _ProviderResourcesScreenState();
}

class _ProviderResourcesScreenState extends State<ProviderResourcesScreen> {
  late final SettingsService _service;
  final List<Map<String, dynamic>> _items = [];
  bool _loading = true;
  int _page = 0;
  int _lastPage = 1;
  String? _updating;
  String? _error;
  bool get _offline => networkOffline.value == true;
  void _connectionChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    networkOffline.removeListener(_connectionChanged);
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    networkOffline.addListener(_connectionChanged);
    _service = widget.settingsService ?? SettingsService();
    _load();
  }

  Future<void> _load({bool more = false}) async {
    final owner = LocalDbService().activeUserId;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final page = more ? _page + 1 : 1;
      final response = await _service.getProviderResources(page: page);
      if (!mounted || owner != LocalDbService().activeUserId) return;
      setState(() {
        if (!more) _items.clear();
        _items.addAll(
          (response['data'] as List? ?? []).whereType<Map>().map(
            (item) => Map<String, dynamic>.from(item),
          ),
        );
        _page = page;
        _lastPage = (response['last_page'] as num?)?.toInt() ?? page;
      });
    } catch (_) {
      if (mounted && owner == LocalDbService().activeUserId) {
        setState(() => _error = 'Unable to load provider resources.');
      }
    } finally {
      if (mounted && owner == LocalDbService().activeUserId) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _update(Map<String, dynamic> item, String status) async {
    if (_offline) return;
    final owner = LocalDbService().activeUserId;
    final id = item['id'].toString();
    setState(() {
      _updating = id;
      _error = null;
    });
    try {
      final response = await _service.updateProviderResource(
        assignmentId: id,
        status: status,
      );
      if (!mounted || owner != LocalDbService().activeUserId) return;
      final updated = response['assignment'] as Map<String, dynamic>;
      setState(() {
        final index = _items.indexWhere(
          (entry) => entry['id'].toString() == id,
        );
        if (index >= 0) _items[index] = updated;
      });
    } catch (_) {
      if (mounted && owner == LocalDbService().activeUserId) {
        setState(
          () => _error =
              'Unable to update this resource. Its status has not changed.',
        );
      }
    } finally {
      if (mounted && owner == LocalDbService().activeUserId) {
        setState(() => _updating = null);
      }
    }
  }

  Future<void> _open(String url) async {
    final uri = Uri.tryParse(url);
    try {
      if (uri == null ||
          !['http', 'https'].contains(uri.scheme) ||
          !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        throw StateError('Cannot open resource');
      }
    } catch (_) {
      if (mounted) setState(() => _error = 'Unable to open this resource.');
    }
  }

  Widget _card(Map<String, dynamic> item) {
    final resource = item['resource'] as Map? ?? {};
    final provider = item['provider'] as Map? ?? {};
    final status = item['status']?.toString() ?? 'assigned';
    final url = resource['url']?.toString();
    final w = context.cozyColors.wellness;
    return Padding(
      padding: EdgeInsets.only(bottom: w.gap),
      child: WellnessPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Text(
              'From ${provider['name'] ?? 'your provider'}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            Text(
              resource['title']?.toString() ?? 'Resource',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (provider['practice'] != null)
              Text(provider['practice'].toString()),
            Text(
              [
                resource['type']?.toString(),
                if (resource['duration_minutes'] != null)
                  '${resource['duration_minutes']} min',
              ].whereType<String>().join(' · '),
            ),
            if (resource['description'] != null)
              Text(resource['description'].toString()),
            if (item['notes'] != null)
              Text('Provider guidance: ${item['notes']}'),
            Text(
              {
                    'assigned': 'Assigned',
                    'completed': 'Completed',
                    'declined': 'Declined',
                  }[status] ??
                  status,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: wellnessAccentInk(context),
              ),
            ),
            if (url != null && url.isNotEmpty)
              WellnessAction(
                label: 'Open resource',
                filled: true,
                onPressed: _offline ? null : () => _open(url),
              ),
            if (status == 'assigned')
              Wrap(
                spacing: 8,
                children: [
                  WellnessAction(
                    label: 'Mark complete',
                    onPressed: _offline || _updating != null
                        ? null
                        : () => _update(item, 'completed'),
                  ),
                  WellnessAction(
                    label: 'Decline',
                    onPressed: _offline || _updating != null
                        ? null
                        : () => _update(item, 'declined'),
                  ),
                ],
              ),
            if (_updating == item['id'].toString())
              const LinearProgressIndicator(),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[
      if (_error != null) ...[
        Text(
          _error!,
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
        TextButton(
          onPressed: _loading || _updating != null ? null : () => _load(),
          child: const Text('Try again'),
        ),
      ],
      if (_loading && _items.isEmpty) const ScreenSkeleton(),
      if (!_loading && _error == null && _items.isEmpty)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 60),
          child: Column(
            children: [
              StateArt(icon: Icons.description_outlined),
              SizedBox(height: 20),
              Text(
                'Resources assigned by your provider will appear here.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ..._items.map(_card),
      if (_page < _lastPage && _items.isNotEmpty)
        TextButton(
          onPressed: _loading || _updating != null
              ? null
              : () => _load(more: true),
          child: Text(_loading ? 'Loading...' : 'Load more'),
        ),
    ];
    final content = RefreshIndicator.adaptive(
      onRefresh: () async {
        if (!_loading && _updating == null) await _load();
      },
      child: ListView(
        padding: EdgeInsets.all(context.cozyColors.wellness.page),
        physics: const AlwaysScrollableScrollPhysics(),
        children: children,
      ),
    );
    if (widget.embedded) return content;
    return Scaffold(
      appBar: AppBar(title: const Text('Provider Resources')),
      body: content,
    );
  }
}
