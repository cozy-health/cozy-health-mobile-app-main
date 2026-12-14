import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// UIKit draws the symbol. The parent Flutter button owns taps and semantics.
class CozyToolbarSymbol extends StatelessWidget {
  const CozyToolbarSymbol({
    super.key,
    required this.name,
    required this.fallback,
  });

  final String name;
  final IconData fallback;

  @override
  Widget build(BuildContext context) {
    if (kIsWeb || !Platform.isIOS) return Icon(fallback);

    final theme = IconTheme.of(context);
    final size = theme.size ?? 24;
    final color = theme.color ?? Theme.of(context).colorScheme.onSurface;
    return SizedBox.square(
      dimension: size,
      child: IgnorePointer(
        child: ExcludeSemantics(
          child: UiKitView(
            key: ValueKey((name, color, size)),
            viewType: 'cozy_health/system_symbol',
            layoutDirection: Directionality.of(context),
            creationParams: {
              'name': name,
              'color': color.toARGB32(),
              'size': size,
            },
            creationParamsCodec: const StandardMessageCodec(),
          ),
        ),
      ),
    );
  }
}
