import 'package:flutter/foundation.dart' show kIsWeb;

const bool _isLocal = String.fromEnvironment('ENV', defaultValue: 'prod') == 'local';

class ApiConstants {
  static final String baseUrl = kIsWeb
      ? '${Uri.base.origin}/api/v1'
      : _isLocal
          ? 'http://10.0.2.2:8080/api/v1'
          : 'https://expense.pratyushgupta.dev/api/v1';

  static const Duration timeout = Duration(seconds: 15);

  /// Google OAuth **Web** client ID. Public (ships inside the app anyway), used
  /// as `serverClientId` on Android so Google returns an idToken, and is the
  /// audience the backend's GOOGLE_CLIENT_ID validates against — keep both in sync.
  static const String googleServerClientId =
      '1090674983532-bkhkiv6j5cpi65ss9d5oiun1sqrot220.apps.googleusercontent.com';
}
