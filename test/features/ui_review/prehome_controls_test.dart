import 'package:cozy_health/core/widgets/app_pressable.dart';
import 'package:cozy_health/core/widgets/password_validation.dart';
import 'package:cozy_health/features/personalization/presentation/screens/personalization_screen.dart';
import 'package:cozy_health/features/auth/presentation/screens/congratulations_screen.dart';
import 'package:cozy_health/core/api/api_client.dart';
import '../../audit/auth_reset_audit_test.dart' show AuditTransport;
import 'dart:io';
import 'package:cozy_health/utils/screen_util.dart';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cozy_health/core/theme/app_theme.dart';
import 'package:cozy_health/core/widgets/apple_sign_in_button.dart';
import 'package:cozy_health/core/widgets/google_sign_in_button.dart';
import 'package:cozy_health/features/auth/presentation/widgets/auth_ui.dart';
import 'package:cozy_health/features/auth/presentation/screens/create_account_screen.dart';
import 'package:cozy_health/features/auth/presentation/screens/login_screen.dart';
import 'package:cozy_health/features/auth/presentation/screens/welcome_screen.dart';
import 'package:cozy_health/features/auth/presentation/screens/forgot_password_screen.dart';
import '../../support/local_fonts.dart';

void main() {
  setUpAll(
    () => installLocalTestFonts(
      visualFontPath: 'test/golden_assets/Outfit.ttf',
      useRealFonts: true,
    ),
  );
  tearDownAll(resetLocalTestFonts);
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
  });
  Future<void> mount(
    WidgetTester tester,
    Widget child, {
    bool dark = false,
    bool large = false,
    bool keyboard = false,
    Size? viewport,
    bool landscape = false,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize =
        viewport ?? (landscape ? const Size(667, 375) : const Size(320, 812));
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: large
            ? AppTheme.highContrast(dark ? AppTheme.dark : AppTheme.light)
            : dark
            ? AppTheme.dark
            : AppTheme.light,
        builder: (context, child) {
          ScreenUtil.init(context);
          return RepaintBoundary(
            key: const ValueKey('prehome-capture'),
            child: MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(large ? 2 : 1),
                highContrast: large,
                disableAnimations: true,
                viewInsets: EdgeInsets.only(bottom: keyboard ? 280 : 0),
              ),
              child: child!,
            ),
          );
        },
        home: child,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  }

  for (final size in const [
    Size(360, 640),
    Size(390, 844),
    Size(430, 932),
    Size(768, 1024),
    Size(1024, 768),
  ]) {
    testWidgets('Forms scroll above keyboard at 200% $size', (tester) async {
      for (final screen in const [
        CreateAccountScreen(),
        LoginScreen(),
        ForgotPasswordScreen(),
      ]) {
        await mount(
          tester,
          screen,
          viewport: size,
          keyboard: true,
          large: true,
        );
        await tester.pumpAndSettle();
        for (final item in [
          ...find.byType(TextField).evaluate(),
          ...find.byType(AuthPrimaryButton).evaluate(),
          ...find.byType(AuthFooterLink).evaluate(),
        ]) {
          await Scrollable.ensureVisible(item, alignment: .5);
          await tester.pumpAndSettle();
          final rect = tester.getRect(find.byWidget(item.widget));
          expect(rect.top, greaterThanOrEqualTo(-.1));
          expect(rect.bottom, lessThanOrEqualTo(size.height - 280 + .1));
          expect(tester.takeException(), isNull);
        }
      }
    });
  }

  Future<void> snap(WidgetTester tester, String name) async {
    if (!const bool.fromEnvironment('PREHOME_CAPTURE')) return;
    final imageContext = tester.element(
      find.byKey(const ValueKey('prehome-capture')),
    );
    final images = tester
        .widgetList<Image>(find.byType(Image))
        .map((image) => image.image)
        .toSet();
    await tester.runAsync(() async {
      for (final provider in images) {
        await precacheImage(provider, imageContext);
      }
    });
    await tester.pump();
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(const ValueKey('prehome-capture')),
    );
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 1);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      final folder = Directory('../output/prehome-captures');
      await folder.create(recursive: true);
      await File(
        '${folder.path}/$name.png',
      ).writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
    });
  }

  for (final mode in [
    'light',
    'dark',
    'large-light',
    'large-dark',
    'keyboard',
    'landscape',
  ]) {
    for (final entry in <String, Widget>{
      'welcome': const WelcomeScreen(),
      'login': const LoginScreen(),
      'registration': const CreateAccountScreen(),
      'reset': const ForgotPasswordScreen(),
      'personalization': const PersonalizationScreen(),
      'congratulations': const CongratulationsScreen(),
    }.entries) {
      testWidgets('${entry.key} layout $mode', (tester) async {
        await mount(
          tester,
          entry.value,
          dark: mode.contains('dark'),
          large: mode.startsWith('large'),
          keyboard: mode == 'keyboard',
          landscape: mode == 'landscape',
        );
        await snap(tester, '${entry.key}-$mode');
        if (entry.key == 'login' || entry.key == 'registration') {
          expect(find.byType(AppleSignInButton), findsNothing);
          final google = find.descendant(
            of: find.byType(GoogleSignInButton),
            matching: find.byType(OutlinedButton),
          );
          expect(find.text('Continue with Google'), findsOneWidget);
          expect(tester.widget<OutlinedButton>(google).onPressed, isNotNull);
          final key = entry.key == 'login'
              ? 'auth-stay-logged-in'
              : 'auth-terms-consent';
          final row = find.byKey(ValueKey(key));
          await tester.ensureVisible(row);
          await tester.pumpAndSettle();
          final before = tester.widget<AuthSelectionRow>(row).value;
          await tester.tap(
            entry.key == 'login'
                ? find.text(tester.widget<AuthSelectionRow>(row).label)
                : find.descendant(of: row, matching: find.byType(AppPressable)),
          );
          await tester.pumpAndSettle();
          expect(tester.widget<AuthSelectionRow>(row).value, !before);
          expect(tester.getSize(row).height, greaterThanOrEqualTo(48));
          await snap(tester, '${entry.key}-$mode-selection');
        }
        expect(tester.takeException(), isNull);
      });
    }
  }
  testWidgets(
    'email input configuration and password visibility are explicit',
    (tester) async {
      final email = TextEditingController();
      final password = TextEditingController();
      addTearDown(email.dispose);
      addTearDown(password.dispose);
      await mount(
        tester,
        Scaffold(
          body: ListView(
            children: [
              AuthTextField(
                label: 'Email',
                controller: email,
                keyboardType: TextInputType.emailAddress,
              ),
              AuthTextField(
                label: 'Password',
                controller: password,
                obscure: true,
                textInputAction: TextInputAction.done,
              ),
            ],
          ),
        ),
      );
      final fields = tester
          .widgetList<TextField>(find.byType(TextField))
          .toList();
      expect(fields.first.autocorrect, false);
      expect(fields.first.enableSuggestions, false);
      expect(fields.first.textInputAction, TextInputAction.next);
      expect(fields.last.obscureText, true);
      await tester.tap(find.byTooltip('Show password'));
      await tester.pumpAndSettle();
      expect(
        tester.widgetList<TextField>(find.byType(TextField)).last.obscureText,
        false,
      );
      expect(find.byTooltip('Hide password'), findsOneWidget);
    },
  );

  testWidgets(
    'rejected reset code can be replaced without losing the new password',
    (tester) async {
      final api = ApiClient();
      final previous = api.transportForTesting;
      final transport = AuditTransport();
      api.transportForTesting = transport;
      addTearDown(() => api.transportForTesting = previous);
      await mount(
        tester,
        const ForgotPasswordScreen(),
        dark: true,
        large: true,
      );

      Future<void> tap(String label) async {
        final action = find.text(label);
        await tester.ensureVisible(action);
        await tester.tap(action);
        await tester.pumpAndSettle();
      }

      final fields = find.byType(EditableText);
      await tester.enterText(fields.first, 'audit@example.test');
      await tap('Send code');
      await tester.enterText(fields.first, '123456');
      await tap('Continue');
      await tester.enterText(fields.first, 'SyntheticPass9!');
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(PasswordValidation),
          matching: find.byIcon(Icons.check),
        ),
        findsNWidgets(5),
      );
      await tester.enterText(fields.last, 'SyntheticPass9!');

      transport.status = 400;
      await tap('Reset password');
      expect(
        find.text(
          'That code is invalid or expired. Enter it again or request a new one.',
        ),
        findsOneWidget,
      );
      expect(find.text('Reset password'), findsNothing);
      expect(
        tester.widget<EditableText>(fields.first).controller.text,
        isEmpty,
      );

      transport.status = 200;
      await tap('Resend code');
      await tester.enterText(fields.first, '654321');
      await tap('Continue');
      expect(
        tester.widget<EditableText>(fields.first).controller.text,
        'SyntheticPass9!',
      );
      await tap('Reset password');
      expect(find.text('Password updated'), findsOneWidget);
      expect(
        transport.paths.where((path) => path == '/auth/forgot-password'),
        hasLength(2),
      );
      expect(
        transport.paths.where((path) => path == '/auth/reset-password'),
        hasLength(2),
      );
    },
  );

  for (final mode in ['light', 'large-dark', 'keyboard', 'landscape']) {
    testWidgets('reset code and success remain reachable $mode', (
      tester,
    ) async {
      final api = ApiClient();
      final previous = api.transportForTesting;
      api.transportForTesting = AuditTransport();
      addTearDown(() => api.transportForTesting = previous);
      await mount(
        tester,
        const ForgotPasswordScreen(),
        dark: mode.contains('dark'),
        large: mode.startsWith('large'),
        keyboard: mode == 'keyboard',
        landscape: mode == 'landscape',
      );
      await tester.enterText(
        find.byType(EditableText).first,
        'audit@example.test',
      );
      await tester.ensureVisible(find.text('Send code'));
      await tester.tap(find.text('Send code'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await snap(tester, 'reset-code-$mode');
      await tester.enterText(find.byType(EditableText).first, '123456');
      await tester.ensureVisible(find.text('Continue'));
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(find.text('Code verified'), findsNothing);
      final fields = find.byType(EditableText);
      await tester.enterText(fields.first, 'SyntheticPass9!');
      await tester.enterText(fields.last, 'SyntheticPass9!');
      await tester.ensureVisible(find.text('Reset password'));
      await snap(tester, 'reset-new-password-$mode');
      await tester.tap(find.text('Reset password'));
      await tester.pumpAndSettle();
      expect(find.text('Password updated'), findsOneWidget);
      await tester.ensureVisible(find.text('Back to log in'));
      expect(find.text('Back to log in').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
      await snap(tester, 'reset-success-$mode');
    });
  }
}
