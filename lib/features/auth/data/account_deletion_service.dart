import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/response_data.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/services/local_db_service.dart';
import '../../../core/storage/token_storage.dart';
import 'auth_service.dart';
import 'google_auth_service.dart';

class AccountDeletionException implements Exception {
  const AccountDeletionException(this.message);
  final String message;
}

/// Deletes the signed-in account after the person proves it is theirs.
///
/// The proof is a second sign-in that is never saved on the phone, so a wrong
/// password or another Google account cannot switch or delete accounts.
class AccountDeletionService {
  AccountDeletionService({
    ApiClient? api,
    AuthService? auth,
    GoogleAuthService? google,
  }) : _api = api ?? ApiClient(),
       _auth = auth ?? AuthService(),
       _google = google ?? GoogleAuthService();

  final ApiClient _api;
  final AuthService _auth;
  final GoogleAuthService _google;

  Future<void> deleteWithPassword(String password) async {
    final owner = _owner();
    final email = await _email();
    await _delete(owner, ApiConstants.login, {
      'email': email,
      'password': password,
    }, 'That password was not accepted.');
  }

  /// Returns false when the person closes the Google window.
  Future<bool> deleteWithGoogle() async {
    final owner = _owner();
    final email = await _email();
    final outcome = await _google.signIn();
    if (outcome.result == GoogleSignInResult.cancelled) return false;
    final token = outcome.idToken;
    if (outcome.result != GoogleSignInResult.success || token == null) {
      throw AccountDeletionException(
        outcome.errorMessage ?? 'Google Sign-In failed. Please try again.',
      );
    }
    // Checked before calling the server, which would otherwise create a new
    // account for a Google address it has not seen.
    if (_emailIn(token) != email.toLowerCase()) {
      throw AccountDeletionException('Choose the Google account for $email.');
    }
    await _delete(owner, ApiConstants.googleLogin, {
      'id_token': token,
    }, 'Google could not confirm it is you.');
    return true;
  }

  String _owner() {
    final owner = LocalDbService.instance.activeUserId;
    if (owner == null || owner.startsWith('guest_')) {
      throw const AccountDeletionException('Sign in to delete your account.');
    }
    return owner;
  }

  Future<String> _email() async {
    try {
      final email = (await _auth.me())['email']?.toString().trim() ?? '';
      if (email.isNotEmpty) return email;
    } catch (_) {
      // Reported below; nothing has been deleted.
    }
    throw const AccountDeletionException(
      'Could not reach your account. Check your connection and try again.',
    );
  }

  String? _emailIn(String idToken) {
    try {
      final body = idToken.split('.')[1];
      final claims = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(body))),
      );
      return (claims as Map)['email']?.toString().toLowerCase();
    } catch (_) {
      return null;
    }
  }

  Future<void> _delete(
    String owner,
    String signInPath,
    Map<String, dynamic> credentials,
    String rejected,
  ) async {
    var token = TokenStorage().activeToken;
    try {
      // No device id: the server then keeps this phone's current session.
      final reply = responseMap(
        await _api.post(signInPath, withAuth: false, body: credentials),
      );
      final data = reply['data'] is Map ? reply['data'] as Map : reply;
      final user = data['user'];
      if (user is Map && user['id'] != null && '${user['id']}' != owner) {
        throw AccountDeletionException(rejected);
      }
      token = data['token']?.toString() ?? token;
    } on AccountDeletionException {
      rethrow;
    } catch (error) {
      debugPrint('Account confirmation failed: ${error.runtimeType}');
      throw AccountDeletionException(rejected);
    }
    if (token == null || LocalDbService.instance.activeUserId != owner) {
      throw const AccountDeletionException(
        'Your session changed. Sign in and try again.',
      );
    }
    try {
      await _api.delete(
        '/account',
        withAuth: false,
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
    } catch (error) {
      debugPrint('Account deletion failed: ${error.runtimeType}');
      throw const AccountDeletionException(
        'We could not confirm the deletion. Check your connection and try again.',
      );
    }
    // The account is gone now, so a cleanup problem must not read as a failure.
    try {
      await LocalDbService.instance.clearAllUserData();
    } catch (error) {
      debugPrint('Local cleanup failed: ${error.runtimeType}');
    } finally {
      await _auth.logout();
    }
  }
}
