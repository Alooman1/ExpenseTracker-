import 'package:flutter/material.dart';
import '../../../core/network/api_client.dart';
import '../../../models/transaction.dart';

class AnalyticsProvider extends ChangeNotifier {
  final ApiClient _api = ApiClient();
  List<Transaction> _transactions = [];
  bool _loading = false;
  double _totalSpend = 0;
  double _lastMonthSpend = 0;
  Map<String, double> _categoryBreakdown = {};
  Map<String, int> _categoryCounts = {};
  List<MapEntry<String, double>> _monthlyTrend = [];

  DateTime _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);

  List<String> _suggestedTags = [];

  String? _aiSummary;
  bool _summaryLoading = false;

  List<Transaction> get transactions => _transactions;
  bool get loading => _loading;
  double get totalSpend => _totalSpend;
  Map<String, double> get categoryBreakdown => _categoryBreakdown;
  Map<String, int> get categoryCounts => _categoryCounts;
  List<MapEntry<String, double>> get monthlyTrend => _monthlyTrend;
  DateTime get selectedMonth => _selectedMonth;
  List<String> get suggestedTags => _suggestedTags;
  String? get aiSummary => _aiSummary;
  bool get summaryLoading => _summaryLoading;

  double get changePercent {
    if (_lastMonthSpend == 0) return 0;
    return ((_totalSpend - _lastMonthSpend) / _lastMonthSpend) * 100;
  }

  void setMonth(DateTime month) {
    _selectedMonth = DateTime(month.year, month.month);
    _calculateStats();
    notifyListeners();
  }

  Future<void> loadAnalytics() async {
    _loading = true;
    notifyListeners();

    try {
      final data = await _api.get('/transactions?limit=200');
      if (data != null && data is List) {
        _transactions = data.map<Transaction>((j) => Transaction.fromJson(j)).toList();
      } else {
        _transactions = [];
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
    _lastMonthSpend = 0;
    _categoryBreakdown = {};
    _categoryCounts = {};

    final sel = _selectedMonth;
    final prevMonth = DateTime(sel.year, sel.month - 1);

    // Monthly trend data (last 6 months relative to selection) — keyed by "YYYY-MM"
    final List<String> orderedKeys = [];
    final Map<String, double> monthMap = {};
    final Map<String, String> keyToLabel = {};
    for (int i = 5; i >= 0; i--) {
      final m = DateTime(sel.year, sel.month - i);
      final key = '${m.year}-${m.month.toString().padLeft(2, '0')}';
      orderedKeys.add(key);
      monthMap[key] = 0;
      keyToLabel[key] = _monthShort(m.month);
    }

    for (final t in _transactions) {
      final key = '${t.timestamp.year}-${t.timestamp.month.toString().padLeft(2, '0')}';

      if (monthMap.containsKey(key)) {
        monthMap[key] = (monthMap[key] ?? 0) + t.amount;
      }

      if (t.timestamp.month == sel.month && t.timestamp.year == sel.year) {
        _totalSpend += t.amount;
        final cat = t.category ?? 'Other';
        _categoryBreakdown[cat] = (_categoryBreakdown[cat] ?? 0) + t.amount;
        _categoryCounts[cat] = (_categoryCounts[cat] ?? 0) + 1;
      }

      if (t.timestamp.month == prevMonth.month && t.timestamp.year == prevMonth.year) {
        _lastMonthSpend += t.amount;
      }
    }

    _monthlyTrend = orderedKeys
        .map((k) => MapEntry(keyToLabel[k]!, monthMap[k]!))
        .toList();

    // Suggested tags: categories new this month or that spiked vs previous month
    final Map<String, double> prevCatBreak = {};
    for (final t in _transactions) {
      if (t.timestamp.month == prevMonth.month && t.timestamp.year == prevMonth.year) {
        final cat = t.category ?? 'Other';
        prevCatBreak[cat] = (prevCatBreak[cat] ?? 0) + t.amount;
      }
    }
    _suggestedTags = [];
    for (final cat in _categoryBreakdown.keys) {
      final prev = prevCatBreak[cat] ?? 0;
      final curr = _categoryBreakdown[cat]!;
      if (prev == 0 && curr > 0) {
        _suggestedTags.add(cat);
      } else if (prev > 0 && curr > prev * 1.5) {
        _suggestedTags.add(cat);
      }
    }
  }

  Future<void> loadSummary() async {
    _summaryLoading = true;
    _aiSummary = null;
    notifyListeners();
    try {
      final data = await _api.get('/ai/summary');
      _aiSummary = data?['recommendation'] as String?;
    } catch (_) {
      _aiSummary = null;
    }
    _summaryLoading = false;
    notifyListeners();
  }

  String _monthShort(int month) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return months[(month - 1) % 12];
  }
}
