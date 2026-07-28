import 'package:flutter/material.dart';
import '../../../core/network/api_client.dart';
import '../../../models/goal.dart';

class GoalProvider extends ChangeNotifier {
  final ApiClient _api = ApiClient();
  List<Goal> _goals = [];
  bool _loading = false;
  String? _error;

  List<Goal> get goals => _goals;
  bool get loading => _loading;
  String? get error => _error;

  Future<void> loadGoals() async {
    _loading = true;
    notifyListeners();

    try {
      final data = await _api.get('/goals');
      if (data != null && data is List) {
        _goals = data.map<Goal>((j) => Goal.fromJson(j)).toList();
      } else {
        _goals = [];
      }
    } catch (_) {
      _goals = [];
    }

    _loading = false;
    notifyListeners();
  }

  Future<bool> createGoal(String label, double targetAmount, DateTime? deadline) async {
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final body = <String, dynamic>{
        'label': label,
        'target_amount': targetAmount,
      };
      if (deadline != null) {
        body['deadline'] = deadline.toIso8601String();
      }
      await _api.post('/goals/', body: body);
      await loadGoals();
      return true;
    } catch (e) {
      _error = 'Failed to create goal';
      _loading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> updateAmount(String id, double amount) async {
    try {
      await _api.put('/goals/$id', body: {'current_amount': amount});
      await loadGoals();
    } catch (_) {}
  }

  Future<void> deleteGoal(String id) async {
    try {
      await _api.delete('/goals/$id');
      _goals.removeWhere((g) => g.id == id);
      notifyListeners();
    } catch (_) {}
  }
}
