// Records microphone audio in the browser so it can be transcribed server-side
// (Whisper). The real implementation is web-only; other platforms get a no-op
// stub and use on-device speech recognition instead.
export 'web_voice_recorder_stub.dart'
    if (dart.library.js_interop) 'web_voice_recorder_web.dart';
