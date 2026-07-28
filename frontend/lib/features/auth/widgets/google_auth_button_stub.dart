import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Mobile/desktop: a normal button that triggers programmatic sign-in.
Widget googleAuthButton({
  required GoogleSignIn googleSignIn,
  required VoidCallback onFallbackPressed,
  required bool loading,
}) {
  return OutlinedButton.icon(
    onPressed: loading ? null : onFallbackPressed,
    icon: const Icon(Icons.g_mobiledata, size: 28),
    label: const Text('Continue with Google'),
  );
}
