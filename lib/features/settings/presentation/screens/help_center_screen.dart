import '../../../../core/theme/app_spacing.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/app_pressable.dart';
import '../../../../core/theme/cozy_colors.dart';
import '../../../../core/widgets/wellness_panel.dart';

class FaqItem {
  const FaqItem(this.category, this.question, this.answer);
  final String category;
  final String question;
  final String answer;
}

const helpFaqs = <FaqItem>[
  FaqItem(
    'Getting started',
    'Where can I begin?',
    'Start with a mood check-in on Home. A few words are enough, and you can explore the other features at your own pace.',
  ),
  FaqItem(
    'Getting started',
    'Do I have to answer every onboarding question?',
    'You can skip the optional questions. Choose a check-in rhythm that feels comfortable; there is no perfect routine.',
  ),
  FaqItem(
    'Getting started',
    'What does the feature tour show?',
    'The optional tour introduces mood check-ins, the Journal action, your provider, and help resources. You can leave the tour whenever you like.',
  ),
  FaqItem(
    'Mood and journal',
    'How do I log my mood?',
    'Choose Log your mood on Home, select how you feel, and continue through the check-in. Save when you are ready.',
  ),
  FaqItem(
    'Mood and journal',
    'Can I come back to an unfinished check-in?',
    'A draft is saved as you move between check-in steps. Open check-in again on the same day and choose Resume, or Discard to start fresh.',
  ),
  FaqItem(
    'Mood and journal',
    'How do I write a journal entry?',
    'Choose Actions, then Open your journal, and start a new entry. You can write freely or use a prompt. Your entry does not need to be long.',
  ),
  FaqItem(
    'Mood and journal',
    'Why are my insights empty?',
    'Patterns need a little history. Log a few moods to begin; some cards need at least three check-ins. There is no need to rush.',
  ),
  FaqItem(
    'Mood and journal',
    'How can I share a journal entry with my provider?',
    'Save a written entry, open Entry actions, and choose Share with provider. Select a connected provider with journal sharing enabled, review the written copy, and confirm. Audio and later edits stay private. You can stop sharing a copy from your Provider conversation.',
  ),
  FaqItem(
    'Next of kin',
    'Where can I find help resources?',
    'Use the heart button to contact your saved next of kin. Review your help message, open Messages, and press Send there. Sending and delivery cannot be confirmed by Cozy Health.',
  ),
  FaqItem(
    'Next of kin',
    'What if someone is in immediate danger?',
    'Cozy is not an emergency service. If someone is in immediate danger, contact your local emergency services. Use the heart button to reach someone you trust.',
  ),
  FaqItem(
    'Next of kin',
    'What is a safety plan?',
    'A safety plan brings together warning signs, coping ideas, trusted contacts, and professional support. You can create one in help resources and review it with a qualified professional.',
  ),
  FaqItem(
    'Privacy and data',
    'How can I protect my journal on this device?',
    'Review the privacy and security settings and your device lock. Use a device you trust, especially if other people can unlock it.',
  ),
  FaqItem(
    'Privacy and data',
    'What happens to my entries without a connection?',
    'Entries are stored on your device, and supported changes are queued for sync. A connection is needed for server features. Keep the app installed while changes are waiting to upload.',
  ),
  FaqItem(
    'Privacy and data',
    'Where can I learn how my data is handled?',
    'Open the privacy policy from Settings to review data handling. Use Help & Support to report a concern, and avoid including private journal or chat content in your report.',
  ),
  FaqItem(
    'Account',
    'How do I sign in?',
    'Use the email and password for your account, or an available Google or Apple sign-in option. Biometric sign-in appears on supported devices with a saved session.',
  ),
  FaqItem(
    'Account',
    'What if I forget my password?',
    'Choose Forgot password on the sign-in screen and follow the reset steps. Check that the email address matches the one you used for your account.',
  ),
  FaqItem(
    'Account',
    'How do I delete my account?',
    'Open the account deletion option in Settings and read the confirmation carefully. The shared review demo account cannot be deleted.',
  ),
  FaqItem(
    'Community',
    'Do I have to share in Community?',
    'Sharing is optional. You can focus on your own check-ins and journal, and take part only when it feels right for you.',
  ),
  FaqItem(
    'Community',
    'What should I keep out of a public post?',
    'Keep names, contact details, addresses, and other identifying information out of public posts. Share only what you feel comfortable making public.',
  ),
  FaqItem(
    'Community',
    'What can I do if something feels uncomfortable?',
    'It is okay to step away. Use the available block or report controls, or send a problem report through Help & Support. If you feel unsafe, reach someone you trust.',
  ),
];

class HelpCenterScreen extends StatefulWidget {
  const HelpCenterScreen({super.key});
  @override
  State<HelpCenterScreen> createState() => _HelpCenterScreenState();
}

class _HelpCenterScreenState extends State<HelpCenterScreen> {
  final _search = TextEditingController();
  Widget _requestLink(String label, IconData icon, String route) =>
      AppPressable(
        label: label,
        onPressed: () => context.push(route),
        child: Container(
          constraints: BoxConstraints(
            minHeight: context.cozyColors.wellness.touch,
          ),
          padding: EdgeInsets.all(context.cozyColors.wellness.small),
          child: Row(
            children: [
              Icon(icon),
              SizedBox(width: context.cozyColors.wellness.small),
              Expanded(child: Text(label)),
            ],
          ),
        ),
      );
  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  String? _open = helpFaqs.first.category;

  Widget _card(Widget child) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Material(
      color: Theme.of(context).colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final query = _search.text.trim().toLowerCase();
    final items = helpFaqs
        .where(
          (item) =>
              '${item.question} ${item.answer}'.toLowerCase().contains(query),
        )
        .toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Help')),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: FilledButton(
            onPressed: () => context.push(AppRouter.reportProblem),
            child: const Text('Contact us'),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(pageGutter),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        children: [
          TextField(
            controller: _search,
            onChanged: (_) => setState(() {}),
            onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
            decoration: const InputDecoration(
              labelText: 'Search help',
              prefixIcon: Icon(Icons.search),
            ),
          ),
          const SizedBox(height: 24),
          if (items.isEmpty)
            EmptyState(
              title: 'No questions match your search.',
              primaryCtaLabel: 'Clear search',
              onPrimaryCta: () => setState(_search.clear),
            ),
          for (final category
              in items.map((item) => item.category).toSet()) ...[
            _card(
              ListTile(
                leading: Icon(
                  Icons.help_outline,
                  color: wellnessAccentInk(context),
                ),
                title: Text(category),
                trailing: Icon(
                  query.isNotEmpty || _open == category
                      ? Icons.expand_less
                      : Icons.chevron_right,
                ),
                onTap: () =>
                    setState(() => _open = _open == category ? null : category),
              ),
            ),
            if (query.isNotEmpty || _open == category)
              _card(
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    children: [
                      for (final item in items.where(
                        (item) => item.category == category,
                      ))
                        ExpansionTile(
                          key: ValueKey(item.question),
                          tilePadding: EdgeInsets.zero,
                          title: Text(
                            item.question,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(bottom: 16),
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  item.answer,
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
          ],
          const SizedBox(height: 24),
          Text('Still stuck?', style: Theme.of(context).textTheme.labelMedium),
          _requestLink(
            'My support conversations',
            Icons.forum_outlined,
            AppRouter.supportInbox,
          ),
          _requestLink(
            'Privacy requests',
            Icons.privacy_tip_outlined,
            AppRouter.privacyRequests,
          ),
        ],
      ),
    );
  }
}
