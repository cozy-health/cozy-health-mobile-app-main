import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// The app logo on a raised tile, for screens that stand in front of the app.
class LogoTile extends StatelessWidget {
  const LogoTile({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: 190,
      height: 190,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(48),
        boxShadow: [
          BoxShadow(
            color: colors.primary.withValues(alpha: .14),
            blurRadius: 40,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: SvgPicture.asset(
        'assets/svg/logo.svg',
        excludeFromSemantics: true,
      ),
    );
  }
}

/// One message in the middle, actions at the bottom. Scrolls when text is large.
class BlockingLayout extends StatelessWidget {
  const BlockingLayout({
    super.key,
    required this.title,
    this.message,
    this.art = const LogoTile(),
    this.children = const [],
    this.actions = const [],
  });

  final String title;
  final String? message;
  final Widget art;
  final List<Widget> children, actions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: box.maxHeight),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 8),
                  Column(
                    children: [
                      art,
                      const SizedBox(height: 24),
                      Text(
                        title,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontSize: 24,
                        ),
                      ),
                      if (message case final text?) ...[
                        const SizedBox(height: 10),
                        Text(
                          text,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                      ...children,
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: actions,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
