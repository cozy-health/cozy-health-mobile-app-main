import 'package:flutter/material.dart';
import '../../../../core/data/demo_mode.dart';
import '../../../../core/widgets/wellness_sheet.dart';

enum PostVisibility { public, followers, anonymous }

class VisibilitySheet extends StatelessWidget {
  const VisibilitySheet({
    super.key,
    required this.currentVisibility,
    required this.onSelect,
  });
  final PostVisibility currentVisibility;
  final ValueChanged<PostVisibility> onSelect;
  static void show(
    BuildContext context, {
    required PostVisibility currentVisibility,
    required ValueChanged<PostVisibility> onSelect,
  }) {
    showWellnessSheet<void>(
      context: context,
      builder: (_) => VisibilitySheet(
        currentVisibility: currentVisibility,
        onSelect: onSelect,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Widget option(
      String title,
      String subtitle,
      IconData icon,
      PostVisibility value,
    ) => WellnessSheetOption(
      key: ValueKey('visibility-${value.name}'),
      label: title,
      subtitle: subtitle,
      icon: icon,
      selected: currentVisibility == value,
      onPressed: () {
        onSelect(value);
        Navigator.pop(context);
      },
    );
    return WellnessSheet(
      title: 'Who is posting?',
      children: [
        option(
          'With your name',
          'Members can see this post with your name.',
          Icons.person_outline_rounded,
          PostVisibility.public,
        ),
        if (DemoMode.instance.enabled)
          option(
            'Followers only',
            'Demo visibility only.',
            Icons.group_outlined,
            PostVisibility.followers,
          ),
        option(
          'Anonymous',
          'Members see it without your name. Moderators can still identify you for safety.',
          Icons.shield_outlined,
          PostVisibility.anonymous,
        ),
      ],
    );
  }
}
