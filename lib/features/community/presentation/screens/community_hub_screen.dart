import '../../../../core/widgets/skeleton_loader.dart';
import '../../../../core/widgets/app_button.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/theme/cozy_colors.dart';
import '../../../../core/widgets/app_pressable.dart';
import '../../../../core/widgets/wellness_panel.dart';
import '../../data/community_repository.dart';
import '../../data/community_moderation_state.dart';
import '../community_local_state.dart';
import '../widgets/community_prompts.dart';
import '../widgets/community_groups.dart';
import '../widgets/post_actions.dart';
import '../widgets/post_card.dart';
import '../../../notifications/presentation/widgets/notification_bell.dart';

class CommunityHubScreen extends StatefulWidget {
  const CommunityHubScreen({super.key, this.posts, this.initialTopic});
  final String? initialTopic;
  final List<Map<String, dynamic>>? posts;
  @override
  State<CommunityHubScreen> createState() => _CommunityHubScreenState();
}

class _CommunityHubScreenState extends State<CommunityHubScreen> {
  late final CommunityRepository _repository;
  late String _filter = widget.initialTopic ?? 'All';
  bool _groups = false;
  static const _topics = [
    'All',
    'Anxiety',
    'Depression',
    'Trauma',
    'Sleep',
    'Work',
    'Self-care',
    'Relationships',
    'Self-compassion',
    'Work & Life',
    'Grief & Loss',
  ];
  @override
  void initState() {
    super.initState();
    CommunityModerationState.instance.addListener(_refresh);
    _repository = CommunityRepository(
      usePlaceholderData: widget.posts != null ? true : null,
    )..addListener(_refresh);
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    CommunityModerationState.instance.removeListener(_refresh);
    _repository.removeListener(_refresh);
    _repository.dispose();
    super.dispose();
  }

  void _write(String draft) => context.push(
    AppRouter.createPost,
    extra: {'draft': draft, 'topic': _filter == 'All' ? null : _filter},
  );

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context),
        c = t.colorScheme,
        w = context.cozyColors.wellness;
    final posts = (widget.posts ?? _repository.posts)
        .where(
          (p) =>
              CommunityLocalState.instance.isVisible(p) &&
              (_filter == 'All' || p['topic'] == _filter),
        )
        .toList();
    // A sideways tablet has room for a grid of posts.
    final columns =
        MediaQuery.sizeOf(context).width >= 1000 &&
            MediaQuery.textScalerOf(context).scale(14) <= 18
        ? 3
        : 1;
    final rows = (posts.length / columns).ceil();
    // With nothing to read, the space invites a first post instead.
    final nothingYet =
        posts.isEmpty &&
        !(_repository.loading && widget.posts == null) &&
        !(_repository.error != null && widget.posts == null);
    return Scaffold(
      backgroundColor: w.canvas(
        t.brightness,
        MediaQuery.highContrastOf(context),
      ),
      body: SafeArea(
        bottom: !WellnessFloatingNavigation.overlapsContent(context),
        child: RefreshIndicator.adaptive(
          onRefresh: _repository.load,
          child: ListView.builder(
            padding: EdgeInsets.fromLTRB(
              w.page,
              w.contentGap,
              w.page,
              wellnessFloatingClearance(context),
            ),
            itemCount: _groups ? 1 : rows + 2,
            itemBuilder: (context, index) {
              if (index == 0) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Community',
                                style: t.textTheme.headlineMedium?.copyWith(
                                  fontSize: w.tabTitle,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                'Share at your own pace.',
                                style: w.subtitleStyle.copyWith(
                                  color: c.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const NotificationBell(),
                      ],
                    ),
                    if (CommunityModerationState.instance.restricted) ...[
                      const Text(
                        'Community participation is restricted. You can still read, report, block and appeal.',
                      ),
                      const SizedBox(height: 12),
                      WellnessAction(
                        label: 'Moderation decisions and appeals',
                        onPressed: () => context.push('/community/moderation'),
                      ),
                    ],
                    SizedBox(height: w.gap),
                    AppPressable(
                      label: 'Search community',
                      onPressed: () => context.push(AppRouter.communitySearch),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: w.label,
                          vertical: w.small,
                        ),
                        constraints: BoxConstraints(minHeight: w.touch),
                        decoration: BoxDecoration(
                          color: c.surface,
                          border: Border.all(color: c.outlineVariant),
                          borderRadius: BorderRadius.circular(w.tileRadius),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.search_rounded),
                            SizedBox(width: w.contentGap),
                            Expanded(
                              child: Text(
                                'Search posts and groups',
                                style: w.bodyStyle.copyWith(
                                  color: c.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(height: w.gap),
                    WellnessSegments(
                      labels: const ['Posts', 'Groups'],
                      selected: _groups ? 1 : 0,
                      keyPrefix: 'community-tab',
                      onSelected: (i) => setState(() => _groups = i == 1),
                    ),
                    SizedBox(height: w.gap),
                    if (_groups)
                      CommunityGroups(
                        onBrowseTopic: (topic) => setState(() {
                          _groups = false;
                          _filter = topic;
                        }),
                      )
                    else ...[
                      if (!nothingYet) ...[
                        WellnessPanel(
                          child: LayoutBuilder(
                            builder: (context, box) {
                              final prompt = Row(
                                children: [
                                  CircleAvatar(
                                    backgroundColor: w.accentPanel(
                                      t.colorScheme,
                                    ),
                                    child: Icon(
                                      Icons.edit_outlined,
                                      size: 20,
                                      color: wellnessAccentInk(context),
                                    ),
                                  ),
                                  SizedBox(width: w.contentGap),
                                  Expanded(
                                    child: Text(
                                      'Share something…',
                                      style: w.bodyStyle.copyWith(
                                        color: c.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                ],
                              );
                              final create = AppButton(
                                padding: EdgeInsets.symmetric(
                                  horizontal: w.gap,
                                  vertical: w.small,
                                ),
                                labelStyle: w.subtitleStyle.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                                width:
                                    MediaQuery.textScalerOf(context).scale(14) >
                                        18
                                    ? double.infinity
                                    : 124,
                                text: 'Create a post',
                                onPressed:
                                    CommunityModerationState.instance.restricted
                                    ? null
                                    : () => context.push(AppRouter.createPost),
                              );
                              return MediaQuery.textScalerOf(
                                        context,
                                      ).scale(14) >
                                      18
                                  ? Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        prompt,
                                        SizedBox(height: w.contentGap),
                                        create,
                                      ],
                                    )
                                  : Row(
                                      children: [
                                        Expanded(child: prompt),
                                        create,
                                      ],
                                    );
                            },
                          ),
                        ),
                        SizedBox(height: w.gap),
                      ],
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            for (final topic in _topics)
                              Padding(
                                padding: EdgeInsets.only(right: w.small),
                                child: AppPressable(
                                  selected: _filter == topic,
                                  onPressed: () =>
                                      setState(() => _filter = topic),
                                  child: Container(
                                    constraints: BoxConstraints(
                                      minHeight: w.touch,
                                    ),
                                    alignment: Alignment.center,
                                    padding: EdgeInsets.symmetric(
                                      horizontal: w.contentGap,
                                      vertical: w.small,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _filter == topic
                                          ? w.accentPanel(c)
                                          : c.surface,
                                      border: Border.all(
                                        color: _filter == topic
                                            ? wellnessAccentInk(context)
                                            : c.outlineVariant,
                                      ),
                                      borderRadius: BorderRadius.circular(
                                        w.chipRadius,
                                      ),
                                    ),
                                    child: Text(
                                      topic,
                                      style: w.subtitleStyle.copyWith(
                                        fontWeight: FontWeight.w600,
                                        color: _filter == topic
                                            ? wellnessAccentInk(context)
                                            : c.onSurface,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      SizedBox(height: w.sectionSpacing),
                      if (_repository.loading && widget.posts == null)
                        const ScreenSkeleton(),
                      if (_repository.error != null &&
                          widget.posts == null) ...[
                        WellnessPanel(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _repository.error!,
                                style: t.textTheme.titleSmall,
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Please check your connection and retry.',
                              ),
                              const SizedBox(height: 12),
                              AppButton(
                                text: 'Try again',
                                role: AppButtonRole.secondary,
                                onPressed: _repository.load,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                      if (nothingYet) ...[
                        CommunityPrompts(
                          title: _filter == 'All'
                              ? 'Start the conversation'
                              : 'Start the $_filter conversation',
                          subtitle: 'Pick a first line, or write your own.',
                          items: [
                            for (final (line, hint) in const [
                              (
                                'Something that helped me was',
                                'Share what worked',
                              ),
                              (
                                'Today I am finding it hard to',
                                'Say where you are',
                              ),
                              ('Has anyone else felt', 'Ask the others'),
                            ])
                              (
                                '$line...',
                                hint,
                                CommunityModerationState.instance.restricted
                                    ? null
                                    : () => _write('$line '),
                              ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        AppButton(
                          text: 'Write my own',
                          onPressed:
                              CommunityModerationState.instance.restricted
                              ? null
                              : () => _write(''),
                        ),
                      ],
                    ],
                  ],
                );
              }
              if (index <= rows) {
                Widget card(Map<String, dynamic> post) => Padding(
                  padding: EdgeInsets.only(bottom: w.gap),
                  child: PostCard(
                    post: post,
                    onTap: () => context.push(
                      AppRouter.postDetail,
                      extra: {'post': post},
                    ),
                    onAvatarTap: () {
                      if (post['isAnonymous'] != true) {
                        context.push(
                          AppRouter.userProfile,
                          extra: {
                            'username': post['username'],
                            'authorId': post['authorId'],
                          },
                        );
                      }
                    },
                    onLongPress: () => PostActions.show(context, post),
                  ),
                );
                final start = (index - 1) * columns;
                if (columns == 1) return card(posts[start]);
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: w.gap,
                  children: [
                    for (var i = start; i < start + columns; i++)
                      Expanded(
                        child: i < posts.length
                            ? card(posts[i])
                            : const SizedBox.shrink(),
                      ),
                  ],
                );
              }
              if (nothingYet) return const SizedBox.shrink();
              return Padding(
                padding: EdgeInsets.only(top: w.contentGap),
                child: WellnessPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'A little care goes a long way',
                        style: t.textTheme.titleMedium,
                      ),
                      SizedBox(height: w.small),
                      const Text(
                        'Share only what feels comfortable. Respect each other’s privacy. Use a post’s options to report a concern.',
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
}
