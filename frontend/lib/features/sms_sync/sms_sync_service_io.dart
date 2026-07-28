import 'dart:io' show Platform;
import 'package:another_telephony/telephony.dart';
import 'sms_parser.dart';

class SmsSyncService {
  final Telephony _telephony = Telephony.instance;

  bool get supported => Platform.isAndroid;

  Future<bool> requestPermission() async {
    if (!supported) return false;
    final granted = await _telephony.requestSmsPermissions;
    return granted ?? false;
  }

  /// Reads all inbox SMS. If [sinceMs] is provided, only returns messages
  /// dated after that timestamp (milliseconds since epoch).
  Future<List<SmsCandidate>> scanInbox({int? sinceMs}) async {
    if (!supported) return const [];
    final messages = await _telephony.getInboxSms(
      columns: [SmsColumn.ADDRESS, SmsColumn.BODY, SmsColumn.DATE],
      sortOrder: [OrderBy(SmsColumn.DATE, sort: Sort.DESC)],
    );

    final out = <SmsCandidate>[];
    for (final m in messages) {
      if (sinceMs != null && m.date != null && m.date! <= sinceMs) break;
      final c = _toCandidate(m.address, m.body, m.date);
      if (c != null) out.add(c);
    }
    return out;
  }

  void startListening(void Function(SmsCandidate) onDebit) {
    if (!supported) return;
    _telephony.listenIncomingSms(
      onNewMessage: (SmsMessage m) {
        final c = _toCandidate(m.address, m.body, m.date);
        if (c != null) onDebit(c);
      },
      listenInBackground: false,
    );
  }

  void stopListening() {}

  SmsCandidate? _toCandidate(String? address, String? body, int? dateMs) {
    return parseBankSms(
      address: address ?? '',
      body: body ?? '',
      date: dateMs != null
          ? DateTime.fromMillisecondsSinceEpoch(dateMs)
          : DateTime.now(),
    );
  }
}
