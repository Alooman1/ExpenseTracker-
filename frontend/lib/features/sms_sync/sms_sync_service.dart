// Exposes a single `SmsSyncService` whose real (Android) implementation lives in
// the `_io` file and a no-op stub used on web/anything without dart:io. This
// keeps the Android-only `another_telephony` plugin out of the web build.
export 'sms_sync_service_stub.dart'
    if (dart.library.io) 'sms_sync_service_io.dart';
