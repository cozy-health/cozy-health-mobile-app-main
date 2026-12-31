import '../../../../core/routing/app_router.dart';
import 'post_result_screen.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../crisis/presentation/widgets/crisis_check.dart';
import '../../../../core/widgets/safety_help_action.dart';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';
// TODO: wire to backend when endpoint exists
import 'package:cozy_health/core/widgets/app_snackbar.dart';
import 'package:flutter/material.dart';
import '../../../../core/services/local_db_service.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../community_theme.dart';
import '../widgets/visibility_sheet.dart';
import '../community_local_state.dart';
import '../../../../core/data/demo_mode.dart';
import '../../../../core/api/api_client.dart';
import '../../data/community_repository.dart';
import '../../data/community_moderation_state.dart';

class CreatePostScreen extends StatefulWidget {
  const CreatePostScreen({super.key, this.draft, this.topic});

  /// A first line and topic chosen from an empty Community screen.
  final String? draft, topic;

  @override
  State<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends State<CreatePostScreen> {
  final TextEditingController _textController = TextEditingController();
  PostVisibility _visibility = PostVisibility.public;
  String _selectedTopic = 'Topic (optional)';
  bool _isPublishing = false;
  Uint8List? _image;
  Future<void> _pickImage() async {
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1280,
        maxHeight: 1280,
        imageQuality: 85,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      if (bytes.length >= 5 * 1024 * 1024) {
        AppSnackbar.show(
          context,
          AppSnackbar.error('Choose an image smaller than 5 MB.'),
        );
        return;
      }
      setState(() => _image = bytes);
    } catch (_) {
      if (mounted) {
        AppSnackbar.show(
          context,
          AppSnackbar.error(
            'We could not open that image. Please try another photo.',
          ),
        );
      }
    }
  }

  final int _maxLength = 500;

  @override
  void initState() {
    super.initState();
    _textController.text = widget.draft ?? '';
    _selectedTopic = widget.topic ?? _selectedTopic;
    _textController.addListener(() {
      setState(() {});
    });
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  bool get _canPost {
    if (CommunityModerationState.instance.restricted) return false;
    final length = _textController.text.trim().length;
    return length > 0 && length <= _maxLength && !_isPublishing;
  }

  void _handlePost() async {
    if (!_canPost) return;
    final owner = LocalDbService().activeUserId;
    if (!DemoMode.instance.enabled && _visibility == PostVisibility.followers) {
      AppSnackbar.show(
        context,
        AppSnackbar.info(
          'Followers-only posting is not available. Choose Public or Anonymous.',
        ),
      );
      return;
    }
    setState(() => _isPublishing = true);
    try {
      if (DemoMode.instance.enabled) {
        CommunityLocalState.instance.publish(
          content: _textController.text.trim(),
          topic: _selectedTopic == 'Topic (optional)' ? '' : _selectedTopic,
          visibility: _visibility.name,
        );
      } else {
        final response = await ApiClient().get('/config', withAuth: false);
        final document =
            response.data['consent']?['documents']?['ugc_guidelines'];
        if (document is! Map ||
            document['published'] != true ||
            '${document['content'] ?? ''}'.trim().isEmpty) {
          throw StateError('Guidelines are not available');
        }
        if (!mounted || owner != LocalDbService().activeUserId) return;
        final yes = await Navigator.of(context).push<bool>(
          MaterialPageRoute(
            builder: (_) => PostRulesScreen(
              title: '${document['title']}',
              content: '${document['content']}',
            ),
          ),
        );
        if (yes != true || !mounted || owner != LocalDbService().activeUserId) {
          return;
        }
        final payload = <String, dynamic>{
          'body': _textController.text.trim(),
          'is_anonymous': _visibility == PostVisibility.anonymous,
          'mood': _selectedTopic == 'Topic (optional)' ? null : _selectedTopic,
          'guidelines_version': document['version'],
          'guidelines_accepted': _image == null ? true : '1',
          if (_image != null)
            'image': MultipartFile.fromBytes(
              _image!,
              filename: 'community.jpg',
            ),
        };
        if (_image != null) {
          payload['is_anonymous'] = _visibility == PostVisibility.anonymous
              ? '1'
              : '0';
        }
        final saved = await ApiClient().post(
          '/community/posts',
          data: _image == null ? payload : FormData.fromMap(payload),
        );
        if (!mounted || owner != LocalDbService().activeUserId) return;
        final post = CommunityRepository.post(saved.data['data'] as Map);
        CommunityLocalState.instance.ingestPost(post);
        if (!mounted) return;
        await offerCrisisSupport(context, 'community', _textController.text);
        if (!mounted) return;
        final view = await Navigator.of(context).push<bool>(
          MaterialPageRoute(
            builder: (_) => PostResultScreen(
              pending: saved.data['data']['status'] == 'pending',
            ),
          ),
        );
        if (!mounted) return;
        view == true
            ? context.pushReplacement(
                AppRouter.postDetail,
                extra: {'post': post},
              )
            : context.pop();
        return;
      }
      if (mounted) {
        await offerCrisisSupport(context, 'community', _textController.text);
      }
      if (mounted) context.pop();
    } catch (_) {
      if (mounted) {
        AppSnackbar.show(
          context,
          AppSnackbar.error(
            'Could not publish. Community or its approved guidelines may be unavailable. Your draft is still here.',
          ),
        );
        // Support matters even when the post could not be sent.
        await offerCrisisSupport(context, 'community', _textController.text);
      }
    } finally {
      if (mounted) setState(() => _isPublishing = false);
    }
  }

  String get _authorName {
    final name = LocalDbService.instance.getUserProfile()?.name.trim() ?? '';
    return name.isEmpty ? 'you' : name;
  }

  String get _authorInitial => _authorName.characters.first.toUpperCase();

  @override
  Widget build(BuildContext context) {
    final textLength = _textController.text.length;
    final isOverLimit = textLength >= _maxLength;
    final isWarning = textLength >= _maxLength - 200;

    return Scaffold(
      backgroundColor: context.communityBackground,
      appBar: AppBar(
        title: const Text('New post'),
        backgroundColor: context.communityBackground,
        elevation: 0,
        centerTitle: false,
        leading: Center(
          child: IconButton.outlined(
            tooltip: 'Back',
            onPressed: () => context.pop(),
            icon: const Icon(Icons.arrow_back),
          ),
        ),
        leadingWidth: 72,
        actions: const [SafetyHelpAction(), SizedBox(width: 8)],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            8,
            20,
            20 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 60),
            child: AppButton(
              text: 'Post',
              isLoading: _isPublishing,
              onPressed: _canPost ? _handlePost : null,
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: ListView(
          children: [
            // Author Row
            GestureDetector(
              onTap: () {
                VisibilitySheet.show(
                  context,
                  currentVisibility: _visibility,
                  onSelect: (v) {
                    setState(() {
                      _visibility = v;
                    });
                  },
                );
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: _visibility == PostVisibility.anonymous
                            ? context.communityBorder
                            : Theme.of(
                                context,
                              ).colorScheme.primary.withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        _visibility == PostVisibility.anonymous
                            ? '?'
                            : _authorInitial,
                        style: context.communityBody1.copyWith(
                          color: _visibility == PostVisibility.anonymous
                              ? context.communityMuted
                              : Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _visibility == PostVisibility.anonymous
                                ? 'Anonymous'
                                : '@$_authorName',
                            style: context.communityBody1.copyWith(
                              color: context.communityText,
                              fontWeight: FontWeight.w500,
                              fontStyle: _visibility == PostVisibility.anonymous
                                  ? FontStyle.italic
                                  : FontStyle.normal,
                            ),
                          ),
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  _visibility == PostVisibility.public
                                      ? 'Posting with your name'
                                      : _visibility == PostVisibility.followers
                                      ? 'Followers only'
                                      : 'Posting anonymously',
                                  style: context.communityBody2.copyWith(
                                    color: context.communityMuted,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                              SizedBox(width: 4),
                              Icon(
                                Icons.keyboard_arrow_down,
                                size: 16,
                                color: context.communityMuted,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
              child: TextField(
                controller: _textController,
                minLines: 8,
                maxLines: null,
                maxLength: _maxLength,
                buildCounter:
                    (
                      context, {
                      required currentLength,
                      required isFocused,
                      maxLength,
                    }) => null,
                decoration: InputDecoration(
                  hintText: "What's on your mind?",
                  filled: true,
                  fillColor: Theme.of(context).colorScheme.surface,
                  contentPadding: const EdgeInsets.all(16),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(20),
                    borderSide: BorderSide(
                      color: Theme.of(context).colorScheme.outlineVariant,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(20),
                    borderSide: BorderSide(
                      color: Theme.of(context).colorScheme.primary,
                      width: 2,
                    ),
                  ),
                ),
                style: context.communityBody1.copyWith(height: 1.5),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: Text(
                  '$textLength / $_maxLength',
                  style: context.communityBody2.copyWith(
                    color: isOverLimit
                        ? Theme.of(context).colorScheme.error
                        : isWarning
                        ? AppColors.warning
                        : context.communityMuted,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  IconButton.outlined(
                    tooltip: 'Topic (optional)',
                    isSelected: _selectedTopic != 'Topic (optional)',
                    icon: const Icon(Icons.sell_outlined),
                    onPressed: () async {
                      final topic = await Navigator.of(context).push<String>(
                        MaterialPageRoute(
                          builder: (_) =>
                              _PostCategoryScreen(selected: _selectedTopic),
                        ),
                      );
                      if (mounted && topic != null) {
                        setState(() => _selectedTopic = topic);
                      }
                    },
                  ),
                  const SizedBox(width: 8),
                  IconButton.outlined(
                    tooltip: _image == null ? 'Add image' : 'Change image',
                    icon: const Icon(Icons.image_outlined),
                    onPressed: _isPublishing ? null : _pickImage,
                  ),
                  if (_selectedTopic != 'Topic (optional)') ...[
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _selectedTopic,
                        style: context.communityBody2,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (_image != null)
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Image.memory(
                        _image!,
                        height: 200,
                        fit: BoxFit.contain,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Image posts are reviewed before they appear in the community.',
                    ),
                    TextButton(
                      onPressed: _isPublishing
                          ? null
                          : () => setState(() => _image = null),
                      child: const Text('Remove image'),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _PostCategoryScreen extends StatelessWidget {
  const _PostCategoryScreen({required this.selected});
  final String selected;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Choose a category')),
    body: SafeArea(
      child: GridView.builder(
        padding: const EdgeInsets.all(16),
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 200,
          mainAxisExtent: 110,
          mainAxisSpacing: 12,
          crossAxisSpacing: 20,
        ),
        itemCount: CommunityLocalState.topics.length,
        itemBuilder: (context, index) {
          final topic = CommunityLocalState.topics[index];
          final active = topic == selected;
          return Material(
            color: Theme.of(context).colorScheme.primary.withValues(alpha: .06),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
              side: BorderSide(
                color: active
                    ? Theme.of(context).colorScheme.primary
                    : context.communityBorder,
              ),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => Navigator.of(context).pop(topic),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [Text(topic, textAlign: TextAlign.center)],
                ),
              ),
            ),
          );
        },
      ),
    ),
  );
}
