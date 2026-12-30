import '../../../crisis/presentation/widgets/crisis_check.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/safety_help_action.dart';
import 'package:cozy_health/core/theme/app_surface.dart';
// TODO: wire to backend when endpoint exists
import 'package:cozy_health/core/widgets/app_snackbar.dart';
import 'package:flutter/material.dart';
import '../../../../core/widgets/plan_access_prompt.dart';
import 'package:go_router/go_router.dart';
import '../community_theme.dart';
import '../widgets/comment_card.dart';
import '../community_local_state.dart';
import 'comments_screen.dart';
import '../widgets/post_actions.dart';
import '../../../../core/data/demo_mode.dart';
import '../../../../core/api/api_client.dart';
import '../../data/community_repository.dart';
import '../../data/community_moderation_state.dart';
import '../../../../core/services/local_db_service.dart';
import '../../../../core/routing/app_router.dart';

class PostDetailScreen extends StatefulWidget {
  final Map<String, dynamic> post;

  const PostDetailScreen({
    super.key,
    required this.post,
    this.commentsOnly = false,
  });
  final bool commentsOnly;

  @override
  State<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends State<PostDetailScreen> {
  final _owner = LocalDbService().activeUserId;
  bool _sending = false;
  Future<void> _loadComments() async {
    try {
      final rows = await CommunityRepository.pages(
        '/community/posts/${widget.post['id']}/comments',
      );
      if (mounted && _owner == LocalDbService().activeUserId) {
        CommunityLocalState.instance.replaceThread(
          widget.post,
          rows.map(CommunityRepository.post).toList(),
        );
      }
    } catch (_) {
      if (mounted) {
        AppSnackbar.show(
          context,
          AppSnackbar.error(
            'Could not load comments. Please reopen this post to retry.',
          ),
        );
      }
    }
  }

  /// The signed-in person's initial; a plain person when there is no name.
  Widget _ownAvatar(BuildContext context) {
    final name = LocalDbService.instance.getUserProfile()?.name.trim() ?? '';
    final color = Theme.of(context).colorScheme.primary;
    if (name.isEmpty) return Icon(Icons.person_rounded, color: color);
    return Text(
      name.characters.first.toUpperCase(),
      style: context.communityBody2.copyWith(
        color: color,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  Future<void> _sendComment() async {
    if (CommunityModerationState.instance.restricted) return;
    if (!await ensurePlanAccess(context, 'community_participate') || !mounted) {
      return;
    }
    if (_sending || _commentController.text.trim().isEmpty) return;
    setState(() => _sending = true);
    final written = _commentController.text.trim();
    try {
      await ApiClient().post(
        '/community/posts/${widget.post['id']}/comments',
        data: {
          'body': _commentController.text.trim(),
          'parent_id': _replyTo?['id'],
        },
      );
      if (!mounted || _owner != LocalDbService().activeUserId) return;
      _commentController.clear();
      setState(() => _replyTo = null);
      await _loadComments();
      if (mounted) await offerCrisisSupport(context, 'community', written);
    } catch (_) {
      if (mounted) {
        AppSnackbar.show(
          context,
          AppSnackbar.error(
            'Could not add your comment. Your draft is still here.',
          ),
        );
        await offerCrisisSupport(context, 'community', written);
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  final TextEditingController _commentController = TextEditingController();
  final FocusNode _commentFocusNode = FocusNode();
  Map<String, dynamic>? _replyTo;

  final List<Map<String, dynamic>> _comments = [
    {
      'username': 'mike',
      'isAnonymous': false,
      'timeAgo': '1h',
      'content': 'I\'m glad you shared this. Small wins are real wins.',
      'likes': 5,
      'isLiked': true,
    },
    {
      'username': '',
      'isAnonymous': true,
      'timeAgo': '45m',
      'content': 'This helped me today. Thank you.',
      'likes': 3,
      'isLiked': false,
    },
    {
      'username': 'jordan',
      'isAnonymous': false,
      'timeAgo': '30m',
      'content': 'Same. Thanks for saying it.',
      'likes': 1,
      'isLiked': false,
    },
  ];

  @override
  void initState() {
    super.initState();
    if (!DemoMode.instance.enabled) {
      _comments.clear();
      _loadComments();
    }
    if ((widget.post['comments'] as int? ?? 0) == 0) _comments.clear();
    final saved = CommunityLocalState.instance.thread(widget.post, _comments);
    _comments.clear();
    _comments.addAll(saved);
    CommunityLocalState.instance.addListener(_refreshThread);
  }

  void _refreshThread() {
    if (mounted) {
      setState(() {
        final thread = CommunityLocalState.instance.thread(
          widget.post,
          const [],
        );
        _comments.clear();
        _comments.addAll(thread);
      });
    }
  }

  @override
  void dispose() {
    _commentController.dispose();
    _commentFocusNode.dispose();
    CommunityLocalState.instance.removeListener(_refreshThread);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isAnonymous = widget.post['isAnonymous'] as bool? ?? false;
    final username = isAnonymous
        ? 'Anonymous'
        : (widget.post['username'] as String? ?? 'user');
    final timeAgo = widget.post['timeAgo'] as String? ?? 'Just now';
    final content = widget.post['content'] as String? ?? '';
    final likes = widget.post['likes'] as int? ?? 0;
    final isLiked = widget.post['isLiked'] as bool? ?? false;

    return Scaffold(
      backgroundColor: context.communityBackground,
      appBar: AppBar(
        title: Text(widget.commentsOnly ? 'Comments' : 'Post'),
        backgroundColor: context.communityBackground,
        elevation: 0,
        leading: BackButton(
          onPressed: () => context.canPop()
              ? context.pop()
              : context.go(AppRouter.communityHub),
        ),
        actions: [
          const SafetyHelpAction(),
          IconButton(
            icon: Icon(
              Icons.more_horiz,
              color: Theme.of(context).colorScheme.onSurface,
            ),
            onPressed: () async {
              final deleted = await PostActions.show(context, widget.post);
              if (!deleted || !context.mounted) return;
              context.canPop()
                  ? context.pop()
                  : context.go(AppRouter.communityHub);
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: pageGutter,
                  vertical: 16,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (!widget.commentsOnly) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: AppSurface.border(context),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Post Author
                            Row(
                              children: [
                                Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: isAnonymous
                                        ? context.communityBorder
                                        : Theme.of(context).colorScheme.primary
                                              .withValues(alpha: 0.14),
                                    shape: BoxShape.circle,
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    isAnonymous
                                        ? '?'
                                        : (username.isEmpty
                                              ? '?'
                                              : username.characters.first
                                                    .toUpperCase()),
                                    style: context.communityBody1.copyWith(
                                      color: isAnonymous
                                          ? context.communityMuted
                                          : Theme.of(
                                              context,
                                            ).colorScheme.primary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        isAnonymous
                                            ? 'Anonymous'
                                            : '@$username',
                                        style: context.communityBody1.copyWith(
                                          color: context.communityText,
                                          fontWeight: FontWeight.w600,
                                          fontStyle: isAnonymous
                                              ? FontStyle.italic
                                              : FontStyle.normal,
                                        ),
                                      ),
                                      Text(
                                        timeAgo,
                                        style: context.communityBody2.copyWith(
                                          color: context.communityMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 16),

                            if (widget.post['imageUrl']
                                case final String url) ...[
                              ClipRRect(
                                borderRadius: BorderRadius.circular(16),
                                child: Image.network(
                                  url,
                                  height: 280,
                                  width: double.infinity,
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, error, stack) => const Text(
                                    'Image unavailable. Reopen this post from a refreshed feed.',
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                            ],
                            // Body
                            Text(
                              content,
                              style: context.communityBody1.copyWith(
                                height: 1.5,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                            SizedBox(height: 12),

                            // Reactions
                            Wrap(
                              spacing: 12,
                              runSpacing: 8,
                              children: [
                                _buildReactionCard(
                                  icon: isLiked
                                      ? Icons.favorite
                                      : Icons.favorite_border,
                                  count: likes,
                                  color: isLiked
                                      ? Theme.of(context).colorScheme.error
                                      : context.communityMuted,
                                  onTap: () => CommunityLocalState.instance
                                      .toggleLike(widget.post),
                                ),
                                _buildReactionCard(
                                  icon: Icons.comment_outlined,
                                  count: _comments.length,
                                  color: context.communityMuted,
                                  onTap: () => Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) =>
                                          CommentsScreen(post: widget.post),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: 20),
                    ],
                    Text(
                      'Comments (${_comments.length})',
                      style: context.communityBody1.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: 12),

                    // Comments List
                    if (_comments.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: Text('No comments yet. Be the first.'),
                      ),
                    ...(widget.commentsOnly ? _comments : _comments.take(3))
                        .map(
                          (comment) => Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Column(
                              children: [
                                CommentCard(
                                  comment: comment,
                                  onReplyTap: () {
                                    setState(() => _replyTo = comment);
                                    _commentFocusNode.requestFocus();
                                    final username =
                                        comment['username'] as String?;
                                    if (username != null &&
                                        username.isNotEmpty) {
                                      _commentController.text = '@$username ';
                                    }
                                  },
                                  onAvatarTap: () {},
                                  onLongPress: () =>
                                      PostActions.show(context, comment),
                                ),
                                for (final reply
                                    in (comment['replies'] as List? ??
                                        const []))
                                  Padding(
                                    padding: const EdgeInsets.only(
                                      left: 24,
                                      top: 8,
                                    ),
                                    child: CommentCard(
                                      comment: Map<String, dynamic>.from(
                                        reply as Map,
                                      ),
                                      onReplyTap: () {
                                        setState(() => _replyTo = comment);
                                        _commentFocusNode.requestFocus();
                                      },
                                      onAvatarTap: () {},
                                      onLongPress: () {},
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                    if (!widget.commentsOnly)
                      TextButton(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => CommentsScreen(post: widget.post),
                          ),
                        ),
                        child: const Text('View all comments'),
                      ),
                  ],
                ),
              ),
            ),

            // Comment Input
            if (_replyTo != null)
              ListTile(
                dense: true,
                title: Text(
                  'Replying to ${_replyTo!['isAnonymous'] == true ? 'Anonymous' : _replyTo!['username']}',
                ),
                trailing: IconButton(
                  tooltip: 'Cancel reply',
                  onPressed: () => setState(() => _replyTo = null),
                  icon: const Icon(Icons.close),
                ),
              ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                border: Border(
                  top: BorderSide(
                    color: Theme.of(
                      context,
                    ).dividerColor.withValues(alpha: 0.5),
                  ),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: Theme.of(
                        context,
                      ).colorScheme.primary.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: _ownAvatar(context),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _commentController,
                      focusNode: _commentFocusNode,
                      decoration: InputDecoration(
                        hintText: 'Add a comment...',
                        hintStyle: context.communityBody1.copyWith(
                          color: context.communityMuted,
                        ),
                        border: InputBorder.none,
                        isDense: true,
                      ),
                    ),
                  ),
                  IconButton.filled(
                    icon: const Icon(Icons.arrow_upward),
                    onPressed: CommunityModerationState.instance.restricted
                        ? null
                        : () {
                            if (!DemoMode.instance.enabled) {
                              _sendComment();
                              return;
                            }
                            if (_commentController.text.trim().isNotEmpty) {
                              final thread = CommunityLocalState.instance
                                  .thread(widget.post, const []);
                              CommunityLocalState.instance.addComment(
                                widget.post,
                                thread,
                                _commentController.text,
                                parent: _replyTo,
                              );
                              setState(() {
                                _comments.clear();
                                _comments.addAll(thread);
                                _replyTo = null;
                              });
                              _commentController.clear();
                              FocusScope.of(context).unfocus();
                              AppSnackbar.show(
                                context,
                                AppSnackbar.fromLegacy(
                                  content: Text('Comment added.'),
                                ),
                              );
                            }
                          },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReactionCard({
    required IconData icon,
    required int count,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 20, color: color),
            SizedBox(width: 8),
            Text(
              count.toString(),
              style: context.communityBody2.copyWith(
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
