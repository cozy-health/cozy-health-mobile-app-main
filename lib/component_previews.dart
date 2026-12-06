import 'features/settings/presentation/widgets/package_purchase_options.dart';
import 'features/settings/data/store_package_option.dart';
import 'package:flutter/material.dart';
import 'package:flutter/widget_previews.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/app_button.dart';
import 'core/widgets/skeleton_loader.dart';
import 'core/widgets/startup_cover.dart';

Widget componentPreviewFrame(Widget child) => MaterialApp(
  theme: AppTheme.light,
  darkTheme: AppTheme.dark,
  home: Scaffold(
    body: SafeArea(
      child: Padding(padding: const EdgeInsets.all(24), child: child),
    ),
  ),
);

void previewAction() {}

@Preview(
  name: 'Primary action',
  group: 'Actions',
  size: Size(320, 160),
  wrapper: componentPreviewFrame,
)
@Preview(
  name: 'Primary action dark',
  group: 'Actions',
  brightness: Brightness.dark,
  size: Size(320, 160),
  wrapper: componentPreviewFrame,
)
@Preview(
  name: 'Primary action large text',
  group: 'Actions',
  textScaleFactor: 2,
  size: Size(320, 220),
  wrapper: componentPreviewFrame,
)
Widget primaryActionPreview() => const Center(
  child: AppButton(text: 'Save changes', onPressed: previewAction),
);

@Preview(
  name: 'Disabled action',
  group: 'Actions',
  size: Size(320, 160),
  wrapper: componentPreviewFrame,
)
Widget disabledActionPreview() =>
    const Center(child: AppButton(text: 'Save changes'));

@Preview(
  name: 'Pending action',
  group: 'Actions',
  size: Size(320, 160),
  wrapper: componentPreviewFrame,
)
Widget pendingActionPreview() =>
    const Center(child: AppButton(text: 'Save changes', isLoading: true));

@Preview(
  name: 'Secondary action',
  group: 'Actions',
  size: Size(320, 160),
  wrapper: componentPreviewFrame,
)
Widget secondaryActionPreview() => const Center(
  child: AppButton(text: 'Cancel', isOutlined: true, onPressed: previewAction),
);

@Preview(
  name: 'Content loading',
  group: 'Loading',
  size: Size(375, 667),
  wrapper: componentPreviewFrame,
)
Widget loadingPreview() => const ScreenSkeleton();

@Preview(
  name: 'Contextual actions',
  group: 'Actions',
  size: Size(320, 440),
  wrapper: componentPreviewFrame,
)
@Preview(
  name: 'Contextual actions dark, large text',
  group: 'Actions',
  brightness: Brightness.dark,
  textScaleFactor: 2,
  size: Size(320, 440),
  wrapper: componentPreviewFrame,
)
Widget contextualActionsPreview() => const SingleChildScrollView(
  child: Column(
    children: [
      AppButton(text: 'Save entry', onPressed: previewAction),
      AppButton(
        text: 'Record again',
        role: AppButtonRole.secondary,
        onPressed: previewAction,
      ),
      AppButton(
        text: 'Close',
        role: AppButtonRole.tertiary,
        onPressed: previewAction,
      ),
      AppButton(
        text: 'Discard entry',
        role: AppButtonRole.destructive,
        onPressed: previewAction,
      ),
    ],
  ),
);

@Preview(
  name: 'Launch icon',
  group: 'Startup',
  size: Size(375, 667),
  wrapper: componentPreviewFrame,
)
Widget launchPreview() => const Center(child: StartupIcon());

@Preview(
  name: 'Package pricing unavailable',
  group: 'Plans',
  size: Size(320, 280),
  wrapper: componentPreviewFrame,
)
@Preview(
  name: 'Package pricing unavailable dark',
  group: 'Plans',
  brightness: Brightness.dark,
  textScaleFactor: 2,
  size: Size(320, 380),
  wrapper: componentPreviewFrame,
)
Widget packagePricingPreview() => const SingleChildScrollView(
  child: PackagePurchaseOptions(
    tier: 'premium',
    interval: BillingInterval.yearly,
    options: [],
    enabled: false,
    busy: false,
    loading: false,
    studentEligible: false,
    onPurchase: previewPackagePurchase,
  ),
);
void previewPackagePurchase(StorePackageOption option) {}
