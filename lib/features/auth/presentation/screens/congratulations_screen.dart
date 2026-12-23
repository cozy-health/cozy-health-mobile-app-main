import 'dart:async';
import '../../../../core/widgets/motion_widgets.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/theme/cozy_colors.dart';
import '../../../../core/widgets/app_pressable.dart';

/// A short tick between creating the account and the first screen. It moves on
/// by itself, and a tap moves on sooner.
class CongratulationsScreen extends StatefulWidget {
  const CongratulationsScreen({super.key});

  @override
  State<CongratulationsScreen> createState() => _CongratulationsScreenState();
}

class _CongratulationsScreenState extends State<CongratulationsScreen> {
  Timer? _advance;
  bool _gone = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Screen readers need time to read, so they wait for a tap instead.
    if (MediaQuery.accessibleNavigationOf(context)) {
      _advance?.cancel();
    } else {
      _advance ??= Timer(const Duration(milliseconds: 1800), _continue);
    }
  }

  void _continue() {
    if (_gone || !mounted) return;
    _gone = true;
    _advance?.cancel();
    context.go(AppRouter.home);
  }

  @override
  void dispose() {
    _advance?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final w = context.cozyColors.wellness;
    return Scaffold(
      backgroundColor: w.canvas(
        theme.brightness,
        MediaQuery.highContrastOf(context),
      ),
      body: SafeArea(
        child: AppPressable(
          key: const ValueKey('account-ready-continue'),
          label: 'Your account is ready. Continue',
          onPressed: _continue,
          child: SizedBox.expand(
            child: Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.all(w.section),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    PopIn(
                      child: SizedBox(
                        width: 160,
                        height: 130,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Positioned(
                              bottom: 0,
                              child: Container(
                                width: 108,
                                height: 14,
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.primary.withValues(
                                    alpha: .1,
                                  ),
                                  borderRadius: const BorderRadius.all(
                                    Radius.elliptical(54, 7),
                                  ),
                                ),
                              ),
                            ),
                            for (final (x, y, size) in const [
                              (8.0, 20.0, 10.0),
                              (132.0, 4.0, 14.0),
                              (144.0, 80.0, 8.0),
                            ])
                              Positioned(
                                left: x,
                                top: y,
                                child: CircleAvatar(
                                  radius: size / 2,
                                  backgroundColor: theme.colorScheme.primary
                                      .withValues(alpha: .25),
                                ),
                              ),
                            CircleAvatar(
                              radius: 48,
                              backgroundColor: theme.colorScheme.primary,
                              child: Icon(
                                Icons.check_rounded,
                                size: 52,
                                color: theme.colorScheme.onPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(height: w.section),
                    Text(
                      'Your account is ready',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontSize: 26,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
