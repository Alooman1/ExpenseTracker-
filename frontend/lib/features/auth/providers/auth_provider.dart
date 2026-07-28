import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../../../core/constants/api.dart';
import '../../../core/network/api_client.dart';
import '../../../core/storage/secure_storage.dart';
import '../../../models/user.dart';

class AuthProvider extends ChangeNotifier {
  final ApiClient _api = ApiClient();
  User? _user;
  bool _loading = false;
  String? _error;

  User? get user => _user;
  bool get loading => _loading;
  String? get error => _error;
  bool get isLoggedIn => _user != null;

  // On web the OAuth client id must be passed as `clientId`; on Android it must
  // be passed as `serverClientId` so Google returns an idToken (and passing
  // serverClientId on web is unsupported).
  late final GoogleSignIn _googleSignIn = GoogleSignIn(
    clientId: kIsWeb ? ApiConstants.googleServerClientId : null,
    serverClientId: kIsWeb ? null : ApiConstants.googleServerClientId,
    scopes: const ['email', 'profile'],
  );

  GoogleSignIn get googleSignIn => _googleSignIn;

  bool _googleListenerSet = false;

  /// On web, sign-in happens through Google's rendered button; the resulting
  /// account is delivered asynchronously via [GoogleSignIn.onCurrentUserChanged].
  /// Call this once (e.g. from the login screen) to wire that up.
  void ensureGoogleListener() {
    if (_googleListenerSet) return;
    _googleListenerSet = true;
    _googleSignIn.onCurrentUserChanged.listen((account) {
      if (account != null && !isLoggedIn) {
        _completeGoogleSignIn(account);
      }
    });
    // Restores an existing session / drives One Tap on web.
    _googleSignIn.signInSilently();
  }

  Future<bool> tryAutoLogin() async {
    if (!await SecureStorage.hasTokens()) return false;
    try {
      final data = await _api.get('/me');
      _user = User.fromJson(data);
      notifyListeners();
      return true;
    } catch (_) {
      await SecureStorage.clearTokens();
      return false;
    }
  }

  Future<bool> register(String name, String email, String password) async {
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final data = await _api.post('/auth/register', body: {
        'name': name,
        'email': email,
        'password': password,
      }, auth: false);

      await SecureStorage.saveTokens(
        data['tokens']['access_token'],
        data['tokens']['refresh_token'],
      );
      _user = User.fromJson(data['user']);
      _loading = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _error = e.message;
      _loading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _error = 'Something went wrong';
      _loading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> login(String email, String password) async {
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final data = await _api.post('/auth/login', body: {
        'email': email,
        'password': password,
      }, auth: false);

      await SecureStorage.saveTokens(
        data['tokens']['access_token'],
        data['tokens']['refresh_token'],
      );
      _user = User.fromJson(data['user']);
      _loading = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _error = e.message;
      _loading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _error = 'Something went wrong';
      _loading = false;
      notifyListeners();
      return false;
    }
  }

  /// Mobile/desktop Google sign-in (programmatic). On web the rendered button
  /// drives the flow instead — see [ensureGoogleListener].
  Future<bool> signInWithGoogle() async {
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      // Clear any stale cached session so we always get a fresh idToken.
      await _googleSignIn.signOut();
      final account = await _googleSignIn.signIn();
      if (account == null) {
        _loading = false;
        notifyListeners();
        return false;
      }
      return _completeGoogleSignIn(account);
    } catch (e) {
      _error = 'Google sign-in failed: $e';
      _loading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> _completeGoogleSignIn(GoogleSignInAccount account) async {
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final googleAuth = await account.authentication;
      final idToken = googleAuth.idToken;
      if (idToken == null) {
        _error = 'No Google idToken received. Check the OAuth client id.';
        _loading = false;
        notifyListeners();
        return false;
      }

      final data = await _api.post('/auth/google', body: {
        'id_token': idToken,
      }, auth: false);

      await SecureStorage.saveTokens(
        data['tokens']['access_token'],
        data['tokens']['refresh_token'],
      );
      _user = User.fromJson(data['user']);
      _loading = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _error = e.message;
      _loading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _error = 'Google sign-in failed: $e';
      _loading = false;
      notifyListeners();
      return false;
    }
  }

  /// Requests a password reset email for [email]. Always reports success-shaped
  /// behavior to avoid leaking which emails exist.
  Future<bool> requestPasswordReset(String email) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      await _api.post('/auth/forgot-password', body: {'email': email}, auth: false);
      _loading = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _error = e.message;
      _loading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _error = 'Something went wrong';
      _loading = false;
      notifyListeners();
      return false;
    }
  }

  /// Completes a reset with the emailed code; on success the user is signed in.
  Future<bool> resetPassword(String email, String code, String newPassword) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final data = await _api.post('/auth/reset-password', body: {
        'email': email,
        'code': code,
        'new_password': newPassword,
      }, auth: false);

      await SecureStorage.saveTokens(
        data['tokens']['access_token'],
        data['tokens']['refresh_token'],
      );
      _user = User.fromJson(data['user']);
      _loading = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _error = e.message;
      _loading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _error = 'Something went wrong';
      _loading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    try {
      await _googleSignIn.signOut();
    } catch (_) {}
    await SecureStorage.clearTokens();
    _user = null;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
