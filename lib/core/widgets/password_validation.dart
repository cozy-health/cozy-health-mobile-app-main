import 'package:flutter/material.dart';
import '../theme/app_text_styles.dart';

class PasswordValidation extends StatelessWidget {
  final String password;

  const PasswordValidation({super.key, required this.password});

  static final _upper = RegExp(r'[A-Z]');
  static final _lower = RegExp(r'[a-z]');
  static final _number = RegExp(r'[0-9]');
  static final _special = RegExp(r'[^A-Za-z0-9]');

  /// Matches the server rule for app accounts. The server also rejects
  /// common passwords, which is reported when the form is sent.
  static bool isStrong(String password) =>
      _rules(password).every((rule) => rule.$2);

  static List<(String, bool)> _rules(String password) => [
    ('8 characters or more', password.length >= 8),
    ('One capital letter', password.contains(_upper)),
    ('One small letter', password.contains(_lower)),
    ('One number', password.contains(_number)),
    ('One special character', password.contains(_special)),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (text, met) in _rules(password)) ...[
          _buildValidationItem(context, text, met),
          const SizedBox(height: 4),
        ],
      ],
    );
  }

  Widget _buildValidationItem(BuildContext context, String text, bool isValid) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: '$text: ${isValid ? 'met' : 'not met yet'}',
      excludeSemantics: true,
      child: Row(
        children: [
          Container(
            width: 16,
            height: 16,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isValid ? scheme.primary : Colors.transparent,
              border: isValid
                  ? null
                  : Border.all(color: scheme.onSurfaceVariant, width: 1.5),
            ),
            child: isValid
                ? Icon(Icons.check, size: 12, color: scheme.onPrimary)
                : null,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: AppTextStyles.body2.copyWith(
                fontSize: 13,
                letterSpacing: 0,
                height: 1.38,
                color: isValid ? scheme.onSurface : scheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
