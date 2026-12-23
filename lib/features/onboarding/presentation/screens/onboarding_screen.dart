import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/services/onboarding_service.dart';
import '../../../../core/theme/cozy_colors.dart';
import '../../../../core/utils/motion.dart';
import '../../../../core/widgets/app_button.dart';
import '../../data/onboarding_data.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pages = PageController();
  int _page = 0;
  bool _saving = false;
  bool _continueFailed = false;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _next() {
    if (shouldReduceMotion(context)) {
      _pages.jumpToPage(_page + 1);
    } else {
      _pages.nextPage(
        duration: context.cozyColors.wellness.transition,
        curve: Curves.easeOutCubic,
      );
    }
  }

  Future<void> _continue() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _continueFailed = false;
    });
    try {
      await OnboardingService().markOnboardingComplete();
      if (mounted) context.go(AppRouter.welcome);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _continueFailed = true;
      });
    }
  }

  /// Art, page marker, then words. The art box has the same height on every
  /// page so the marker and title never jump between pages.
  Widget _slide(int index, double artHeight) {
    final theme = Theme.of(context);
    final w = context.cozyColors.wellness;
    final page = OnboardingData.pages[index];
    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(horizontal: w.page),
      child: Column(
        children: [
          SizedBox(
            height: artHeight,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 340),
                child: Image.asset(
                  page.asset,
                  width: double.infinity,
                  fit: BoxFit.contain,
                  excludeFromSemantics: true,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Semantics(
            label: 'Page ${index + 1} of ${OnboardingData.pages.length}',
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < OnboardingData.pages.length; i++) ...[
                  if (i > 0) const SizedBox(width: 6),
                  Flexible(
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 78),
                      height: 4,
                      decoration: BoxDecoration(
                        color: i == index
                            ? theme.colorScheme.primary
                            : theme.colorScheme.primary.withValues(
                                alpha: theme.brightness == Brightness.dark
                                    ? .4
                                    : .2,
                              ),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 36),
          Text(
            page.title,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleLarge?.copyWith(
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 320),
            child: Text(
              page.description,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge?.copyWith(height: 1.5),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final w = context.cozyColors.wellness;
    final theme = Theme.of(context);
    final last = _page == OnboardingData.pages.length - 1;
    return Scaffold(
      backgroundColor: w.canvas(
        theme.brightness,
        MediaQuery.highContrastOf(context),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: w.onboardingContentWidth),
            child: Column(
              children: [
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, space) => PageView.builder(
                      controller: _pages,
                      itemCount: OnboardingData.pages.length,
                      onPageChanged: (page) => setState(() => _page = page),
                      itemBuilder: (context, index) => _slide(
                        index,
                        (space.maxHeight * .66).clamp(80.0, 420.0),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(w.page, w.small, w.page, w.gap),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_continueFailed) ...[
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            "Couldn't continue. Try again.",
                            style: theme.textTheme.bodyMedium,
                            textAlign: TextAlign.center,
                          ),
                        ),
                        SizedBox(height: w.small),
                      ],
                      ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 60),
                        child: AppButton(
                          key: const ValueKey('onboarding-start'),
                          text: last ? 'Continue' : 'Next',
                          trailingIcon: last
                              ? null
                              : Icons.arrow_forward_rounded,
                          isLoading: _saving,
                          onPressed: _saving
                              ? null
                              : last
                              ? _continue
                              : _next,
                        ),
                      ),
                      const SizedBox(height: 6),
                      // Kept in place on the last page so the main button
                      // stays at the same height.
                      Visibility(
                        visible: !last,
                        maintainSize: true,
                        maintainAnimation: true,
                        maintainState: true,
                        child: TextButton(
                          key: const ValueKey('onboarding-skip'),
                          style: TextButton.styleFrom(
                            minimumSize: Size(w.touch, w.touch),
                            foregroundColor: theme.colorScheme.onSurface,
                          ),
                          onPressed: _saving ? null : _continue,
                          child: const Text('Skip'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
