import 'package:flutter/widgets.dart';
import '../../services/crisis_detector.dart';
import '../screens/crisis_screens.dart';

/// Offers support when something the person wrote mentions self-harm. Nothing
/// is blocked and nothing is reported.
Future<void> offerCrisisSupport(
  BuildContext context,
  String surface,
  String text,
) async {
  const detector = CrisisDetector();
  final signal = detector.analyze(text);
  if (!detector.canTrigger(surface, signal)) return;
  detector.markTriggered(surface);
  await showCrisisSupportOverlay(context, signal: signal);
}
