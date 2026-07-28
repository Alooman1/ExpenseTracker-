import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../dashboard/widgets/spending_tag_row.dart';
import '../../../widgets/app_shell.dart';
import '../providers/analytics_provider.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() => context.read<AnalyticsProvider>().loadAnalytics());
  }

  @override
  Widget build(BuildContext context) {
    final analytics = context.watch<AnalyticsProvider>();
    final currencyFormat = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);
    final monthFormat = DateFormat('MMMM yyyy');

    return Scaffold(
      body: SafeArea(
        child: analytics.loading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: () => analytics.loadAnalytics(),
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    // Header
                    Row(
                      children: [
                        const CircleAvatar(
                          radius: 20,
                          backgroundColor: AppColors.surfaceContainer,
                          child: Icon(Icons.person, color: AppColors.onSurfaceVariant),
                        ),
                        const Spacer(),
                        Text('Tracker', style: Theme.of(context).textTheme.headlineMedium),
                        const Spacer(),
                        IconButton(
                          icon: const Icon(Icons.notifications_outlined),
                          onPressed: () => ShellNavigator.of(context)?.navigateTo(1),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Month selector
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.chevron_left, size: 20),
                          onPressed: () {
                            final prev = DateTime(analytics.selectedMonth.year, analytics.selectedMonth.month - 1);
                            analytics.setMonth(prev);
                          },
                        ),
                        GestureDetector(
                          onTap: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: analytics.selectedMonth,
                              firstDate: DateTime(2020),
                              lastDate: DateTime.now(),
                              initialEntryMode: DatePickerEntryMode.calendarOnly,
                            );
                            if (picked != null) analytics.setMonth(picked);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            decoration: BoxDecoration(
                              color: AppColors.cardWhite,
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(color: AppColors.outlineVariant),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(monthFormat.format(analytics.selectedMonth), style: Theme.of(context).textTheme.bodyMedium),
                                const SizedBox(width: 4),
                                const Icon(Icons.keyboard_arrow_down, size: 20),
                              ],
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.chevron_right, size: 20),
                          onPressed: analytics.selectedMonth.year == DateTime.now().year &&
                                  analytics.selectedMonth.month == DateTime.now().month
                              ? null
                              : () {
                                  final next = DateTime(analytics.selectedMonth.year, analytics.selectedMonth.month + 1);
                                  analytics.setMonth(next);
                                },
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Total spend
                    Center(
                      child: Column(
                        children: [
                          Text('TOTAL SPEND', style: Theme.of(context).textTheme.labelMedium),
                          const SizedBox(height: 4),
                          Text(
                            currencyFormat.format(analytics.totalSpend),
                            style: Theme.of(context).textTheme.displayLarge?.copyWith(fontSize: 36),
                          ),
                          const SizedBox(height: 4),
                          if (analytics.changePercent != 0)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  analytics.changePercent < 0 ? Icons.trending_down : Icons.trending_up,
                                  size: 16,
                                  color: analytics.changePercent < 0 ? AppColors.secondary : AppColors.error,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '${analytics.changePercent.abs().toStringAsFixed(0)}% vs last month',
                                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                        color: analytics.changePercent < 0 ? AppColors.secondary : AppColors.error,
                                      ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Trends
                    Text('Trends', style: Theme.of(context).textTheme.headlineMedium),
                    const SizedBox(height: 16),

                    // Simple bar chart
                    SizedBox(
                      height: 120,
                      child: _TrendChart(data: analytics.monthlyTrend),
                    ),
                    const SizedBox(height: 24),

                    // Suggested Tags — categories new or spiking vs last month
                    if (analytics.suggestedTags.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.cardWhite,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.5)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: AppColors.amberLight.withValues(alpha: 0.3),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Icon(Icons.auto_awesome, size: 18, color: AppColors.amber),
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  'Trending Categories',
                                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w700),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'These categories are new or spiking compared to last month.',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: analytics.suggestedTags
                                  .map((tag) => _SuggestedTag(label: tag[0].toUpperCase() + tag.substring(1)))
                                  .toList(),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 24),

                    // Spending by Tag
                    Text('Spending by Tag', style: Theme.of(context).textTheme.headlineMedium),
                    const SizedBox(height: 16),

                    if (analytics.categoryBreakdown.isEmpty)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Center(
                            child: Text(
                              'No transactions yet.',
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ),
                        ),
                      )
                    else
                      ...analytics.categoryBreakdown.entries.map((entry) {
                        final count = analytics.categoryCounts[entry.key] ?? 0;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: SpendingTagRow(
                            category: entry.key,
                            amount: entry.value,
                            count: count,
                            maxAmount: analytics.categoryBreakdown.values.reduce((a, b) => a > b ? a : b),
                          ),
                        );
                      }),

                    const SizedBox(height: 8),
                    if (analytics.categoryBreakdown.isNotEmpty)
                      Center(
                        child: TextButton(
                          onPressed: () => ShellNavigator.of(context)?.navigateTo(5),
                          child: Text(
                            'VIEW ALL TAGS',
                            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                  color: AppColors.primary,
                                  letterSpacing: 1,
                                ),
                          ),
                        ),
                      ),
                    const SizedBox(height: 24),

                    // AI Monthly Summary
                    _AISummaryCard(analytics: analytics),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
      ),
    );
  }
}

class _AISummaryCard extends StatelessWidget {
  final AnalyticsProvider analytics;
  const _AISummaryCard({required this.analytics});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardWhite,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.psychology_outlined, size: 18, color: AppColors.primary),
              ),
              const SizedBox(width: 10),
              Text('AI Monthly Summary',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w700)),
              const Spacer(),
              if (!analytics.summaryLoading)
                TextButton(
                  onPressed: () => analytics.loadSummary(),
                  child: Text(
                    analytics.aiSummary == null ? 'Generate' : 'Refresh',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(color: AppColors.primary),
                  ),
                ),
            ],
          ),
          if (analytics.summaryLoading) ...[
            const SizedBox(height: 12),
            const LinearProgressIndicator(color: AppColors.primary),
            const SizedBox(height: 4),
            Text('Analysing your spending...', style: Theme.of(context).textTheme.bodyMedium),
          ] else if (analytics.aiSummary != null) ...[
            const SizedBox(height: 12),
            Text(analytics.aiSummary!, style: Theme.of(context).textTheme.bodyMedium),
          ] else ...[
            const SizedBox(height: 8),
            Text('Get a personalised recommendation based on this month\'s spending.',
                style: Theme.of(context).textTheme.bodyMedium),
          ],
        ],
      ),
    );
  }
}

class _TrendChart extends StatelessWidget {
  final List<MapEntry<String, double>> data;

  const _TrendChart({required this.data});

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) return const SizedBox.shrink();

    final maxVal = data.map((e) => e.value).fold(0.0, (a, b) => a > b ? a : b);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: data.map((entry) {
        final height = maxVal > 0 ? (entry.value / maxVal) * 80 : 0.0;
        final isLast = entry == data.last;

        return Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Container(
                width: 24,
                height: height.clamp(4.0, 80.0),
                decoration: BoxDecoration(
                  color: isLast ? AppColors.primary : AppColors.outlineVariant.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                entry.key,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      fontWeight: isLast ? FontWeight.w700 : FontWeight.w400,
                      color: isLast ? AppColors.onSurface : AppColors.outline,
                    ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

class _SuggestedTag extends StatelessWidget {
  final String label;

  const _SuggestedTag({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.add, size: 16, color: AppColors.primary),
          const SizedBox(width: 4),
          Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}
