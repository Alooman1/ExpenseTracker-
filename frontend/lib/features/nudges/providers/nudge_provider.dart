import 'package:flutter/material.dart';
import '../../../core/network/api_client.dart';
import '../../../models/nudge.dart';

class NudgeProvider extends ChangeNotifier {
  final ApiClient _api = ApiClient();
  List<Nudge> _nudges = [];
  bool _loading = false;

  List<Nudge> get nudges => _nudges;
  bool get loading => _loading;

  int get warningCount => _nudges.where((n) => n.type == 'overspend' && !n.isAcknowledged).length;
  int get progressCount => _nudges.where((n) => n.type == 'category_spike' && !n.isAcknowledged).length;
  int get alertCount => _nudges.where((n) => n.type == 'late_night' && !n.isAcknowledged).length;

  Future<void> loadNudges() async {
    _loading = true;
    notifyListeners();

    try {
      final data = await _api.get('/nudges?limit=20');
      if (data != null && data is List) {
        _nudges = data.map<Nudge>((j) => Nudge.fromJson(j)).toList();
      } else {
        _nudges = [];
      }
    } catch (_) {
      _nudges = [];
    }

    _loading = false;
    notifyListeners();
  }

  Future<void> acknowledge(String id) async {
    try {
      await _api.post('/nudges/$id/ack');
      final idx = _nudges.indexWhere((n) => n.id == id);
      if (idx >= 0) {
        await loadNudges();
      }
    } catch (_) {}
  }
}
