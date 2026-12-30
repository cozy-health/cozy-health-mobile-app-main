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
  static const _barGap = 14.0;
  static const _barHeight = 4.0;

  final _pages = PageController();
  // How far the current page is scrolled, so the bar stays with its content.
  final _scrolled = ValueNotifier<double>(0);
  int _page = 0;
  bool _saving = false;
  bool _continueFailed = false;

  @override
  void dispose() {
    _pages.dispose();
    _scrolled.dispose();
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
      padding: EdgeInsets.symmetric(horizontal: w.introInset),
      child: Column(
        children: [
          SizedBox(
            height: artHeight,
            child: Align(
              alignment: const Alignment(0, .3),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: w.introArt(theme.brightness == Brightness.dark),
                ),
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
          // Room for the page bar, which is drawn once above the pages.
          const SizedBox(height: _barGap + _barHeight),
          const SizedBox(height: 36),
          Text(
            page.title,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleLarge?.copyWith(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              letterSpacing: 0,
              height: 1.25,
              color: w.primaryText(context),
            ),
          ),
          const SizedBox(height: 12),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 320),
            child: Text(
              page.description,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge?.copyWith(
                fontSize: 16,
                letterSpacing: 0,
                height: 1.5,
                color: w.primaryText(context),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// One bar for all pages. The filled part follows the finger.
  Widget _pageBar() {
    final theme = Theme.of(context);
    final w = context.cozyColors.wellness;
    final count = OnboardingData.pages.length;
    final filled = theme.colorScheme.primary;
    final track = filled.withValues(
      alpha: theme.brightness == Brightness.dark ? .4 : .2,
    );
    BoxDecoration pill(Color color) => BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(_barHeight / 2),
    );
    return Semantics(
      label: 'Page ${_page + 1} of $count',
      child: LayoutBuilder(
        builder: (context, space) {
          final segment = ((space.maxWidth - w.introGap * (count - 1)) / count)
              .clamp(0.0, w.introSegment);
          return Center(
            child: SizedBox(
              width: segment * count + w.introGap * (count - 1),
              height: _barHeight,
              child: AnimatedBuilder(
                animation: _pages,
                builder: (context, _) {
                  final position =
                      _pages.hasClients && _pages.position.hasContentDimensions
                      ? _pages.page ?? _page.toDouble()
                      : _page.toDouble();
                  return Stack(
                    children: [
                      for (var i = 0; i < count; i++)
                        Positioned(
                          left: i * (segment + w.introGap),
                          width: segment,
                          height: _barHeight,
                          child: DecoratedBox(decoration: pill(track)),
                        ),
                      Positioned(
                        left:
                            position.clamp(0.0, count - 1.0) *
                            (segment + w.introGap),
                        width: segment,
                        height: _barHeight,
                        child: DecoratedBox(
                          key: const ValueKey('intro-page-bar'),
                          decoration: pill(filled),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          );
        },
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
                    builder: (context, space) {
                      final artHeight = (space.maxHeight * .68).clamp(
                        80.0,
                        452.0,
                      );
                      return Stack(
                        children: [
                          NotificationListener<ScrollNotification>(
                            onNotification: (note) {
                              if (note.metrics.axis == Axis.vertical) {
                                _scrolled.value = note.metrics.pixels;
                              }
                              return false;
                            },
                            child: PageView.builder(
                              controller: _pages,
                              itemCount: OnboardingData.pages.length,
                              onPageChanged: (page) {
                                _scrolled.value = 0;
                                setState(() => _page = page);
                              },
                              itemBuilder: (context, index) =>
                                  _slide(index, artHeight),
                            ),
                          ),
                          ValueListenableBuilder<double>(
                            valueListenable: _scrolled,
                            builder: (context, scrolled, child) => Positioned(
                              top: artHeight + _barGap - scrolled,
                              left: w.introInset,
                              right: w.introInset,
                              child: child!,
                            ),
                            child: IgnorePointer(child: _pageBar()),
                          ),
                        ],
                      );
                    },
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    w.introInset,
                    w.small,
                    w.introInset,
                    w.tight,
                  ),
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
