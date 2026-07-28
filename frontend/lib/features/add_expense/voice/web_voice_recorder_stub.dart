import 'dart:typed_data';

/// No-op recorder for non-web platforms (mobile uses speech_to_text directly).
class WebVoiceRecorder {
  bool get supported => false;

  Future<bool> start() async => false;

  Future<Uint8List?> stop() async => null;

  Future<void> dispose() async {}
}
