import 'package:flutter/material.dart';
import '../../../core/network/api_client.dart';
import '../../../models/spending_group.dart';

class SpendingGroupProvider extends ChangeNotifier {
  final ApiClient _api = ApiClient();
  List<SpendingGroup> _groups = [];
  bool _loading = false;
  String? _error;

  List<SpendingGroup> get groups => _groups;
  bool get loading => _loading;
  String? get error => _error;

  Future<void> loadGroups() async {
    _loading = true;
    notifyListeners();
    try {
      final data = await _api.get('/groups');
      _groups = data is List ? data.map<SpendingGroup>((j) => SpendingGroup.fromJson(j)).toList() : [];
    } catch (_) {
      _groups = [];
    }
    _loading = false;
    notifyListeners();
  }

  Future<bool> createGroup(String name, String? purpose) async {
    _error = null;
    try {
      final body = <String, dynamic>{'group_name': name};
      if (purpose != null && purpose.isNotEmpty) body['purpose'] = purpose;
      await _api.post('/groups/', body: body);
      await loadGroups();
      return true;
    } on ApiException catch (e) {
      _error = e.message;
      notifyListeners();
      return false;
    } catch (_) {
      _error = 'Failed to create group';
      notifyListeners();
      return false;
    }
  }

  Future<void> deleteGroup(String id) async {
    try {
      await _api.delete('/groups/$id');
      _groups.removeWhere((g) => g.id == id);
      notifyListeners();
    } catch (_) {}
  }
}
