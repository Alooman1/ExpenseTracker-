import 'package:flutter/material.dart';
import '../../../core/network/api_client.dart';
import '../../../models/transaction.dart';

class DashboardProvider extends ChangeNotifier {
  final ApiClient _api = ApiClient();
  List<Transaction> _transactions = [];
  bool _loading = false;
  double _totalSpend = 0;
  double _monthlyIncome = 0;
  Map<String, double> _categoryBreakdown = {};

  List<Transaction> get transactions => _transactions;
  bool get loading => _loading;
  double get totalSpend => _totalSpend;
  double get monthlyIncome => _monthlyIncome;
  Map<String, double> get categoryBreakdown => _categoryBreakdown;

  // Computed fields for dashboard
  double get totalBalance => _monthlyIncome - _totalSpend;
  double get monthlyChange => -_totalSpend;
  double get incomeGoal => _monthlyIncome > 0 ? _monthlyIncome : 50000;
  double get spendingBudget => _monthlyIncome > 0 ? _monthlyIncome * 0.7 : 30000;

  String? get proactiveInsight {
    if (_totalSpend == 0) return null;
    final savings = _monthlyIncome - _totalSpend;
    if (savings > 0) {
      return "You're on track to save ₹${savings.toStringAsFixed(0)} more this month! Consider moving this to your savings goal.";
    } else {
      return "You've exceeded your income by ₹${(-savings).toStringAsFixed(0)} this month. Review your recent spending.";
    }
  }

  List<Transaction> get recentTransactions => _transactions.take(5).toList();

  /// Inserts a freshly created transaction locally for instant UI feedback,
  /// without waiting on (or being clobbered by) a re-fetch.
  void addTransaction(Transaction t) {
    _transactions.insert(0, t);
    _calculateStats();
    notifyListeners();
  }

  Future<void> deleteTransaction(String id) async {
    try {
      await _api.delete('/transactions/$id');
      _transactions.removeWhere((t) => t.id == id);
      _calculateStats();
      notifyListeners();
    } catch (_) {}
  }

  Future<bool> updateTransaction(String id, Map<String, dynamic> body) async {
    try {
      final data = await _api.put('/transactions/$id', body: body);
      final updated = Transaction.fromJson(data);
      final idx = _transactions.indexWhere((t) => t.id == id);
      if (idx >= 0) _transactions[idx] = updated;
      _calculateStats();
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> loadTransactions() async {
    _loading = true;
    notifyListeners();

    try {
      final data = await _api.get('/transactions?limit=100');
      if (data != null && data is List) {
        _transactions = data.map<Transaction>((j) => Transaction.fromJson(j)).toList();
      } else {
        _transactions = [];
      }

      // Try to load user profile for income
      try {
        final profile = await _api.get('/me');
        if (profile != null && profile['monthly_income'] != null) {
          _monthlyIncome = (profile['monthly_income'] as num).toDouble();
        }
      } catch (_) {
        // /me might not be deployed yet
      }

      _calculateStats();
    } catch (_) {
      _transactions = [];
    }

    _loading = false;
    notifyListeners();
  }

  void _calculateStats() {
    _totalSpend = 0;
    _categoryBreakdown = {};
    final now = DateTime.now();

    for (final t in _transactions) {
      if (t.timestamp.month == now.month && t.timestamp.year == now.year) {
        _totalSpend += t.amount;
        final cat = t.category ?? 'Other';
        _categoryBreakdown[cat] = (_categoryBreakdown[cat] ?? 0) + t.amount;
      }
    }
  }
}
