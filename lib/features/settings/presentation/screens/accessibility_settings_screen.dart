import '../../../../core/widgets/wellness_panel.dart';
import '../../../../core/widgets/wellness_sheet.dart';
import '../../../../core/theme/app_spacing.dart';
import 'package:cozy_health/core/widgets/app_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/services/local_db_service.dart';
import '../../data/profile_repository.dart';

class AccessibilitySettingsScreen extends StatefulWidget {
  const AccessibilitySettingsScreen({super.key});

  @override
  State<AccessibilitySettingsScreen> createState() =>
      _AccessibilitySettingsScreenState();
}

class _AccessibilitySettingsScreenState
    extends State<AccessibilitySettingsScreen> {
  double _textSize = 1.0;
  bool _reduceMotion = false;
  bool _highContrast = false;
  bool _haptics = true;

  @override
  void initState() {
    super.initState();
    final profile = LocalDbService().getUserProfile();
    if (profile != null) {
      _textSize = profile.textSize;
      _reduceMotion = profile.reduceMotion;
      _highContrast = profile.highContrast;
      _haptics = profile.hapticsEnabled;
    }
  }

  void _updateTextSize(double value) {
    setState(() => _textSize = value);
    ProfileRepository().updateField('textSize', value);
  }

  void _updateReduceMotion(bool value) {
    setState(() => _reduceMotion = value);
    ProfileRepository().updateField('reduceMotion', value);
  }

  void _updateHighContrast(bool value) {
    setState(() => _highContrast = value);
    ProfileRepository().updateField('highContrast', value);
  }

  void _updateHaptics(bool value) {
    setState(() => _haptics = value);
    ProfileRepository().updateField('hapticsEnabled', value);
  }

  void _testScreenReader() {
    AppSnackbar.show(
      context,
      AppSnackbar.fromLegacy(
        content: Semantics(
          label: 'This is a test announcement for screen readers',
          child: Text('Screen reader test played'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    Widget heading(String title) => Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 8),
      child: Text(title, style: text.labelLarge),
    );
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: () => context.pop()),
        title: const Text('Accessibility'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(pageGutter, 0, pageGutter, 48),
          children: [
            heading('Display'),
            WellnessPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Text size', style: text.titleSmall),
                  Slider(
                    value: _textSize,
                    min: 0.8,
                    max: 1.5,
                    divisions: 5,
                    onChanged: _updateTextSize,
                    semanticFormatterCallback: (value) =>
                        '${(value * 100).round()}% text size',
                  ),
                  Text('This is how text will look.', style: text.bodyMedium),
                ],
              ),
            ),
            _ToggleCard(
              label: 'High contrast',
              value: _highContrast,
              onChanged: _updateHighContrast,
            ),
            heading('Movement and touch'),
            _ToggleCard(
              label: 'Reduce motion',
              description: 'Fewer animations',
              value: _reduceMotion,
              onChanged: _updateReduceMotion,
              first: true,
            ),
            _ToggleCard(
              label: 'Vibration feedback',
              value: _haptics,
              onChanged: _updateHaptics,
            ),
            heading('Screen reader'),
            WellnessSheetOption(
              label: 'Test screen reader',
              onPressed: _testScreenReader,
            ),
          ],
        ),
      ),
    );
  }
}

class _ToggleCard extends StatelessWidget {
  const _ToggleCard({
    required this.label,
    required this.value,
    required this.onChanged,
    this.description,
    this.first = false,
  });
  final String label;
  final String? description;
  final bool value, first;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(top: first ? 0 : 12),
    child: Material(
      color: Theme.of(context).colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: SwitchListTile.adaptive(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
        title: Text(label, style: Theme.of(context).textTheme.titleSmall),
        subtitle: description == null ? null : Text(description!),
        value: value,
        onChanged: onChanged,
      ),
    ),
  );
}
