import 'dart:convert';

import 'package:cozy_health/features/auth/data/account_deletion_service.dart';
import 'package:cozy_health/core/services/local_db_service.dart';
import 'package:cozy_health/features/auth/data/google_auth_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/endpoint_fixture.dart';

class _Google extends GoogleAuthService {
  _Google(this.email);
  final String? email;

  @override
  Future<GoogleSignInOutcome> signIn() async {
    if (email == null) {
      return const GoogleSignInOutcome(GoogleSignInResult.cancelled);
    }
    final body = base64Url.encode(utf8.encode(jsonEncode({'email': email})));
    return GoogleSignInOutcome(
      GoogleSignInResult.success,
      idToken: 'a.$body.c',
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final fixture = EndpointFixture();
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await fixture.open();
  });
  setUp(fixture.reset);
  tearDownAll(fixture.close);

  test('a guest or signed-out person cannot send a deletion', () async {
    final service = AccountDeletionService(google: _Google('me@example.test'));
    await expectLater(
      service.deleteWithPassword('secret'),
      throwsA(isA<AccountDeletionException>()),
    );
    await expectLater(
      service.deleteWithGoogle(),
      throwsA(isA<AccountDeletionException>()),
    );
    expect(fixture.requests, isEmpty);
  });

  Map<String, dynamic> account(String id) => {
    'email': 'me@example.test',
    'token': 'fresh-token',
    'user': {'id': id},
  };

  Iterable<String> paths() => fixture.requests.map((uri) => uri.path);

  test('another Google address never reaches the server sign-in', () async {
    await LocalDbService.instance.activateAccount('7');
    fixture.body = account('7');
    await expectLater(
      AccountDeletionService(
        google: _Google('other@example.test'),
      ).deleteWithGoogle(),
      throwsA(isA<AccountDeletionException>()),
    );
    expect(paths().where((path) => path.endsWith('/auth/google')), isEmpty);
    expect(paths().where((path) => path.endsWith('/account')), isEmpty);
  });

  test('a sign-in for a different account deletes nothing', () async {
    await LocalDbService.instance.activateAccount('7');
    fixture.body = account('8');
    await expectLater(
      AccountDeletionService().deleteWithPassword('secret'),
      throwsA(isA<AccountDeletionException>()),
    );
    expect(paths().where((path) => path.endsWith('/account')), isEmpty);
  });

  test('closing the Google window deletes nothing', () async {
    await LocalDbService.instance.activateAccount('7');
    fixture.body = account('7');
    expect(
      await AccountDeletionService(google: _Google(null)).deleteWithGoogle(),
      isFalse,
    );
    expect(paths().where((path) => path.endsWith('/account')), isEmpty);
  });

  for (final google in [false, true]) {
    test(
      'the right person is deleted and signed out, google=$google',
      () async {
        await LocalDbService.instance.activateAccount('7');
        fixture.body = account('7');
        final service = AccountDeletionService(
          google: _Google('me@example.test'),
        );
        google
            ? await service.deleteWithGoogle()
            : await service.deleteWithPassword('secret');
        expect(
          paths().where((path) => path.endsWith('/account')),
          hasLength(1),
        );
        expect(LocalDbService.instance.activeUserId, isNot('7'));
      },
    );
  }
}
