import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/network/api_client.dart';
import 'merchant_categories.dart';
import 'sms_parser.dart';
import 'sms_sync_service.dart';

class SmsSyncProvider extends ChangeNotifier {
  final ApiClient _api = ApiClient();
  final SmsSyncService _service = SmsSyncService();

  static const _autoSyncKey = 'sms_auto_sync';
  static const _lastScanKey = 'sms_last_scan_ms';

  bool _loading = false;
  String? _error;
  List<SmsCandidate> _candidates = [];
  final Set<String> _selected = {};
  final Set<String> _imported = {};
  bool _autoSync = false;
  bool _listening = false;
  bool _categorizing = false;
  bool _isFirstScan = false;

  bool get supported => _service.supported;
  bool get loading => _loading;
  bool get categorizing => _categorizing;
  String? get error => _error;
  List<SmsCandidate> get candidates => _candidates;
  bool get autoSync => _autoSync;
  bool get isFirstScan => _isFirstScan;
  bool isSelected(SmsCandidate c) => _selected.contains(c.dedupeKey);
  int get selectedCount => _selected.length;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _autoSync = prefs.getBool(_autoSyncKey) ?? false;
    _isFirstScan = prefs.getInt(_lastScanKey) == null;
    if (_autoSync && supported) _startListening();
    notifyListeners();
  }

  Future<bool> scan() async {
    if (!supported) {
      _error = 'SMS sync is only available on Android.';
      notifyListeners();
      return false;
    }
    _loading = true;
    _error = null;
    notifyListeners();

    final granted = await _service.requestPermission();
    if (!granted) {
      _error = 'SMS permission was denied.';
      _loading = false;
      notifyListeners();
      return false;
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final lastScanMs = prefs.getInt(_lastScanKey);
      _isFirstScan = lastScanMs == null;

      final found = await _service.scanInbox(sinceMs: lastScanMs);

      // Save the newest message timestamp for next scan
      if (found.isNotEmpty) {
        final newestMs = found
            .map((c) => c.date.millisecondsSinceEpoch)
            .reduce((a, b) => a > b ? a : b);
        await prefs.setInt(_lastScanKey, newestMs);
      } else if (lastScanMs == null) {
        // First scan with no results — save current time so next scan is incremental
        await prefs.setInt(
            _lastScanKey, DateTime.now().millisecondsSinceEpoch);
      }

      _candidates =
          found.where((c) => !_imported.contains(c.dedupeKey)).toList();
      _selected.clear();
      for (final c in _candidates) {
        if (c.type == SmsType.debit) _selected.add(c.dedupeKey);
      }
      _isFirstScan = false;
      _loading = false;
      notifyListeners();

      _categorizeAll();
      return true;
    } catch (e) {
      _error = 'Could not read messages.';
      _loading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> _categorizeAll() async {
    if (_candidates.isEmpty) return;
    _categorizing = true;

    // Step 1: Local categorization (instant, free)
    final needsAI = <SmsCandidate>[];
    for (final c in _candidates) {
      final local = categorizeLocally(c.merchant, c.body);
      if (local != null) {
        c.aiCategory = local;
      } else {
        needsAI.add(c);
      }
    }
    notifyListeners();

    // Step 2: AI categorization only for unknowns
    if (needsAI.isNotEmpty) {
      const batchSize = 10;
      for (var i = 0; i < needsAI.length; i += batchSize) {
        final batch = needsAI.skip(i).take(batchSize).toList();
        await Future.wait(batch.map((c) => _categorizeOneAI(c)));
        notifyListeners();
      }
    }

    _categorizing = false;
    notifyListeners();
  }

  Future<void> _categorizeOneAI(SmsCandidate c) async {
    try {
      final parsed = await _api.post('/ai/parse-text', body: {'text': c.body});
      if (parsed is Map<String, dynamic>) {
        if (parsed['category'] is String &&
            (parsed['category'] as String).isNotEmpty) {
          c.aiCategory = parsed['category'] as String;
        }
        if (parsed['merchant'] is String &&
            (parsed['merchant'] as String).isNotEmpty) {
          final aiM = parsed['merchant'] as String;
          if (c.merchant == null || aiM.length > c.merchant!.length) {
            c.aiMerchant = aiM;
          }
        }
      }
    } catch (_) {}
  }

  void toggle(SmsCandidate c) {
    final k = c.dedupeKey;
    if (!_selected.add(k)) _selected.remove(k);
    notifyListeners();
  }

  void selectAllDebits() {
    _selected.clear();
    for (final c in _candidates) {
      if (c.type == SmsType.debit) _selected.add(c.dedupeKey);
    }
    notifyListeners();
  }

  void selectNone() {
    _selected.clear();
    notifyListeners();
  }

  Future<int> importSelected() async {
    _loading = true;
    _error = null;
    notifyListeners();

    var count = 0;
    for (final c in _candidates) {
      if (!_selected.contains(c.dedupeKey)) continue;
      if (_imported.contains(c.dedupeKey)) continue;
      try {
        await _createTxn(c);
        _imported.add(c.dedupeKey);
        count++;
      } catch (_) {}
    }

    _candidates =
        _candidates.where((c) => !_imported.contains(c.dedupeKey)).toList();
    _selected.removeWhere(_imported.contains);
    _loading = false;
    notifyListeners();
    return count;
  }

  Future<void> setAutoSync(bool value) async {
    final prefs = await SharedPreferences.getInstance();

    if (value) {
      final granted = await _service.requestPermission();
      if (!granted) {
        _autoSync = false;
        _error = 'SMS permission was denied.';
        await prefs.setBool(_autoSyncKey, false);
        notifyListeners();
        return;
      }
      _autoSync = true;
      await prefs.setBool(_autoSyncKey, true);
      _startListening();
    } else {
      _autoSync = false;
      _listening = false;
      _service.stopListening();
      await prefs.setBool(_autoSyncKey, false);
    }
    notifyListeners();
  }

  void _startListening() {
    if (_listening) return;
    _listening = true;
    _service.startListening((c) async {
      if (!_autoSync) return;
      if (_imported.contains(c.dedupeKey)) return;
      if (c.type != SmsType.debit) return;
      try {
        await _createTxn(c);
        _imported.add(c.dedupeKey);
      } catch (_) {}
    });
  }

  Future<void> _createTxn(SmsCandidate c) async {
    final category = c.aiCategory ?? 'other';
    final merchant = c.displayMerchant;

    await _api.post('/transactions/', body: {
      'amount': c.amount,
      'merchant': merchant,
      'category': category,
      'payment_method': 'other',
      'source': 'sms',
      'raw_input': c.body,
      'timestamp': c.date.toUtc().toIso8601String(),
    });
  }
}
