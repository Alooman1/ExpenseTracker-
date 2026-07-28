import 'package:flutter/material.dart';
import '../../../core/network/api_client.dart';
import '../../../models/transaction.dart';

class GroupSuggestion {
  final String groupName;
  final String purpose;
  final List<String> transactionIds;
  List<Transaction> transactions;

  GroupSuggestion({
    required this.groupName,
    required this.purpose,
    required this.transactionIds,
    this.transactions = const [],
  });

  factory GroupSuggestion.fromJson(Map<String, dynamic> json) =>
      GroupSuggestion(
        groupName: json['group_name'] ?? '',
        purpose: json['purpose'] ?? '',
        transactionIds: List<String>.from(json['transaction_ids'] ?? []),
      );
}

class AutoGroupProvider extends ChangeNotifier {
  final ApiClient _api = ApiClient();

  List<GroupSuggestion> _suggestions = [];
  bool _loading = false;
  String? _error;

  List<GroupSuggestion> get suggestions => _suggestions;
  bool get loading => _loading;
  String? get error => _error;

  Future<void> suggestGroups() async {
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final data = await _api.post('/ai/suggest-groups');
      if (data is List) {
        _suggestions =
            data.map<GroupSuggestion>((j) => GroupSuggestion.fromJson(j)).toList();
      } else {
        _suggestions = [];
      }

      // Fetch transactions to hydrate each suggestion with display info.
      if (_suggestions.isNotEmpty) {
        await _hydrateTransactions();
      }
    } on ApiException catch (e) {
      _error = e.message;
      _suggestions = [];
    } catch (_) {
      _error = 'Failed to get suggestions';
      _suggestions = [];
    }

    _loading = false;
    notifyListeners();
  }

  Future<void> _hydrateTransactions() async {
    try {
      final data = await _api.get('/transactions');
      if (data is! List) return;

      final allTxns =
          data.map<Transaction>((j) => Transaction.fromJson(j)).toList();
      final txnMap = {for (final t in allTxns) t.id: t};

      for (final suggestion in _suggestions) {
        suggestion.transactions = suggestion.transactionIds
            .where((id) => txnMap.containsKey(id))
            .map((id) => txnMap[id]!)
            .toList();
      }
    } catch (_) {
      // Non-critical — suggestions still usable without transaction details.
    }
  }

  Future<bool> acceptGroup(GroupSuggestion suggestion) async {
    try {
      await _api.post('/transactions/batch-group', body: {
        'group_name': suggestion.groupName,
        'purpose': suggestion.purpose,
        'transaction_ids': suggestion.transactionIds,
      });
      _suggestions.remove(suggestion);
      notifyListeners();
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

  void dismissGroup(int index) {
    if (index >= 0 && index < _suggestions.length) {
      _suggestions.removeAt(index);
      notifyListeners();
    }
  }
}
