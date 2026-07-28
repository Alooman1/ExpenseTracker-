import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../providers/auto_group_provider.dart';
import '../providers/spending_group_provider.dart';

class SpendingGroupsScreen extends StatefulWidget {
  const SpendingGroupsScreen({super.key});

  @override
  State<SpendingGroupsScreen> createState() => _SpendingGroupsScreenState();
}

class _SpendingGroupsScreenState extends State<SpendingGroupsScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() => context.read<SpendingGroupProvider>().loadGroups());
  }

  void _showCreateSheet() {
    final nameCtrl = TextEditingController();
    final purposeCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('New Spending Group', style: Theme.of(ctx).textTheme.headlineMedium),
            const SizedBox(height: 16),
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(hintText: 'Group name (e.g., Travel, House)'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: purposeCtrl,
              decoration: const InputDecoration(hintText: 'Purpose (optional)'),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) return;
                final ok = await context.read<SpendingGroupProvider>().createGroup(
                      nameCtrl.text.trim(),
                      purposeCtrl.text.trim(),
                    );
                if (ok && ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Create Group'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<SpendingGroupProvider>();
    final autoGroup = context.watch<AutoGroupProvider>();
    final currencyFormat = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Spending Groups'),
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.onSurface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: _showCreateSheet,
          ),
        ],
      ),
      body: provider.loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: () => provider.loadGroups(),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // --- Smart Organize button ---
                  ElevatedButton.icon(
                    onPressed: autoGroup.loading
                        ? null
                        : () => context.read<AutoGroupProvider>().suggestGroups(),
                    icon: autoGroup.loading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.onPrimary),
                          )
                        : const Icon(Icons.auto_awesome, size: 18),
                    label: Text(autoGroup.loading ? 'Analysing...' : 'Smart Organize'),
                  ),
                  if (autoGroup.error != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      autoGroup.error!,
                      style: const TextStyle(color: AppColors.error, fontSize: 13),
                    ),
                  ],
                  const SizedBox(height: 12),

                  // --- Suggestion cards ---
                  ...autoGroup.suggestions.asMap().entries.map((entry) {
                    final idx = entry.key;
                    final s = entry.value;
                    return _buildSuggestionCard(context, s, idx, currencyFormat);
                  }),

                  // --- Existing groups ---
                  if (provider.groups.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 32),
                      child: Column(
                        children: [
                          const Icon(Icons.folder_outlined, size: 48, color: AppColors.outline),
                          const SizedBox(height: 12),
                          Text('No groups yet', style: Theme.of(context).textTheme.bodyLarge),
                          const SizedBox(height: 4),
                          Text(
                            'Groups help you organise expenses by purpose.',
                            style: Theme.of(context).textTheme.bodyMedium,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 20),
                          ElevatedButton.icon(
                            onPressed: _showCreateSheet,
                            icon: const Icon(Icons.add, size: 18),
                            label: const Text('Create Group'),
                          ),
                        ],
                      ),
                    )
                  else
                    ...provider.groups.map((g) => Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          child: ListTile(
                            contentPadding: const EdgeInsets.all(16),
                            leading: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.secondaryContainer.withValues(alpha: 0.4),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(Icons.folder_outlined, color: AppColors.primary),
                            ),
                            title: Text(g.groupName,
                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                            subtitle: g.purpose != null && g.purpose!.isNotEmpty
                                ? Text(g.purpose!, style: Theme.of(context).textTheme.bodyMedium)
                                : null,
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(currencyFormat.format(g.totalAmount),
                                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                                    Text('total', style: Theme.of(context).textTheme.labelSmall),
                                  ],
                                ),
                                const SizedBox(width: 8),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline, color: AppColors.error, size: 20),
                                  onPressed: () async {
                                    final ok = await showDialog<bool>(
                                      context: context,
                                      builder: (ctx) => AlertDialog(
                                        title: const Text('Delete group?'),
                                        content: Text('Remove "${g.groupName}"?'),
                                        actions: [
                                          TextButton(
                                              onPressed: () => Navigator.pop(ctx, false),
                                              child: const Text('Cancel')),
                                          TextButton(
                                            onPressed: () => Navigator.pop(ctx, true),
                                            child: const Text('Delete',
                                                style: TextStyle(color: AppColors.error)),
                                          ),
                                        ],
                                      ),
                                    );
                                    if (ok == true) provider.deleteGroup(g.id);
                                  },
                                ),
                              ],
                            ),
                          ),
                        )),
                ],
              ),
            ),
    );
  }

  Widget _buildSuggestionCard(
    BuildContext context,
    GroupSuggestion s,
    int index,
    NumberFormat currencyFormat,
  ) {
    final maxVisible = 3;
    final visibleTxns = s.transactions.take(maxVisible).toList();
    final remaining = s.transactions.length - maxVisible;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: AppColors.secondaryContainer.withValues(alpha: 0.6)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header row with sparkle icon
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.secondaryContainer.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.auto_awesome, size: 18, color: AppColors.secondary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    s.groupName,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                ),
              ],
            ),
            if (s.purpose.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(s.purpose, style: Theme.of(context).textTheme.bodyMedium),
            ],

            // Transaction list
            if (visibleTxns.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Divider(height: 1),
              const SizedBox(height: 8),
              ...visibleTxns.map((t) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            t.merchant ?? 'Unknown',
                            style: const TextStyle(fontSize: 13),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(
                          currencyFormat.format(t.amount),
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  )),
              if (remaining > 0)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    '+$remaining more',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.outline,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
            ],

            // Action buttons
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      context.read<AutoGroupProvider>().dismissGroup(index);
                    },
                    child: const Text('Dismiss'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () async {
                      final accepted =
                          await context.read<AutoGroupProvider>().acceptGroup(s);
                      if (accepted && context.mounted) {
                        context.read<SpendingGroupProvider>().loadGroups();
                      }
                    },
                    child: const Text('Accept'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
