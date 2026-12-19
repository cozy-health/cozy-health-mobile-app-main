import '../../../../core/theme/app_spacing.dart';
import 'package:cozy_health/core/theme/app_surface.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/routing/app_router.dart';
import '../community_theme.dart';
import '../community_local_state.dart';
import '../../data/community_repository.dart';

class TopicsScreen extends StatefulWidget {
  const TopicsScreen({super.key, this.repository});
  final CommunityRepository? repository;

  @override
  State<TopicsScreen> createState() => _TopicsScreenState();
}

class _TopicsScreenState extends State<TopicsScreen> {
  late final _repository = widget.repository ?? CommunityRepository();

  @override
  void initState() {
    super.initState();
    _repository.addListener(_refresh);
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _repository.removeListener(_refresh);
    if (widget.repository == null) _repository.dispose();
    super.dispose();
  }

  /// Counted from the posts this person can see; nothing is shown until they
  /// have loaded, so a number is never made up.
  String? _count(String topic) {
    if (_repository.loading || _repository.error != null) return null;
    final total = _repository.posts
        .where((post) => post['topic'] == topic)
        .length;
    return total == 1 ? '1 post' : '$total posts';
  }

  @override
  Widget build(BuildContext context) {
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
        title: Text('Topics', style: context.communityHeading3),
        centerTitle: false,
      ),
      body: SafeArea(
        child: ListView.separated(
          padding: const EdgeInsets.symmetric(
            horizontal: pageGutter,
            vertical: 16,
          ),
          itemCount: CommunityLocalState.topics.length,
          separatorBuilder: (_, __) => SizedBox(height: 12),
          itemBuilder: (context, index) {
            final topic = CommunityLocalState.topics[index];
            final count = _count(topic);
            return GestureDetector(
              onTap: () {
                context.push(
                  Uri(
                    path: AppRouter.communityHub,
                    queryParameters: {'topic': topic},
                  ).toString(),
                );
              },
              child: Container(
                constraints: const BoxConstraints(minHeight: 80),
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: AppSurface.border(context),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(topic, style: context.communityHeading3),
                          if (count != null) ...[
                            SizedBox(height: 2),
                            Text(
                              count,
                              style: context.communityBody2.copyWith(
                                color: context.communityMuted,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Icon(
                      Icons.arrow_forward_ios,
                      size: 16,
                      color: context.communityMuted,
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
}
