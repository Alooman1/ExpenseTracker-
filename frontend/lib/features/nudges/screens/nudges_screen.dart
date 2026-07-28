import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../models/nudge.dart';
import '../providers/nudge_provider.dart';

class NudgesScreen extends StatefulWidget {
  const NudgesScreen({super.key});

  @override
  State<NudgesScreen> createState() => _NudgesScreenState();
}

class _NudgesScreenState extends State<NudgesScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() => context.read<NudgeProvider>().loadNudges());
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<NudgeProvider>();

    return Scaffold(
      body: SafeArea(
        child: provider.loading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: () => provider.loadNudges(),
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    Row(
                      children: [
                        const CircleAvatar(
                          radius: 20,
                          backgroundColor: AppColors.surfaceContainer,
                          child: Icon(Icons.person, color: AppColors.onSurfaceVariant),
                        ),
                        const SizedBox(width: 12),
                        Text('Tracker', style: Theme.of(context).textTheme.headlineMedium),
                        const Spacer(),
                        IconButton(icon: const Icon(Icons.notifications_outlined), onPressed: () {}),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Insights summary card
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text('Your Insights', style: Theme.of(context).textTheme.headlineMedium),
                                const Spacer(),
                                const Icon(Icons.auto_awesome, color: AppColors.onSurfaceVariant, size: 20),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              "We've analyzed your recent activity and prepared a few nudges to keep your financial health on track.",
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                            const SizedBox(height: 20),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: [
                                _StatItem(count: provider.warningCount, label: 'WARNING', color: AppColors.error),
                                _StatItem(count: provider.progressCount, label: 'PROGRESS', color: AppColors.secondary),
                                _StatItem(count: provider.alertCount, label: 'ALERT', color: AppColors.outline),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Nudge cards
                    if (provider.nudges.isEmpty)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Center(
                            child: Text(
                              'No nudges yet.\nTracker is keeping an eye on your spending!',
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ),
                        ),
                      )
                    else
                      ...provider.nudges.map((nudge) => Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _NudgeCard(nudge: nudge),
                          )),
                  ],
                ),
              ),
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final int count;
  final String label;
  final Color color;

  const _StatItem({required this.count, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          '$count',
          style: Theme.of(context).textTheme.headlineLarge?.copyWith(color: color),
        ),
        Text(label, style: Theme.of(context).textTheme.labelMedium),
      ],
    );
  }
}

class _NudgeCard extends StatelessWidget {
  final Nudge nudge;

  const _NudgeCard({required this.nudge});

  IconData get _icon {
    switch (nudge.type) {
      case 'late_night':
        return Icons.shopping_cart_outlined;
      case 'overspend':
        return Icons.trending_up;
      case 'category_spike':
        return Icons.bar_chart;
      default:
        return Icons.info_outline;
    }
  }

  Color get _iconBg {
    switch (nudge.type) {
      case 'late_night':
        return AppColors.amberLight;
      case 'overspend':
        return AppColors.errorContainer;
      case 'category_spike':
        return AppColors.secondaryContainer.withValues(alpha: 0.3);
      default:
        return AppColors.surfaceContainer;
    }
  }

  @override
  Widget build(BuildContext context) {
    final timeAgo = _formatTimeAgo(nudge.createdAt);
    final provider = context.read<NudgeProvider>();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: _iconBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(_icon, size: 20, color: AppColors.primary),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(nudge.typeLabel, style: Theme.of(context).textTheme.labelSmall),
                ),
                const SizedBox(width: 8),
                Text(timeAgo, style: Theme.of(context).textTheme.labelSmall),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              nudge.message,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            if (!nudge.isAcknowledged)
              Row(
                children: [
                  ElevatedButton(
                    onPressed: () => provider.acknowledge(nudge.id),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    ),
                    child: const Text('Acknowledge'),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton(
                    onPressed: () => provider.acknowledge(nudge.id),
                    child: const Text('Dismiss'),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  String _formatTimeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return DateFormat('MMM d').format(dt);
  }
}
