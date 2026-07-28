import 'package:flutter/widgets.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:google_sign_in_web/web_only.dart' as web;

/// Web: Google's officially-rendered Sign-In button. Clicking it runs the GIS
/// flow; the signed-in account arrives via [GoogleSignIn.onCurrentUserChanged],
/// so [onFallbackPressed] is intentionally unused here.
Widget googleAuthButton({
  required GoogleSignIn googleSignIn,
  required VoidCallback onFallbackPressed,
  required bool loading,
}) {
  return Align(
    alignment: Alignment.center,
    child: web.renderButton(),
  );
}
