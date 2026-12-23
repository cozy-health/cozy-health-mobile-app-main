import 'package:flutter/material.dart';

import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/blocking_layout.dart';
import '../../../../core/widgets/state_art.dart';
import '../../../../core/widgets/wellness_panel.dart';

/// Shown once after posting. Pops true when the person wants to see the post.
class PostResultScreen extends StatelessWidget {
  const PostResultScreen({super.key, required this.pending});
  final bool pending;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: BlockingLayout(
      art: pending ? const StateArt.sheet() : const StateArt.done(),
      title: pending ? 'Saved for review' : 'Your post was published',
      message: pending
          ? 'Posts with photos are checked before they appear.'
          : 'It is now in the community.',
      actions: [
        if (!pending) ...[
          AppButton(
            text: 'View post',
            onPressed: () => Navigator.pop(context, true),
          ),
          const SizedBox(height: 8),
        ],
        AppButton(
          text: 'Done',
          role: pending ? AppButtonRole.primary : AppButtonRole.tertiary,
          onPressed: () => Navigator.pop(context, false),
        ),
      ],
    ),
  );
}

/// The short version of the rules. Pops true once the person agrees. The full
/// published text stays one tap away, because that is what they agree to.
class PostRulesScreen extends StatelessWidget {
  const PostRulesScreen({
    super.key,
    required this.title,
    required this.content,
  });
  final String title, content;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Before you post')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'Our community guidelines',
              style: theme.textTheme.headlineSmall,
            ),
            const SizedBox(height: 16),
            for (final (rule, detail) in const [
              ('Be kind.', 'Assume good intent.'),
              ('Be honest.', 'Share what is real for you.'),
              ('Be safe.', 'Do not encourage harm.'),
              ('Be private.', "No screenshots. No one's personal details."),
              ('Be here.', 'No selling or recruiting.'),
            ])
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: WellnessPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(rule, style: theme.textTheme.titleSmall),
                      const SizedBox(height: 4),
                      Text(detail, style: theme.textTheme.bodySmall),
                    ],
                  ),
                ),
              ),
            TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => Scaffold(
                    appBar: AppBar(title: Text(title)),
                    body: SafeArea(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(20),
                        child: Text(content),
                      ),
                    ),
                  ),
                ),
              ),
              child: const Text('Read the full guidelines'),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        child: AppButton(
          text: 'Agree and post',
          onPressed: () => Navigator.pop(context, true),
        ),
      ),
    );
  }
}
