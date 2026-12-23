import 'package:cozy_health/core/data/demo_mode.dart';
import 'package:cozy_health/core/theme/app_theme.dart';
import 'package:cozy_health/features/community/presentation/community_local_state.dart';
import 'package:cozy_health/features/community/presentation/widgets/post_actions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('removing a post leaves the comment with the same id', () {
    final state = CommunityLocalState();
    final post = <String, dynamic>{'id': 7, 'kind': 'posts'};
    final comment = <String, dynamic>{'id': 7, 'kind': 'comments'};
    state.posts.add(post);
    final thread = state.thread(post, [comment]);

    state.removeItem(post);

    expect(state.posts, isEmpty);
    expect(thread, hasLength(1));
  });

  test('removing a comment drops it from its thread and from replies', () {
    final state = CommunityLocalState();
    final post = <String, dynamic>{'id': 1, 'kind': 'posts'};
    state.posts.add(post);
    final thread = state.thread(post, [
      {'id': 2, 'kind': 'comments'},
      {
        'id': 3,
        'kind': 'comments',
        'replies': [
          {'id': 4, 'kind': 'comments'},
        ],
      },
    ]);

    state.removeItem({'id': 2, 'kind': 'comments'});
    state.removeItem({'id': 4, 'kind': 'comments'});

    expect(thread.map((c) => c['id']), [3]);
    expect(thread.single['replies'], isEmpty);
    expect(state.posts, hasLength(1));
  });

  testWidgets('the author can delete after confirming, and cannot report', (
    tester,
  ) async {
    DemoMode.instance.enabled = true;
    addTearDown(() => DemoMode.instance.enabled = false);
    final state = CommunityLocalState.instance..clearAccountState();
    final post = <String, dynamic>{
      'id': 'own-post',
      'isOwner': true,
      'isAnonymous': true,
      'content': 'Sample post',
    };
    state.posts.add(post);
    bool? deleted;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async =>
                  deleted = await PostActions.show(context, post),
              child: const Text('Options'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Options'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('post-report')), findsNothing);
    expect(find.byKey(const ValueKey('post-block')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('post-delete')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keep post'));
    await tester.pumpAndSettle();
    expect(state.posts, hasLength(1));
    expect(deleted, isFalse);

    await tester.tap(find.text('Options'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('post-delete')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete post').last);
    await tester.pumpAndSettle();
    expect(state.posts, isEmpty);
    expect(deleted, isTrue);
  });
}
