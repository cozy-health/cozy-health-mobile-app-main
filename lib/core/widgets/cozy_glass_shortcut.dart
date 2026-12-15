import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Native iPhone glass. The caller checks iOS 26 support before constructing it.
class CozyGlassShortcut extends StatefulWidget {
  const CozyGlassShortcut({
    super.key,
    required this.label,
    required this.symbol,
    required this.onPressed,
    required this.secondaryLabel,
    required this.onLongPress,
  });

  final String label;
  final String symbol;
  final VoidCallback onPressed;
  final String secondaryLabel;
  final VoidCallback onLongPress;

  @override
  State<CozyGlassShortcut> createState() => _CozyGlassShortcutState();
}

class _CozyGlassShortcutState extends State<CozyGlassShortcut> {
  MethodChannel? _channel;

  void _connect(int id) {
    if (!mounted) return;
    _channel?.setMethodCallHandler(null);
    _channel = MethodChannel('cozy_health/glass_shortcut/$id')
      ..setMethodCallHandler((call) async {
        if (!mounted) return;
        switch (call.method) {
          case 'activate':
            widget.onPressed();
          case 'secondary':
            widget.onLongPress();
        }
      });
  }

  @override
  void dispose() {
    _channel?.setMethodCallHandler(null);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox.square(
      dimension: 52,
      child: UiKitView(
        key: ValueKey(dark),
        viewType: 'cozy_health/glass_shortcut',
        onPlatformViewCreated: _connect,
        creationParams: {
          'label': widget.label,
          'symbol': widget.symbol,
          'secondaryLabel': widget.secondaryLabel,
          'dark': dark,
        },
        creationParamsCodec: const StandardMessageCodec(),
      ),
    );
  }
}
