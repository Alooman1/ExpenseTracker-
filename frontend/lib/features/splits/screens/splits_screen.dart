import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/api.dart';
import '../../../core/theme/app_theme.dart';
import '../../dashboard/providers/dashboard_provider.dart';
import '../providers/split_provider.dart';

class SplitsScreen extends StatefulWidget {
  const SplitsScreen({super.key});

  @override
  State<SplitsScreen> createState() => _SplitsScreenState();
}

class _SplitsScreenState extends State<SplitsScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() => context.read<SplitProvider>().loadPending());
  }

  void _showCreateSheet() {
    final dash = context.read<DashboardProvider>();
    if (dash.transactions.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add some transactions first to split them.')),
      );
      return;
    }

    String? selectedTxnId;
    final participants = <Map<String, dynamic>>[
      {'name': TextEditingController(), 'amount': TextEditingController()}
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Split an Expense', style: Theme.of(ctx).textTheme.headlineMedium),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: selectedTxnId,
                  decoration: const InputDecoration(labelText: 'Select transaction'),
                  items: dash.transactions.take(20).map((t) {
                    final label = '${t.merchant ?? 'Unknown'} · ₹${t.amount.toStringAsFixed(0)}';
                    return DropdownMenuItem(value: t.id, child: Text(label, overflow: TextOverflow.ellipsis));
                  }).toList(),
                  onChanged: (v) => setState(() => selectedTxnId = v),
                ),
                const SizedBox(height: 16),
                Text('Participants', style: Theme.of(ctx).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                ...participants.asMap().entries.map((entry) {
                  final i = entry.key;
                  final p = entry.value;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: TextField(
                            controller: p['name'] as TextEditingController,
                            decoration: const InputDecoration(hintText: 'Name'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: p['amount'] as TextEditingController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(hintText: '₹ Amount', prefixIcon: Icon(Icons.currency_rupee, size: 16)),
                          ),
                        ),
                        if (participants.length > 1)
                          IconButton(
                            icon: const Icon(Icons.remove_circle_outline, color: AppColors.error, size: 20),
                            onPressed: () => setState(() => participants.removeAt(i)),
                          ),
                      ],
                    ),
                  );
                }),
                TextButton.icon(
                  onPressed: () => setState(() => participants.add(
                        {'name': TextEditingController(), 'amount': TextEditingController()},
                      )),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Add participant'),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: () async {
                    if (selectedTxnId == null) return;
                    final parts = participants
                        .where((p) =>
                            (p['name'] as TextEditingController).text.isNotEmpty &&
                            double.tryParse((p['amount'] as TextEditingController).text) != null)
                        .map((p) => {
                              'name': (p['name'] as TextEditingController).text,
                              'amount': double.parse((p['amount'] as TextEditingController).text),
                            })
                        .toList();
                    if (parts.isEmpty) return;
                    final ok = await context.read<SplitProvider>().createSplit(selectedTxnId!, parts);
                    if (ok && ctx.mounted) Navigator.pop(ctx);
                  },
                  child: const Text('Create Split'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<SplitProvider>();
    final currencyFormat = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Split Expenses'),
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.onSurface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        actions: [
          IconButton(icon: const Icon(Icons.add), onPressed: _showCreateSheet),
        ],
      ),
      body: provider.loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: () => provider.loadPending(),
              child: provider.pending.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.call_split, size: 48, color: AppColors.outline),
                          const SizedBox(height: 12),
                          Text('No pending splits', style: Theme.of(context).textTheme.bodyLarge),
                          const SizedBox(height: 4),
                          Text('Split expenses with friends and track who owes what.',
                              style: Theme.of(context).textTheme.bodyMedium, textAlign: TextAlign.center),
                          const SizedBox(height: 20),
                          ElevatedButton.icon(
                            onPressed: _showCreateSheet,
                            icon: const Icon(Icons.add, size: 18),
                            label: const Text('Create Split'),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: provider.pending.length,
                      itemBuilder: (context, i) {
                        final s = provider.pending[i];
                        final baseOrigin = kIsWeb
                            ? Uri.base.origin
                            : ApiConstants.baseUrl.replaceAll('/api/v1', '');
                        final shareUrl =
                            '$baseOrigin/api/v1/splits/view/${s.shareToken}';
                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: AppColors.surfaceContainerLow,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: const Icon(Icons.person_outline, color: AppColors.primary, size: 20),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(s.participantName,
                                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                                          Text(currencyFormat.format(s.amount),
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .bodyMedium
                                                  ?.copyWith(color: AppColors.primary)),
                                        ],
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: s.isSettled
                                            ? AppColors.secondary.withValues(alpha: 0.1)
                                            : AppColors.amber.withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        s.isSettled ? 'Settled' : 'Pending',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: s.isSettled ? AppColors.secondary : AppColors.amber,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                if (!s.isSettled) ...[
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: OutlinedButton.icon(
                                          onPressed: () {
                                            Clipboard.setData(ClipboardData(text: shareUrl));
                                            ScaffoldMessenger.of(context).showSnackBar(
                                              SnackBar(
                                                content: const Text('Share link copied!'),
                                                backgroundColor: AppColors.secondary,
                                                behavior: SnackBarBehavior.floating,
                                                shape: RoundedRectangleBorder(
                                                    borderRadius: BorderRadius.circular(12)),
                                              ),
                                            );
                                          },
                                          icon: const Icon(Icons.link, size: 16),
                                          label: const Text('Copy link'),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: ElevatedButton(
                                          onPressed: () => provider.settle(s.id),
                                          child: const Text('Mark Settled'),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
    );
  }
}
