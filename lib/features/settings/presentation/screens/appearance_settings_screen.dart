import '../../../../core/theme/app_spacing.dart';
import 'package:cozy_health/core/theme/app_surface.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/services/local_db_service.dart';
import '../../data/profile_repository.dart';

class AppearanceSettingsScreen extends StatefulWidget {
  const AppearanceSettingsScreen({super.key});

  @override
  State<AppearanceSettingsScreen> createState() =>
      _AppearanceSettingsScreenState();
}

class _AppearanceSettingsScreenState extends State<AppearanceSettingsScreen> {
  String _selectedTheme = 'System';
  Color _selectedAccent = AppColors.primary;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  void _loadProfile() async {
    final profile = LocalDbService().getUserProfile();
    if (profile != null) {
      setState(() {
        final theme = profile.theme;
        final safeTheme = theme.isEmpty ? 'system' : theme;

        // Theme: Capitalize first letter
        _selectedTheme = safeTheme[0].toUpperCase() + safeTheme.substring(1);

        // Accent Color
        _selectedAccent = AppColors.resolveAccent(profile.accentColor);
      });
    }
  }

  void _updateTheme(String theme) {
    setState(() => _selectedTheme = theme);
    ProfileRepository().updateField('theme', theme.toLowerCase());
  }

  void _updateAccent(Color color) {
    setState(() => _selectedAccent = color);
    ProfileRepository().updateField('accentColor', color.toARGB32().toString());
  }

  final List<String> _themes = ['System', 'Light', 'Dark'];
  final List<Color> _accents = AppColors.brandPalette;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        leading: BackButton(onPressed: () => context.pop()),
        title: Text(
          'Appearance',
          style: AppTextStyles.heading2.copyWith(color: colorScheme.onSurface),
        ),
        centerTitle: false,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: pageGutter),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: 24),
              // Live Preview Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: colorScheme.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: AppSurface.border(context),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Preview',
                      style: Theme.of(context).textTheme.labelMedium,
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: _selectedAccent.withValues(
                            alpha: 0.2,
                          ),
                          child: Icon(Icons.check, color: _selectedAccent),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'How are you today?',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              Text(
                                'This is how the app will look.',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Container(
                      width: double.infinity,
                      height: 60,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: _selectedAccent,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Text(
                        'Sample button',
                        style: AppTextStyles.body1.copyWith(
                          color: _selectedAccent == AppColors.primary
                              ? Colors.white
                              : Colors.black,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 32),

              Text(
                'Theme',
                style: AppTextStyles.body1.copyWith(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: colorScheme.onSurface,
                ),
              ),
              SizedBox(height: 8),
              for (final theme in _themes)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Semantics(
                    selected: theme == _selectedTheme,
                    button: true,
                    label: '$theme theme',
                    child: Material(
                      color: theme == _selectedTheme
                          ? colorScheme.primary.withValues(alpha: .12)
                          : colorScheme.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                        side: BorderSide(
                          width: 2,
                          color: theme == _selectedTheme
                              ? colorScheme.primary
                              : colorScheme.outlineVariant,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: ListTile(
                        leading: Icon(
                          theme == 'Light'
                              ? Icons.light_mode_outlined
                              : theme == 'Dark'
                              ? Icons.dark_mode_outlined
                              : Icons.phone_android,
                          color: colorScheme.primary,
                        ),
                        title: Text(
                          theme == 'System' ? 'Same as phone' : theme,
                        ),
                        trailing: theme == _selectedTheme
                            ? Icon(Icons.check, color: colorScheme.primary)
                            : null,
                        onTap: () => _updateTheme(theme),
                      ),
                    ),
                  ),
                ),
              SizedBox(height: 32),

              Text(
                'Accent color',
                style: AppTextStyles.body1.copyWith(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: colorScheme.onSurface,
                ),
              ),
              SizedBox(height: 8),
              Wrap(
                spacing: 16,
                runSpacing: 16,
                children: _accents.map((color) {
                  final isSelected = color == _selectedAccent;
                  return Semantics(
                    selected: isSelected,
                    button: true,
                    label:
                        '${['Blue', 'Green', 'Orange', 'Yellow'][_accents.indexOf(color)]} accent color',
                    child: GestureDetector(
                      onTap: () => _updateAccent(color),
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: color,
                          border: isSelected
                              ? Border.all(
                                  color: colorScheme.onSurface,
                                  width: 2,
                                )
                              : null,
                        ),
                        child: isSelected
                            ? Icon(
                                Icons.check,
                                color: color == AppColors.primary
                                    ? Colors.white
                                    : Colors.black,
                              )
                            : null,
                      ),
                    ),
                  );
                }).toList(),
              ),
              SizedBox(height: 48),
            ],
          ),
        ),
      ),
    );
  }
}
