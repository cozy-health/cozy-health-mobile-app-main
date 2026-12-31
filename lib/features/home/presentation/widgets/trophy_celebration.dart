import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../../core/utils/motion.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/motion_widgets.dart';
import '../../../settings/data/wellness_progress.dart';

const _gold = Color(0xFFF5B82E);

const _cup =
    '<svg viewBox="0 0 120 120"><defs><linearGradient id="g" x1="0" y1="0" x2="1" y2="1">'
    '<stop offset="0" stop-color="#FFE08A"/><stop offset="0.55" stop-color="#F0AC14"/>'
    '<stop offset="1" stop-color="#C47F00"/></linearGradient></defs>'
    '<path d="M34 24H22c0 18 8 27 20 28M86 24h12c0 18-8 27-20 28" fill="none" stroke="#E29B0B" stroke-width="7" stroke-linecap="round"/>'
    '<path d="M32 16h56v30c0 18-12 31-28 31S32 64 32 46z" fill="url(#g)"/>'
    '<rect x="54" y="75" width="12" height="17" fill="#D9950A"/>'
    '<rect x="39" y="90" width="42" height="14" rx="5" fill="url(#g)"/>'
    '<path d="M60 29l5 10 11 1.5-8 8 2 11-10-5.5-10 5.5 2-11-8-8 11-1.5z" fill="#FFFFFF"/>'
    '</svg>';

/// What earning it meant, in place of the instruction for earning it.
const _praise = {
  'first_mood': 'You took a moment to notice how you feel.',
  'first_journal': 'You put your thoughts into words.',
};

/// The full-screen moment for a new trophy.
Future<void> showNewTrophy(
  BuildContext context, {
  required WellnessMilestone trophy,
  required VoidCallback onSeeTrophies,
  int earned = 1,
}) async {
  final see = await showGeneralDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close',
    transitionDuration: motionDuration(
      context,
      const Duration(milliseconds: 250),
    ),
    transitionBuilder: (_, animation, _, child) =>
        FadeTransition(opacity: animation, child: child),
    pageBuilder: (context, _, _) =>
        _TrophyScreen(trophy: trophy, earned: earned),
  );
  if (see == true) onSeeTrophies();
}

class _TrophyScreen extends StatelessWidget {
  const _TrophyScreen({required this.trophy, required this.earned});
  final WellnessMilestone trophy;
  final int earned;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final total = WellnessMilestone.catalog.length;
    final count = earned.clamp(1, total);
    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(
            child: IgnorePointer(child: CustomPaint(painter: _Confetti())),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, box) => SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: math.max(0, box.maxHeight - 40),
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const SizedBox(height: 32),
                              Center(
                                child: TrophyRise(
                                  child: SvgPicture.string(
                                    _cup,
                                    width: 190,
                                    height: 190,
                                    excludeFromSemantics: true,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 24),
                              Text(
                                'NEW TROPHY',
                                textAlign: TextAlign.center,
                                style: theme.textTheme.labelLarge?.copyWith(
                                  color: theme.brightness == Brightness.dark
                                      ? _gold
                                      : const Color(0xFF8A5A00),
                                  letterSpacing: 2,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                trophy.title,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.headlineMedium,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                _praise[trophy.id] ?? trophy.description,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodyLarge,
                              ),
                              const SizedBox(height: 26),
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.surface,
                                  border: Border.all(
                                    color: theme.colorScheme.outlineVariant,
                                  ),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Wrap(
                                      alignment: WrapAlignment.spaceBetween,
                                      children: [
                                        const Text('Your trophies'),
                                        Text('$count of $total'),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(4),
                                      child: LinearProgressIndicator(
                                        value: count / total,
                                        minHeight: 8,
                                        color: _gold,
                                        backgroundColor:
                                            theme.colorScheme.outlineVariant,
                                        semanticsLabel:
                                            '$count of $total trophies',
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          Padding(
                            padding: const EdgeInsets.only(top: 24),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                AppButton(
                                  text: 'See my trophies',
                                  onPressed: () =>
                                      Navigator.of(context).pop(true),
                                ),
                                const SizedBox(height: 4),
                                AppButton(
                                  text: 'Continue',
                                  role: AppButtonRole.tertiary,
                                  onPressed: () =>
                                      Navigator.of(context).pop(false),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A warm glow and still confetti in the top of the screen.
class _Confetti extends CustomPainter {
  const _Confetti();

  @override
  void paint(Canvas canvas, Size size) {
    final glow = Rect.fromCircle(
      center: Offset(size.width / 2, size.height * .26),
      radius: size.width * .9,
    );
    canvas.drawRect(
      glow,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0x40F5B82E), Color(0x00F5B82E)],
        ).createShader(glow),
    );
    const colors = [
      _gold,
      Color(0xFF6FA8FF),
      Color(0xFFFF7A45),
      Color(0xFF5FD39A),
    ];
    final random = math.Random(4);
    for (var i = 0; i < 34; i++) {
      canvas.save();
      canvas.translate(
        16 + random.nextDouble() * (size.width - 32),
        size.height * (.05 + random.nextDouble() * .3),
      );
      canvas.rotate(random.nextDouble() * math.pi);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(0, 0, 6 + random.nextInt(4).toDouble(), 11),
          const Radius.circular(2),
        ),
        Paint()..color = colors[i % colors.length],
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_Confetti oldDelegate) => false;
}
