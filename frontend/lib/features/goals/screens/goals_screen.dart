import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../models/goal.dart';
import '../../../widgets/app_shell.dart';
import '../providers/goal_provider.dart';

class GoalsScreen extends StatefulWidget {
  const GoalsScreen({super.key});

  @override
  State<GoalsScreen> createState() => _GoalsScreenState();
}

class _GoalsScreenState extends State<GoalsScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() => context.read<GoalProvider>().loadGoals());
  }

  void _showAddGoalDialog() {
    final labelController = TextEditingController();
    final amountController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('New Goal', style: Theme.of(ctx).textTheme.headlineMedium),
            const SizedBox(height: 16),
            TextField(
              controller: labelController,
              decoration: const InputDecoration(hintText: 'Goal name (e.g., Summer Trip)'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: amountController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(hintText: 'Target amount (₹)', prefixIcon: Icon(Icons.currency_rupee)),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () async {
                final amount = double.tryParse(amountController.text);
                if (labelController.text.isNotEmpty && amount != null && amount > 0) {
                  await context.read<GoalProvider>().createGoal(labelController.text, amount, null);
                  if (ctx.mounted) Navigator.pop(ctx);
                }
              },
              child: const Text('Create Goal'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<GoalProvider>();
    final currencyFormat = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);

    return Scaffold(
      body: SafeArea(
        child: provider.loading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: () => provider.loadGoals(),
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    Row(
                      children: [
                        Text('Your Goals', style: Theme.of(context).textTheme.headlineLarge),
                        const Spacer(),
                        IconButton(
                          icon: const Icon(Icons.notifications_outlined),
                          onPressed: () => ShellNavigator.of(context)?.navigateTo(1),
                        ),
                      ],
                    ),
                    Text(
                      provider.goals.isEmpty
                          ? 'Set your first savings goal!'
                          : "You're making great progress.",
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 16),

                    // Add new goal button
                    ElevatedButton.icon(
                      onPressed: _showAddGoalDialog,
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Add New Goal'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.secondaryContainer,
                        foregroundColor: AppColors.primary,
                        alignment: Alignment.centerLeft,
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Goal cards
                    if (provider.goals.isEmpty)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Center(
                            child: Text(
                              'No goals yet.\nTap "Add New Goal" to start saving!',
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ),
                        ),
                      )
                    else
                      ...provider.goals.map((goal) => Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: _GoalCard(goal: goal, currencyFormat: currencyFormat),
                          )),
                  ],
                ),
              ),
      ),
    );
  }
}

class _GoalCard extends StatefulWidget {
  final Goal goal;
  final NumberFormat currencyFormat;

  const _GoalCard({required this.goal, required this.currencyFormat});

  @override
  State<_GoalCard> createState() => _GoalCardState();
}

class _GoalCardState extends State<_GoalCard> {
  Goal get goal => widget.goal;
  NumberFormat get currencyFormat => widget.currencyFormat;

  String get _statusLabel {
    if (goal.status == 'completed') return 'Completed';
    if (goal.progressPct >= 50) return 'On Track';
    if (goal.progressPct >= 25) return 'In Progress';
    return 'Needs Attention';
  }

  Color get _statusColor {
    if (goal.status == 'completed') return AppColors.secondary;
    if (goal.progressPct >= 50) return AppColors.secondary;
    if (goal.progressPct >= 25) return AppColors.amber;
    return AppColors.error;
  }

  void _showAddProgress() {
    final ctrl = TextEditingController(text: goal.currentAmount.toStringAsFixed(0));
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
            Text('Update Progress', style: Theme.of(ctx).textTheme.headlineMedium),
            const SizedBox(height: 4),
            Text('Current: ${currencyFormat.format(goal.currentAmount)} / ${currencyFormat.format(goal.targetAmount)}',
                style: Theme.of(ctx).textTheme.bodyMedium),
            const SizedBox(height: 16),
            TextField(
              controller: ctrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                hintText: 'Current amount saved',
                prefixIcon: Icon(Icons.currency_rupee),
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () async {
                final amount = double.tryParse(ctrl.text);
                if (amount == null || amount < 0) return;
                await context.read<GoalProvider>().updateAmount(goal.id, amount);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Save Progress'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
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
                  child: const Icon(Icons.savings_outlined, size: 20, color: AppColors.primary),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: _statusColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _statusLabel,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: _statusColor,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ),
                const SizedBox(width: 4),
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert, size: 18, color: AppColors.outline),
                  onSelected: (v) {
                    if (v == 'progress') _showAddProgress();
                    if (v == 'delete') {
                      showDialog(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('Delete goal?'),
                          content: Text('Remove "${goal.label}"?'),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
                            TextButton(
                              onPressed: () {
                                Navigator.pop(ctx);
                                context.read<GoalProvider>().deleteGoal(goal.id);
                              },
                              child: const Text('Delete', style: TextStyle(color: AppColors.error)),
                            ),
                          ],
                        ),
                      );
                    }
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(value: 'progress', child: Text('Update Progress')),
                    const PopupMenuItem(
                        value: 'delete', child: Text('Delete', style: TextStyle(color: AppColors.error))),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              goal.label,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Text(
                  currencyFormat.format(goal.currentAmount),
                  style: Theme.of(context).textTheme.headlineLarge,
                ),
                Text(
                  ' / ${currencyFormat.format(goal.targetAmount)}',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const Spacer(),
                Text(
                  '${goal.progressPct.toStringAsFixed(0)}%',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: _statusColor,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: goal.progressPct / 100,
                minHeight: 6,
                backgroundColor: AppColors.outlineVariant.withValues(alpha: 0.3),
                color: _statusColor,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                if (goal.etaDays != null)
                  Text(
                    'ETA: ${_formatEta(goal.etaDays!)}',
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                const Spacer(),
                // Milestone checkmarks
                ...['25%', '50%', '75%'].map((m) {
                  final pct = int.parse(m.replaceAll('%', ''));
                  final hit = goal.progressPct >= pct;
                  return Padding(
                    padding: const EdgeInsets.only(left: 4),
                    child: CircleAvatar(
                      radius: 12,
                      backgroundColor: hit ? AppColors.secondaryContainer : AppColors.surfaceContainer,
                      child: Icon(
                        Icons.check,
                        size: 14,
                        color: hit ? AppColors.secondary : AppColors.outline,
                      ),
                    ),
                  );
                }),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatEta(int days) {
    if (days < 30) return '$days days';
    final months = (days / 30).round();
    return '$months month${months > 1 ? 's' : ''}';
  }
}
