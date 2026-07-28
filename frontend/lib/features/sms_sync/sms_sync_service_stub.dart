import 'sms_parser.dart';

class SmsSyncService {
  bool get supported => false;

  Future<bool> requestPermission() async => false;

  Future<List<SmsCandidate>> scanInbox({int? sinceMs}) async => const [];

  void startListening(void Function(SmsCandidate) onDebit) {}

  void stopListening() {}
}
