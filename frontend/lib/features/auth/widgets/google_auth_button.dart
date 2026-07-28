import 'package:flutter/widgets.dart';
import 'package:google_sign_in/google_sign_in.dart';

// Web uses Google's officially-rendered button (programmatic signIn() is
// unsupported on web in google_sign_in v6); other platforms use a normal button
// that calls signIn() directly.
import 'google_auth_button_stub.dart'
    if (dart.library.js_interop) 'google_auth_button_web.dart' as impl;

/// A "Continue with Google" button appropriate for the current platform.
///
/// On web this is Google's own rendered button (the result is delivered via
/// [GoogleSignIn.onCurrentUserChanged], so [onFallbackPressed] is ignored).
/// On mobile/desktop it is a styled button that invokes [onFallbackPressed].
Widget googleAuthButton({
  required GoogleSignIn googleSignIn,
  required VoidCallback onFallbackPressed,
  required bool loading,
}) =>
    impl.googleAuthButton(
      googleSignIn: googleSignIn,
      onFallbackPressed: onFallbackPressed,
      loading: loading,
    );
