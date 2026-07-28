import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../models/transaction.dart';
import '../../dashboard/providers/dashboard_provider.dart';

const _categories = ['food', 'transport', 'shopping', 'entertainment', 'bills', 'health', 'education', 'other'];
const _paymentMethods = ['cash', 'upi', 'card', 'netbanking', 'other'];

class TransactionsScreen extends StatelessWidget {
  const TransactionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final dash = context.watch<DashboardProvider>();
    final currencyFormat = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);

    final grouped = <String, List<Transaction>>{};
    for (final t in dash.transactions) {
      final key = DateFormat('MMM d, yyyy').format(t.timestamp);
      grouped.putIfAbsent(key, () => []).add(t);
    }
    final sortedDates = grouped.keys.toList()
      ..sort((a, b) => DateFormat('MMM d, yyyy').parse(b).compareTo(DateFormat('MMM d, yyyy').parse(a)));

    return Scaffold(
      appBar: AppBar(
        title: const Text('All Transactions'),
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.onSurface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      body: dash.transactions.isEmpty
          ? const Center(child: Text('No transactions yet.'))
          : RefreshIndicator(
              onRefresh: () => dash.loadTransactions(),
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                itemCount: sortedDates.length,
                itemBuilder: (context, i) {
                  final date = sortedDates[i];
                  final txns = grouped[date]!;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text(date,
                            style: Theme.of(context)
                                .textTheme
                                .labelMedium
                                ?.copyWith(color: AppColors.outline, letterSpacing: 0.5)),
                      ),
                      Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: Column(
                          children: txns
                              .map((t) => _TransactionTile(
                                    transaction: t,
                                    currencyFormat: currencyFormat,
                                    onDelete: () => _confirmDelete(context, t, dash),
                                    onEdit: () => _showEditSheet(context, t, dash),
                                  ))
                              .toList(),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, Transaction t, DashboardProvider dash) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete transaction?'),
        content: Text('Remove "${t.merchant ?? 'this expense'}" from your records?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (confirmed == true) dash.deleteTransaction(t.id);
  }

  void _showEditSheet(BuildContext context, Transaction t, DashboardProvider dash) {
    final merchantCtrl = TextEditingController(text: t.merchant ?? '');
    final amountCtrl = TextEditingController(text: t.amount.toStringAsFixed(0));
    String selectedCategory = t.category ?? 'other';
    String selectedPayment = t.paymentMethod ?? 'cash';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Edit Transaction', style: Theme.of(ctx).textTheme.headlineMedium),
              const SizedBox(height: 16),
              TextField(
                controller: amountCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(hintText: 'Amount', prefixIcon: Icon(Icons.currency_rupee)),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: merchantCtrl,
                decoration: const InputDecoration(hintText: 'Merchant / Description'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: selectedCategory,
                decoration: const InputDecoration(labelText: 'Category'),
                items: _categories
                    .map((c) => DropdownMenuItem(value: c, child: Text(c[0].toUpperCase() + c.substring(1))))
                    .toList(),
                onChanged: (v) => setState(() => selectedCategory = v!),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: selectedPayment,
                decoration: const InputDecoration(labelText: 'Payment Method'),
                items: _paymentMethods
                    .map((p) => DropdownMenuItem(value: p, child: Text(p[0].toUpperCase() + p.substring(1))))
                    .toList(),
                onChanged: (v) => setState(() => selectedPayment = v!),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () async {
                  final amount = double.tryParse(amountCtrl.text);
                  if (amount == null || amount <= 0) return;
                  final ok = await dash.updateTransaction(t.id, {
                    'amount': amount,
                    'merchant': merchantCtrl.text,
                    'category': selectedCategory,
                    'payment_method': selectedPayment,
                  });
                  if (ok && ctx.mounted) Navigator.pop(ctx);
                },
                child: const Text('Save Changes'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TransactionTile extends StatelessWidget {
  final Transaction transaction;
  final NumberFormat currencyFormat;
  final VoidCallback onDelete;
  final VoidCallback onEdit;

  const _TransactionTile({
    required this.transaction,
    required this.currencyFormat,
    required this.onDelete,
    required this.onEdit,
  });

  IconData get _icon {
    switch ((transaction.category ?? '').toLowerCase()) {
      case 'food': return Icons.restaurant;
      case 'shopping': return Icons.shopping_bag_outlined;
      case 'transport': return Icons.directions_car_outlined;
      case 'entertainment': return Icons.movie_outlined;
      case 'bills': return Icons.receipt_long_outlined;
      case 'health': return Icons.local_hospital_outlined;
      case 'education': return Icons.school_outlined;
      default: return Icons.category_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(_icon, size: 20, color: AppColors.primary),
      ),
      title: Text(transaction.merchant ?? 'Unknown',
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
      subtitle: Text(
        '${transaction.category ?? 'Other'} · ${transaction.paymentMethod ?? 'cash'}',
        style: Theme.of(context).textTheme.labelSmall,
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('-${currencyFormat.format(transaction.amount)}',
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
          const SizedBox(width: 4),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, size: 18, color: AppColors.outline),
            onSelected: (v) {
              if (v == 'edit') onEdit();
              if (v == 'delete') onDelete();
            },
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'edit', child: Text('Edit')),
              const PopupMenuItem(
                  value: 'delete', child: Text('Delete', style: TextStyle(color: AppColors.error))),
            ],
          ),
        ],
      ),
    );
  }
}
