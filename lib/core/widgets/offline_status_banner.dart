import 'app_button.dart';
import 'wellness_panel.dart';
import 'package:flutter/material.dart';
import '../services/network_status.dart';

/// Connectivity is observed once by NetworkObserver; dismissal lasts this run.
class OfflineStatusBanner extends StatefulWidget {
  const OfflineStatusBanner({super.key, required this.onRetry});
  final VoidCallback onRetry;
  @override
  State<OfflineStatusBanner> createState() => _OfflineStatusBannerState();
}

class _OfflineStatusBannerState extends State<OfflineStatusBanner> {
  static bool _dismissed = false;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool?>(
    valueListenable: networkOffline,
    builder: (context, offline, _) {
      final visible = offline == true && !_dismissed;
      final reduceMotion = MediaQuery.disableAnimationsOf(context);
      return AnimatedSwitcher(
        duration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 200),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeOutCubic,
        transitionBuilder: (child, animation) => SizeTransition(
          sizeFactor: animation,
          child: SlideTransition(
            position: Tween(
              begin: const Offset(0, -.1),
              end: Offset.zero,
            ).animate(animation),
            child: FadeTransition(opacity: animation, child: child),
          ),
        ),
        child: !visible
            ? const SizedBox.shrink()
            : Padding(
                key: const ValueKey('home-offline'),
                padding: const EdgeInsets.only(bottom: 16),
                child: WellnessPanel(
                  tinted: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.cloud_off,
                            color: wellnessAccentInk(context),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'You are offline',
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                                Text(
                                  'Changes will sync when you reconnect.',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          Semantics(
                            label: 'Dismiss offline banner',
                            button: true,
                            child: IconButton(
                              tooltip: Overlay.maybeOf(context) == null
                                  ? null
                                  : 'Dismiss offline banner',
                              onPressed: () =>
                                  setState(() => _dismissed = true),
                              icon: const Icon(Icons.close),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      AppButton(
                        key: const ValueKey('offline-retry'),
                        text: 'Retry connection',
                        role: AppButtonRole.secondary,
                        onPressed: widget.onRetry,
                      ),
                    ],
                  ),
                ),
              ),
      );
    },
  );
}
