import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/wellness_sheet.dart';
import '../../../../core/widgets/wellness_panel.dart';
import '../../../../core/theme/cozy_colors.dart';
import '../community_local_state.dart';
import 'report_sheet.dart';
import '../../../../core/data/demo_mode.dart';
import '../../../../core/api/api_client.dart';
import '../../../../core/services/local_db_service.dart';

class PostActions {
  /// Returns true when the person deleted their own post or comment.
  static Future<bool> show(
    BuildContext context,
    Map<String, dynamic> post,
  ) async {
    final owner = LocalDbService().activeUserId;
    bool current() => context.mounted && owner == LocalDbService().activeUserId;
    final noun = post['kind'] == 'comments' ? 'comment' : 'post';
    // Anonymous posts carry no author id, so the server's flag is needed too.
    final isOwn =
        post['isOwner'] == true ||
        (owner != null && post['authorId']?.toString() == owner);
    final canBlock =
        post['isAnonymous'] != true &&
        !isOwn &&
        (DemoMode.instance.enabled || post['authorId'] != null);
    final choice = await showWellnessSheet<String>(
      context: context,
      builder: (context) => WellnessSheet(
        title: 'Post options',
        children: [
          const Text('Choose what you’d like to do with this post.'),
          SizedBox(height: context.cozyColors.wellness.gap),
          WellnessSheetOption(
            key: const ValueKey('post-copy'),
            icon: Icons.copy_rounded,
            label: 'Copy post',
            onPressed: () => Navigator.pop(context, 'copy'),
          ),
          if (isOwn)
            WellnessSheetOption(
              key: const ValueKey('post-delete'),
              icon: Icons.delete_outline_rounded,
              label: 'Delete $noun',
              destructive: true,
              onPressed: () => Navigator.pop(context, 'delete'),
            )
          else
            WellnessSheetOption(
              key: const ValueKey('post-report'),
              icon: Icons.shield_outlined,
              label: 'Report post',
              subtitle: 'Send a concern to the moderation team',
              onPressed: () => Navigator.pop(context, 'report'),
            ),
          if (canBlock)
            WellnessSheetOption(
              key: const ValueKey('post-block'),
              icon: Icons.person_off_outlined,
              label: 'Block member',
              subtitle: 'Review before hiding their posts',
              destructive: true,
              onPressed: () => Navigator.pop(context, 'block'),
            ),
          const SizedBox(height: 12),
          WellnessAction(
            label: 'Cancel',
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
    if (!context.mounted || !current() || choice == null) return false;
    if (choice == 'copy') {
      await Clipboard.setData(
        ClipboardData(text: post['content'] as String? ?? ''),
      );
      if (context.mounted && current()) {
        AppSnackbar.show(context, AppSnackbar.info('Post copied'));
      }
    } else if (choice == 'delete') {
      final confirmed = await confirmWellnessAction(
        context,
        title: 'Delete this $noun?',
        message: 'It will be removed from the community. You can’t undo this.',
        action: 'Delete $noun',
        cancel: 'Keep $noun',
      );
      if (!confirmed || !current()) return false;
      try {
        if (!DemoMode.instance.enabled) {
          await ApiClient().delete(
            '/community/${post['kind'] ?? 'posts'}/${post['id']}',
          );
        }
        if (!context.mounted || !current()) return false;
        CommunityLocalState.instance.removeItem(post);
        AppSnackbar.show(
          context,
          AppSnackbar.info(
            noun == 'comment' ? 'Comment removed' : 'Post removed',
          ),
        );
        return true;
      } catch (_) {
        if (context.mounted && current()) {
          AppSnackbar.show(
            context,
            AppSnackbar.error('Could not delete your $noun. Please retry.'),
          );
        }
      }
    } else if (choice == 'block') {
      final confirmed = await confirmWellnessAction(
        context,
        title: 'Block this member?',
        message:
            'Their posts will be hidden. You can unblock them in Settings.',
        action: 'Block member',
        cancel: 'Keep member unblocked',
      );
      if (!confirmed || !current()) return false;
      try {
        if (!DemoMode.instance.enabled) {
          await ApiClient().post('/community/users/${post['authorId']}/block');
        }
        if (!context.mounted || !current()) return false;
        CommunityLocalState.instance.blockUser(
          post['username'] as String? ?? '',
        );
        AppSnackbar.show(
          context,
          AppSnackbar.info(
            DemoMode.instance.enabled
                ? 'User hidden for this demo session'
                : 'User blocked',
          ),
        );
      } catch (_) {
        if (context.mounted && current()) {
          AppSnackbar.show(
            context,
            AppSnackbar.error('Could not block this person. Please retry.'),
          );
        }
      }
    } else if (choice == 'report') {
      ReportSheet.show(
        context,
        onReport: DemoMode.instance.enabled
            ? null
            : (reason, details) async {
                if (!current()) throw StateError('Account changed');
                final code =
                    {
                      'Harassment or hate speech': 'harassment',
                      'Encourages harm': 'safety',
                      'Spam or scam': 'spam',
                    }[reason] ??
                    'other';
                await ApiClient().post(
                  '/community/${post['kind'] ?? 'posts'}/${post['id']}/report',
                  data: {'reason': code, 'details': '$reason\n$details'},
                );
                if (!current()) throw StateError('Account changed');
              },
        onSubmit: () {
          if (!context.mounted || !current()) return;
          CommunityLocalState.instance.hidePost(post);
          if (DemoMode.instance.enabled) {
            AppSnackbar.show(
              context,
              AppSnackbar.info('Post hidden for this demo session'),
            );
          } else {
            unawaited(showReportReceived(context));
          }
        },
      );
    }
    return false;
  }
}
