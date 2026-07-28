import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../../core/network/api_client.dart';
import '../../../models/transaction.dart';

class AddExpenseProvider extends ChangeNotifier {
  final ApiClient _api = ApiClient();
  bool _loading = false;
  String? _error;
  Transaction? _lastCreated;

  bool get loading => _loading;
  String? get error => _error;
  Transaction? get lastCreated => _lastCreated;

  Future<bool> addFromText(String text) async {
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      // First parse with AI
      final parsed = await _api.post('/ai/parse-text', body: {'text': text});

      // Then create the transaction
      final data = await _api.post('/transactions/', body: {
        'amount': (parsed['amount'] as num?)?.toDouble() ?? 0,
        'merchant': parsed['merchant'] ?? '',
        'category': parsed['category'] ?? 'other',
        'payment_method': parsed['payment_method'] ?? 'cash',
        'source': 'manual',
        'raw_input': text,
      });
      _lastCreated = Transaction.fromJson(data);
      _loading = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _error = e.message;
      _loading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _error = 'Failed to add expense';
      _loading = false;
      notifyListeners();
      return false;
    }
  }

  /// Sends recorded audio to the backend for Whisper transcription and returns
  /// the recognized text (to drop into the input for review). Used on web, where
  /// the browser Web Speech API is unreliable.
  Future<String?> transcribeAudio(Uint8List bytes, String filename) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final data = await _api.postMultipart('/ai/transcribe',
          bytes: bytes, field: 'audio', filename: filename);
      _loading = false;
      notifyListeners();
      return data?['transcription'] as String?;
    } on ApiException catch (e) {
      _error = e.message;
      _loading = false;
      notifyListeners();
      return null;
    } catch (e) {
      _error = 'Failed to transcribe audio';
      _loading = false;
      notifyListeners();
      return null;
    }
  }

  Future<bool> addManual({
    required double amount,
    String? merchant,
    required String category,
    String? paymentMethod,
  }) async {
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final data = await _api.post('/transactions/', body: {
        'amount': amount,
        'merchant': merchant,
        'category': category,
        'payment_method': paymentMethod ?? 'cash',
        'source': 'manual',
      });
      _lastCreated = Transaction.fromJson(data);
      _loading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Failed to add expense';
      _loading = false;
      notifyListeners();
      return false;
    }
  }
}
