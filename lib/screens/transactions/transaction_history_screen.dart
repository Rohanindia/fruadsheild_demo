import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_mode.dart';
import '../../models/transaction.dart';
import '../../providers/transaction_provider.dart';
import '../../theme/app_colors.dart';
import '../../widgets/transaction_list_tile.dart';
import '../../widgets/transaction_state_gate.dart';
import 'transaction_details_screen.dart';

/// Displays sample transaction records from [TransactionProvider] with search
/// and risk-level filters.
class TransactionHistoryScreen extends StatefulWidget {
  const TransactionHistoryScreen({super.key});

  @override
  State<TransactionHistoryScreen> createState() =>
      _TransactionHistoryScreenState();
}

class _TransactionHistoryScreenState extends State<TransactionHistoryScreen> {
  late final TextEditingController _searchController;
  String _searchQuery = '';
  RiskLevel? _selectedRiskFilter;

  List<Transaction> _filterTransactions(List<Transaction> allTransactions) {
    final String normalizedQuery = _searchQuery.trim().toLowerCase();

    return allTransactions.where((Transaction tx) {
      final bool matchesRisk =
          _selectedRiskFilter == null || tx.riskLevel == _selectedRiskFilter;
      if (!matchesRisk) {
        return false;
      }

      if (normalizedQuery.isEmpty) {
        return true;
      }

      final bool matchesId = tx.id.toLowerCase().contains(normalizedQuery);
      final bool matchesTypeLabel =
          tx.type.label.toLowerCase().contains(normalizedQuery);
      final bool matchesTypeName =
          tx.type.name.toLowerCase().contains(normalizedQuery);
      return matchesId || matchesTypeLabel || matchesTypeName;
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _resetFilters() {
    _searchController.clear();
    setState(() {
      _searchQuery = '';
      _selectedRiskFilter = null;
    });
  }

  void _openDetails(Transaction transaction) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => TransactionDetailsScreen(
          transactionId: transaction.id,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final TransactionProvider provider = context.watch<TransactionProvider>();
    final List<Transaction> allTransactions = provider.transactions;
    final List<Transaction> filtered = _filterTransactions(allTransactions);

    return Scaffold(
      backgroundColor: AppColors.subtleBlueBackground,
      appBar: AppBar(
        title: const Text('Transactions'),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.navySecondary,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              AppMode.pick('Sample data', 'Live data'),
              style: const TextStyle(
                color: AppColors.white,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: TransactionStateGate(
          status: provider.status,
          errorMessage: provider.errorMessage,
          onRetry: provider.retry,
          child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (String value) {
                      setState(() {
                        _searchQuery = value;
                      });
                    },
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 14,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Search by ID (TXN-1002) or type (Transfer)...',
                      hintStyle: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 14,
                      ),
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: AppColors.textSecondary,
                      ),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              tooltip: 'Clear search',
                              onPressed: () {
                                _searchController.clear();
                                setState(() {
                                  _searchQuery = '';
                                });
                              },
                              icon: const Icon(
                                Icons.close_rounded,
                                color: AppColors.textSecondary,
                              ),
                            )
                          : null,
                      filled: true,
                      fillColor: AppColors.white,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: AppColors.borderSubtle,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: AppColors.borderSubtle,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: AppColors.navyPrimary,
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                ),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  child: Row(
                    children: [
                      _buildFilterChip(label: 'All', riskLevel: null),
                      const SizedBox(width: 8),
                      for (final RiskLevel level in RiskLevel.values) ...[
                        _buildFilterChip(label: level.label, riskLevel: level),
                        if (level != RiskLevel.values.last)
                          const SizedBox(width: 8),
                      ],
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
                  child: Text(
                    AppMode.pick(
                      'Sample data (illustrative records, not live ML predictions) • ${filtered.length} of ${allTransactions.length}',
                      'Your assessed transactions • ${filtered.length} of ${allTransactions.length}',
                    ),
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ),
                Expanded(
                  child: filtered.isEmpty
                      ? _EmptyTransactionsView(onReset: _resetFilters)
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                          itemCount: filtered.length,
                          itemBuilder: (BuildContext context, int index) {
                            final Transaction tx = filtered[index];
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: TransactionListTile(
                                transaction: tx,
                                onTap: () => _openDetails(tx),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
        ),
      ),
    );
  }

  Widget _buildFilterChip({
    required String label,
    required RiskLevel? riskLevel,
  }) {
    final bool isSelected = _selectedRiskFilter == riskLevel;

    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) {
        setState(() {
          _selectedRiskFilter = riskLevel;
        });
      },
      showCheckmark: false,
      selectedColor: AppColors.navyPrimary,
      backgroundColor: AppColors.white,
      side: BorderSide(
        color: isSelected ? AppColors.navyPrimary : AppColors.borderSubtle,
      ),
      labelStyle: TextStyle(
        color: isSelected ? AppColors.white : AppColors.textPrimary,
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

class _EmptyTransactionsView extends StatelessWidget {
  const _EmptyTransactionsView({required this.onReset});

  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.search_off_rounded,
                  size: 44,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(height: 12),
                const Text(
                  'No matching transactions',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Try adjusting your search query or risk level filter.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 14),
                TextButton(
                  onPressed: onReset,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.navyPrimary,
                  ),
                  child: const Text(
                    'Reset filters',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
