import 'dart:async';
import 'package:flutter/material.dart';
import '../theme/app_surface.dart';
import '../theme/wellness_tokens.dart';
import 'package:go_router/go_router.dart';
import '../routing/app_router.dart';
import '../services/local_db_service.dart';
import '../utils/motion.dart';
import '../utils/haptics.dart';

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
        outline: AppSurface.shape(context, BorderRadius.circular(16)),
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
    final colors = Theme.of(context).colorScheme;
    final reduced = shouldReduceMotion(context);
    final saved = widget.snack is _Notice && (widget.snack as _Notice).saved;
    return Positioned(
      top: 0,
      left: 16,
      right: 16,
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
                  color: saved
                      ? WellnessTokens.savedSurface
                      : colors.inverseSurface,
                  elevation: 4,
                  shape: widget.snack.shape,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: 56,
                      maxHeight: MediaQuery.sizeOf(context).height * .6,
                    ),
                    child: SingleChildScrollView(
                      child: DefaultTextStyle(
                        style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                          color: saved ? Colors.white : colors.onInverseSurface,
                          fontWeight: saved ? FontWeight.w600 : null,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
                          child: Row(
                            children: [
                              Expanded(child: widget.snack.content),
                              if (widget.snack.action case final action?)
                                TextButton(
                                  style: TextButton.styleFrom(
                                    foregroundColor: saved
                                        ? Colors.white
                                        : colors.inversePrimary,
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
    );
  }
}

class _Notice extends SnackBar {
  _Notice(
    this.message,
    this.kind, {
    this.saved = false,
    super.action,
    VoidCallback? support,
    ShapeBorder? outline,
  }) : super(
         duration: const Duration(milliseconds: 3000),
         elevation: 3,
         behavior: SnackBarBehavior.floating,
         shape:
             outline ??
             RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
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
                 Icon(
                   switch (kind) {
                     _NoticeKind.success => Icons.check_rounded,
                     _NoticeKind.error => Icons.error_outline,
                     _NoticeKind.info => Icons.info_outline,
                     _NoticeKind.warning => Icons.warning_amber_rounded,
                   },
                   color: kind == _NoticeKind.success
                       ? (message is Text &&
                                 message.data == AppSnackbar._pendingMessage
                             ? WellnessTokens.pendingTick
                             : WellnessTokens.savedTick)
                       : Theme.of(context).colorScheme.onInverseSurface,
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
                             style: TextStyle(
                               color: Theme.of(
                                 context,
                               ).colorScheme.onInverseSurface,
                             ),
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
