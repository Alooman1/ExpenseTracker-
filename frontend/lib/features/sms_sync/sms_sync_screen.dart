import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../dashboard/providers/dashboard_provider.dart';
import 'sms_parser.dart';
import 'sms_sync_provider.dart';

class SmsSyncScreen extends StatefulWidget {
  const SmsSyncScreen({super.key});

  @override
  State<SmsSyncScreen> createState() => _SmsSyncScreenState();
}

class _SmsSyncScreenState extends State<SmsSyncScreen> {
  final _currency =
      NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);
  SmsType? _filter;

  Future<void> _import() async {
    final provider = context.read<SmsSyncProvider>();
    final count = await provider.importSelected();
    if (!mounted) return;
    if (count > 0) {
      context.read<DashboardProvider>().loadTransactions();
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content:
            Text(count > 0 ? 'Imported $count expense(s)' : 'Nothing imported'),
        backgroundColor: count > 0 ? AppColors.secondary : null,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  List<SmsCandidate> _filtered(List<SmsCandidate> all) {
    if (_filter == null) return all;
    return all.where((c) => c.type == _filter).toList();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<SmsSyncProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sync from Messages'),
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.onSurface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        actions: [
          if (provider.candidates.isNotEmpty)
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert),
              onSelected: (v) {
                if (v == 'all_debits') provider.selectAllDebits();
                if (v == 'none') provider.selectNone();
              },
              itemBuilder: (_) => [
                const PopupMenuItem(
                    value: 'all_debits', child: Text('Select all debits')),
                const PopupMenuItem(
                    value: 'none', child: Text('Deselect all')),
              ],
            ),
        ],
      ),
      body: !provider.supported
          ? _unsupported(context)
          : Column(
              children: [
                _autoSyncCard(provider),
                const Divider(height: 1),
                _scanBar(provider),
                if (provider.loading)
                  const LinearProgressIndicator(color: AppColors.secondary),
                if (provider.categorizing && !provider.loading)
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: AppColors.secondary),
                        ),
                        SizedBox(width: 8),
                        Text('Categorizing with AI...',
                            style: TextStyle(
                                fontSize: 12, color: AppColors.outline)),
                      ],
                    ),
                  ),
                if (provider.error != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(provider.error!,
                        style: const TextStyle(color: AppColors.error)),
                  ),
                if (provider.candidates.isNotEmpty) _filterChips(provider),
                Expanded(child: _candidateList(provider)),
                if (provider.candidates.isNotEmpty) _importBar(provider),
              ],
            ),
    );
  }

  Widget _unsupported(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.sms_failed_outlined,
                size: 56, color: AppColors.outline),
            const SizedBox(height: 16),
            Text('Not available here',
                style: Theme.of(context).textTheme.headlineMedium,
                textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(
              'Reading SMS to auto-add expenses only works on the Android app.',
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _autoSyncCard(SmsSyncProvider provider) {
    return SwitchListTile(
      value: provider.autoSync,
      onChanged: (v) => provider.setAutoSync(v),
      activeColor: AppColors.secondary,
      title: const Text('Background auto-sync'),
      subtitle: const Text(
          'Auto-add debit expenses from new bank SMS while app is open.'),
      secondary: const Icon(Icons.sync, color: AppColors.primary),
    );
  }

  Widget _scanBar(SmsSyncProvider provider) {
    final scanLabel = provider.isFirstScan ? 'Scan All' : 'Scan New';
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  provider.candidates.isEmpty
                      ? provider.isFirstScan
                          ? 'First scan reads all bank messages.'
                          : 'Scan for new messages since last sync.'
                      : '${provider.candidates.length} found · ${provider.selectedCount} selected',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
              ElevatedButton.icon(
                onPressed: provider.loading ? null : () => provider.scan(),
                icon: const Icon(Icons.search, size: 18),
                label: Text(scanLabel),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _filterChips(SmsSyncProvider provider) {
    final debits =
        provider.candidates.where((c) => c.type == SmsType.debit).length;
    final credits =
        provider.candidates.where((c) => c.type == SmsType.credit).length;
    final transfers =
        provider.candidates.where((c) => c.type == SmsType.transfer).length;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _chip('All', provider.candidates.length, null),
            const SizedBox(width: 8),
            _chip('Debits', debits, SmsType.debit),
            const SizedBox(width: 8),
            _chip('Credits', credits, SmsType.credit),
            const SizedBox(width: 8),
            _chip('Transfers', transfers, SmsType.transfer),
          ],
        ),
      ),
    );
  }

  Widget _chip(String label, int count, SmsType? type) {
    final active = _filter == type;
    return FilterChip(
      label: Text('$label ($count)'),
      selected: active,
      onSelected: (_) => setState(() => _filter = active ? null : type),
      selectedColor: AppColors.secondaryContainer,
      checkmarkColor: AppColors.secondary,
      side: BorderSide(
          color: active ? AppColors.secondary : AppColors.outlineVariant),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    );
  }

  Widget _candidateList(SmsSyncProvider provider) {
    final list = _filtered(provider.candidates);
    if (list.isEmpty) return const SizedBox.shrink();

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      itemCount: list.length,
      separatorBuilder: (_, __) => const SizedBox(height: 4),
      itemBuilder: (_, i) => _candidateTile(provider, list[i]),
    );
  }

  Widget _importBar(SmsSyncProvider provider) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: provider.loading || provider.selectedCount == 0
                ? null
                : _import,
            child: Text('Import ${provider.selectedCount} expense(s)'),
          ),
        ),
      ),
    );
  }

  Widget _candidateTile(SmsSyncProvider provider, SmsCandidate c) {
    final isSelected = provider.isSelected(c);
    final dateStr = DateFormat('dd MMM, hh:mm a').format(c.date);

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: isSelected
            ? const BorderSide(color: AppColors.secondary, width: 1.5)
            : BorderSide.none,
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => provider.toggle(c),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Checkbox
              SizedBox(
                width: 24,
                height: 24,
                child: Checkbox(
                  value: isSelected,
                  onChanged: (_) => provider.toggle(c),
                  activeColor: AppColors.secondary,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(4)),
                  visualDensity: VisualDensity.compact,
                ),
              ),
              const SizedBox(width: 12),
              // Content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Top row: amount + type badge
                    Row(
                      children: [
                        Text(
                          _currency.format(c.amount),
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                            color: c.type == SmsType.credit
                                ? AppColors.secondary
                                : AppColors.onSurface,
                          ),
                        ),
                        const SizedBox(width: 8),
                        _typeBadge(c.type),
                        const Spacer(),
                        if (c.aiCategory != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.secondaryContainer
                                  .withValues(alpha: 0.4),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              c.displayCategory,
                              style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.secondary),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    // Merchant
                    Text(
                      c.displayMerchant,
                      style: const TextStyle(
                          fontWeight: FontWeight.w600, fontSize: 14),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    // Account + date row
                    Row(
                      children: [
                        if (c.accountNumber != null) ...[
                          Icon(Icons.account_balance,
                              size: 12, color: AppColors.outline),
                          const SizedBox(width: 3),
                          Text(
                            'A/C ••${c.accountNumber}',
                            style: TextStyle(
                                fontSize: 11, color: AppColors.outline),
                          ),
                          const SizedBox(width: 10),
                        ],
                        Icon(Icons.access_time,
                            size: 12, color: AppColors.outline),
                        const SizedBox(width: 3),
                        Text(dateStr,
                            style: TextStyle(
                                fontSize: 11, color: AppColors.outline)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    // SMS body preview
                    Text(
                      c.body,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: AppColors.outline),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _typeBadge(SmsType type) {
    final (label, color, bg) = switch (type) {
      SmsType.debit => ('Debit', AppColors.error, AppColors.error.withValues(alpha: 0.1)),
      SmsType.credit => ('Credit', AppColors.secondary, AppColors.secondary.withValues(alpha: 0.1)),
      SmsType.transfer => ('Transfer', AppColors.outline, AppColors.outline.withValues(alpha: 0.1)),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style:
            TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: color),
      ),
    );
  }
}
