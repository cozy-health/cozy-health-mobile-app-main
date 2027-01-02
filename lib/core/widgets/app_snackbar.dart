import 'dart:async';
import 'package:flutter/material.dart';
import '../theme/app_surface.dart';
import '../theme/wellness_tokens.dart';
import 'package:go_router/go_router.dart';
import '../routing/app_router.dart';
import '../services/local_db_service.dart';
import '../utils/motion.dart';
import '../utils/haptics.dart';
import 'cozy_adaptive_layout.dart';

enum _NoticeKind { success, error, info, warning }

class AppSnackbar {
  static const _pendingMessage = 'Saved on this phone. It will sync later.';
  static OverlayEntry? _entry;
  static VoidCallback? _dismissCurrent;
  static void dismiss() => _dismissCurrent?.call();
  static SnackBar saved({required String type, required String id}) => _Notice(
    Text(
      LocalDbService().hasPending(type, id)
          ? AppSnackbar._pendingMessage
          : 'Saved',
    ),
    _NoticeKind.success,
    saved: true,
  );
  static final _failures = <String, int>{};
  static String friendly(String message) {
    if (RegExp(
      r'Exception|Socket|DioError|SQLSTATE|https?://|StackTrace|\bError:',
      caseSensitive: false,
    ).hasMatch(message)) {
      return "We couldn't complete that. Check your connection and try again.";
    }
    return message.replaceFirst(
      RegExp(r"^(Failed to|Unable to)", caseSensitive: false),
      "We couldn't",
    );
  }

  static SnackBar success(String message) =>
      _Notice(Text(message), _NoticeKind.success);
  static SnackBar error(String message, {VoidCallback? onRetry}) => _Notice(
    Text(friendly(message)),
    _NoticeKind.error,
    action: onRetry == null
        ? null
        : SnackBarAction(label: 'Try again', onPressed: onRetry),
  );
  static SnackBar info(String message) =>
      _Notice(Text(message), _NoticeKind.info);
  static SnackBar warning(String message) =>
      _Notice(Text(message), _NoticeKind.warning);

  // Retains existing action callbacks while bringing older surfaces into one style.
  static SnackBar fromLegacy({
    required Widget content,
    SnackBarAction? action,
    Duration? duration,
    Color? backgroundColor,
    SnackBarBehavior? behavior,
    double? elevation,
    EdgeInsetsGeometry? margin,
    EdgeInsetsGeometry? padding,
    ShapeBorder? shape,
    double? width,
    VoidCallback? onVisible,
    bool? showCloseIcon,
    Color? closeIconColor,
    double? actionOverflowThreshold,
    DismissDirection? dismissDirection,
    Clip? clipBehavior,
  }) {
    final text = content is Text ? content.data ?? '' : '';
    final isError = RegExp(
      r"couldn.t|unable|failed|error|can.t|could not",
      caseSensitive: false,
    ).hasMatch(text);
    final kind = isError
        ? _NoticeKind.error
        : RegExp(
            r'saved|sent|deleted|copied|updated|ready',
            caseSensitive: false,
          ).hasMatch(text)
        ? _NoticeKind.success
        : _NoticeKind.info;
    return _Notice(
      content is Text ? Text(friendly(text)) : content,
      kind,
      action: action,
    );
  }

  static void show(BuildContext context, SnackBar snack) {
    if (snack is! _Notice) {
      snack = fromLegacy(content: snack.content, action: snack.action);
    }
    final route =
        ModalRoute.of(context)?.settings.name ??
        context.widget.runtimeType.toString();
    var failures = _failures[route] ?? 0;
    if (snack is _Notice) {
      if (snack.kind == _NoticeKind.error) {
        failures++;
      } else if (snack.kind == _NoticeKind.success) {
        failures = 0;
        if (snack.saved) AppHaptics.success();
      }
      _failures[route] = failures;
      snack = _Notice(
        snack.message,
        snack.kind,
        saved:
            snack.saved ||
            (snack.kind == _NoticeKind.success &&
                snack.message is Text &&
                RegExp(
                  r'\bsaved\b',
                  caseSensitive: false,
                ).hasMatch((snack.message as Text).data ?? '')),
        action: snack.action,
        support: failures >= 3 && snack.kind == _NoticeKind.error
            ? () => context.push(AppRouter.helpSupport)
            : null,
      );
    }
    final overlay =
        AppRouter.navigatorKey.currentState?.overlay ??
        Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;
    _dismissCurrent?.call();
    final notice = snack;
    late final OverlayEntry entry;
    var removed = false;
    void dismiss() {
      if (removed) return;
      removed = true;
      if (overlay.mounted) entry.remove();
      if (_entry == entry) {
        _entry = null;
        _dismissCurrent = null;
      }
    }

    entry = OverlayEntry(
      builder: (_) => _TopNotice(snack: notice, onDismiss: dismiss),
    );
    _entry = entry;
    _dismissCurrent = dismiss;
    overlay.insert(entry);
  }
}

/// Safe overlay position for app notices, independent of the selected tab/keyboard.
class _TopNotice extends StatefulWidget {
  const _TopNotice({required this.snack, required this.onDismiss});
  final SnackBar snack;
  final VoidCallback onDismiss;
  @override
  State<_TopNotice> createState() => _TopNoticeState();
}

class _TopNoticeState extends State<_TopNotice> {
  Timer? _timer;
  bool _started = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _timer = Timer(const Duration(seconds: 3), widget.onDismiss);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = shouldReduceMotion(context);
    final saved = widget.snack is _Notice && (widget.snack as _Notice).saved;
    // Beside an upright fold or hinge, the notice stays on the first side.
    final fold = CozyDuoLayout.separatingFold(context);
    final right = fold == null || fold.width > fold.height
        ? 16.0
        : MediaQuery.sizeOf(context).width - fold.left + 16;
    return Positioned(
      top: 0,
      left: 16,
      right: right,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.only(top: 12),
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: reduced ? 1.0 : 0.0, end: 1.0),
            duration: reduced
                ? Duration.zero
                : const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            builder: (_, value, child) => Transform.translate(
              offset: Offset(0, -16 * (1 - value)),
              child: Opacity(opacity: value, child: child),
            ),
            child: Dismissible(
              key: ObjectKey(widget.snack),
              direction: DismissDirection.vertical,
              onDismissed: (_) => widget.onDismiss(),
              child: Semantics(
                liveRegion: true,
                child: Material(
                  key: Key(saved ? 'app-saved-notice' : 'app-top-notice'),
                  // One slim dark card for every notice, light or dark.
                  color: _card,
                  elevation: 8,
                  shape: AppSurface.shape(context, BorderRadius.circular(20)),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: 56,
                      maxHeight: MediaQuery.sizeOf(context).height * .6,
                    ),
                    child: SingleChildScrollView(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 56),
                        child: DefaultTextStyle(
                          style: Theme.of(context).textTheme.bodyMedium!
                              .copyWith(
                                color: Colors.white,
                                fontWeight: saved ? FontWeight.w600 : null,
                              ),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
                            child: Row(
                              children: [
                                Expanded(child: widget.snack.content),
                                if (widget.snack.action case final action?)
                                  TextButton(
                                    style: TextButton.styleFrom(
                                      foregroundColor: _link,
                                    ),
                                    onPressed: () {
                                      widget.onDismiss();
                                      action.onPressed();
                                    },
                                    child: Text(action.label),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

const _card = Color(0xFF232527);
const _link = Color(0xFF6FA8FF);

class _NoticeIcon extends StatelessWidget {
  const _NoticeIcon(this.icon, this.tint);
  final IconData icon;
  final Color tint;

  @override
  Widget build(BuildContext context) => Container(
    width: 34,
    height: 34,
    decoration: BoxDecoration(
      color: tint.withValues(alpha: .14),
      shape: BoxShape.circle,
    ),
    child: Icon(icon, color: tint, size: 20),
  );
}

class _Notice extends SnackBar {
  _Notice(
    this.message,
    this.kind, {
    this.saved = false,
    super.action,
    VoidCallback? support,
  }) : super(
         duration: const Duration(milliseconds: 3000),
         elevation: 3,
         behavior: SnackBarBehavior.floating,
         shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
         content: Builder(
           builder: (context) => TweenAnimationBuilder<double>(
             tween: Tween(begin: 0, end: 1),
             duration: motionDuration(
               context,
               const Duration(milliseconds: 150),
             ),
             curve: Curves.easeInOut,
             builder: (_, value, child) =>
                 Opacity(opacity: value, child: child),
             child: Row(
               children: [
                 _NoticeIcon(
                   switch (kind) {
                     _NoticeKind.success => Icons.check_rounded,
                     _NoticeKind.error => Icons.error_outline,
                     _NoticeKind.info => Icons.info_outline,
                     _NoticeKind.warning => Icons.warning_amber_rounded,
                   },
                   switch (kind) {
                     _NoticeKind.success =>
                       message is Text &&
                               message.data == AppSnackbar._pendingMessage
                           ? WellnessTokens.pendingTick
                           : WellnessTokens.savedTick,
                     _NoticeKind.error => const Color(0xFFFF7B72),
                     _NoticeKind.warning => const Color(0xFFFFB454),
                     _NoticeKind.info => _link,
                   },
                 ),
                 const SizedBox(width: 12),
                 Expanded(
                   child: Column(
                     crossAxisAlignment: CrossAxisAlignment.start,
                     mainAxisSize: MainAxisSize.min,
                     children: [
                       if (kind == _NoticeKind.error)
                         const Text(
                           "Let's try that again.",
                           style: TextStyle(fontWeight: FontWeight.w600),
                         ),
                       message,
                       if (support != null)
                         TextButton(
                           onPressed: support,
                           child: Text(
                             'Help & Support',
                             style: TextStyle(color: _link),
                           ),
                         ),
                     ],
                   ),
                 ),
               ],
             ),
           ),
         ),
       );
  final Widget message;
  final _NoticeKind kind;
  final bool saved;
}
