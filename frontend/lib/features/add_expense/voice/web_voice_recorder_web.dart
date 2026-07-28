import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:record/record.dart';

/// Web implementation: records WAV audio via the `record` plugin (which uses the
/// browser MediaRecorder/Web Audio) and returns the bytes so they can be sent to
/// the backend for Whisper transcription. WAV is the encoder `record` supports
/// most reliably on web, and Whisper accepts it.
class WebVoiceRecorder {
  final AudioRecorder _rec = AudioRecorder();

  bool get supported => true;

  Future<bool> start() async {
    if (!await _rec.hasPermission()) return false;
    await _rec.start(const RecordConfig(encoder: AudioEncoder.wav), path: '');
    return true;
  }

  /// Stops recording and returns the recorded bytes (or null if nothing was
  /// captured). On web, stop() yields a blob URL we then read into memory.
  Future<Uint8List?> stop() async {
    final url = await _rec.stop();
    if (url == null || url.isEmpty) return null;
    final resp = await http.get(Uri.parse(url));
    return resp.bodyBytes;
  }

  Future<void> dispose() async {
    await _rec.dispose();
  }
}
