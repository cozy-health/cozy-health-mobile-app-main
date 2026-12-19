import '../../../../core/theme/app_spacing.dart';
import 'package:cozy_health/core/theme/app_surface.dart';
import 'package:cozy_health/core/widgets/app_snackbar.dart';
import 'package:flutter/material.dart';
import '../../../../core/data/demo_mode.dart';
import 'package:go_router/go_router.dart';
import '../community_theme.dart';

class MessageRequestsScreen extends StatefulWidget {
  const MessageRequestsScreen({super.key});

  @override
  State<MessageRequestsScreen> createState() => _MessageRequestsScreenState();
}

class _MessageRequestsScreenState extends State<MessageRequestsScreen> {
  final List<Map<String, dynamic>> _requests = [
    {'username': 'mike', 'preview': 'Hi, I saw your post and...'},
  ];

  void _removeRequest(int index, String action) {
    setState(() {
      _requests.removeAt(index);
    });
    AppSnackbar.show(
      context,
      AppSnackbar.fromLegacy(content: Text('Request $action.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!DemoMode.instance.enabled) {
      return Scaffold(
        appBar: AppBar(title: const Text('Message requests')),
        body: const SafeArea(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text('Community message requests are not available yet.'),
          ),
        ),
      );
    }
    return Scaffold(
      backgroundColor: context.communityBackground,
      appBar: AppBar(
        backgroundColor: context.communityBackground,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back,
            color: Theme.of(context).colorScheme.onSurface,
          ),
          onPressed: () => context.pop(),
        ),
        title: Text('Requests', style: context.communityHeading3),
        centerTitle: false,
      ),
      body: SafeArea(child: _requests.isEmpty ? _buildEmpty() : _buildList()),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Text(
        'No message requests.',
        style: context.communityBody1.copyWith(color: context.communityMuted),
      ),
    );
  }

  Widget _buildList() {
    return ListView.builder(
      padding: const EdgeInsets.all(pageGutter),
      itemCount: _requests.length,
      itemBuilder: (context, index) {
        final request = _requests[index];
        final username = request['username'] as String;

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(16),
            border: AppSurface.border(context),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Theme.of(
                        context,
                      ).colorScheme.primary.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      username.substring(0, 1).toUpperCase(),
                      style: context.communityBody1.copyWith(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  SizedBox(width: 12),
                  Text(
                    '@$username',
                    style: context.communityBody1.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 12),
              Text(
                '"${request['preview']}"',
                style: context.communityBody1.copyWith(
                  fontStyle: FontStyle.italic,
                ),
              ),
              SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => _removeRequest(index, 'accepted'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Theme.of(context).colorScheme.primary,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: Text(
                        'Accept',
                        style: context.communityBody2.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _removeRequest(index, 'declined'),
                      style: OutlinedButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        side: BorderSide(
                          color: Theme.of(
                            context,
                          ).dividerColor.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Text(
                        'Decline',
                        style: context.communityBody2.copyWith(
                          color: Theme.of(context).colorScheme.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
