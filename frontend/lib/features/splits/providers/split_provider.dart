import 'package:flutter/material.dart';
import '../../../core/network/api_client.dart';
import '../../../models/split_expense.dart';

class SplitProvider extends ChangeNotifier {
  final ApiClient _api = ApiClient();
  List<SplitExpense> _pending = [];
  List<SplitExpense> _transactionSplits = [];
  bool _loading = false;
  String? _error;

  List<SplitExpense> get pending => _pending;
  List<SplitExpense> get transactionSplits => _transactionSplits;
  bool get loading => _loading;
  String? get error => _error;

  Future<void> loadPending() async {
    _loading = true;
    notifyListeners();
    try {
      final data = await _api.get('/splits/pending');
      _pending = data is List ? data.map<SplitExpense>((j) => SplitExpense.fromJson(j)).toList() : [];
    } catch (_) {
      _pending = [];
    }
    _loading = false;
    notifyListeners();
  }

  Future<void> loadByTransaction(String txnId) async {
    try {
      final data = await _api.get('/splits/transaction/$txnId');
      _transactionSplits = data is List ? data.map<SplitExpense>((j) => SplitExpense.fromJson(j)).toList() : [];
      notifyListeners();
    } catch (_) {
      _transactionSplits = [];
      notifyListeners();
    }
  }

  Future<bool> createSplit(String transactionId, List<Map<String, dynamic>> participants) async {
    _error = null;
    try {
      await _api.post('/splits/', body: {
        'transaction_id': transactionId,
        'participants': participants,
      });
      await loadPending();
      return true;
    } on ApiException catch (e) {
      _error = e.message;
      notifyListeners();
      return false;
    } catch (_) {
      _error = 'Failed to create split';
      notifyListeners();
      return false;
    }
  }

  Future<void> settle(String id) async {
    try {
      await _api.post('/splits/$id/settle');
      await loadPending();
    } catch (_) {}
  }
}
