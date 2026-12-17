import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/admin_models.dart';
import '../../models/transaction.dart';
import '../../models/transaction_analytics.dart';
import '../../services/admin_service.dart';
import '../../theme/app_colors.dart';
import '../../utils/formatters.dart';
import '../../widgets/risk_badge.dart';
import '../../widgets/risk_distribution_chart_card.dart';
import '../../widgets/section_header.dart';
import '../../widgets/transaction_type_bar_chart_card.dart';
import 'admin_widgets.dart';

/// Administrator console (ADMIN role only): system-wide statistics, the
/// review queue across all users, the user list, and the live model's
/// measured test performance.
class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AdminService? service = context.read<AdminService?>();
    if (service == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Admin Console')),
        body: const AdminMessage(
          icon: Icons.cloud_off_outlined,
          message: 'The admin console needs the backend. It is not available in demo mode.',
        ),
      );
    }

    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Admin Console'),
          bottom: const TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            labelColor: AppColors.white,
            unselectedLabelColor: AppColors.textOnNavyMuted,
            indicatorColor: AppColors.white,
            dividerColor: AppColors.transparent,
            tabs: [
              Tab(text: 'Overview'),
              Tab(text: 'Review queue'),
              Tab(text: 'Users'),
              Tab(text: 'Model'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _OverviewTab(service: service),
            _ReviewQueueTab(service: service),
            _UsersTab(service: service),
            _ModelTab(service: service),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Overview
// ---------------------------------------------------------------------------

class _OverviewTab extends StatefulWidget {
  const _OverviewTab({required this.service});

  final AdminService service;

  @override
  State<_OverviewTab> createState() => _OverviewTabState();
}

class _OverviewTabState extends State<_OverviewTab>
    with AutomaticKeepAliveClientMixin {
  late Future<AdminStats> _future;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _future = widget.service.fetchStats();
  }

  Future<void> _reload() async {
    final Future<AdminStats> next = widget.service.fetchStats();
    setState(() {
      _future = next;
    });
    await next.catchError((Object _) => _emptyStats);
  }

  static const AdminStats _emptyStats = AdminStats(
    totalUsers: 0,
    totalTransactions: 0,
    lowRisk: 0,
    mediumRisk: 0,
    highRisk: 0,
    unreviewedHighRisk: 0,
    highRiskRate: 0,
    byType: <TransactionType, int>{},
    last7Days: <DailyCount>[],
  );

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return AdminFutureView<AdminStats>(
      future: _future,
      onRetry: _reload,
      builder: (BuildContext context, AdminStats stats) {
        final TransactionAnalytics analytics = TransactionAnalytics(
          total: stats.totalTransactions,
          countByRisk: <RiskLevel, int>{
            RiskLevel.low: stats.lowRisk,
            RiskLevel.medium: stats.mediumRisk,
            RiskLevel.high: stats.highRisk,
          },
          reviewedCount: 0,
          reviewedPercentage: 0,
          countByType: <TransactionType, int>{
            for (final TransactionType type in TransactionType.values)
              type: stats.byType[type] ?? 0,
          },
          totalAmountByType: <TransactionType, double>{
            for (final TransactionType type in TransactionType.values) type: 0,
          },
        );

        return RefreshIndicator(
          onRefresh: _reload,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              AdminKpiGrid(
                items: [
                  AdminKpi(
                    label: 'Users',
                    value: '${stats.totalUsers}',
                    icon: Icons.people_alt_outlined,
                    color: AppColors.navyPrimary,
                  ),
                  AdminKpi(
                    label: 'Assessed',
                    value: '${stats.totalTransactions}',
                    icon: Icons.receipt_long_outlined,
                    color: AppColors.navyPrimary,
                  ),
                  AdminKpi(
                    label: 'High risk',
                    value: '${stats.highRisk}',
                    caption:
                        '${(stats.highRiskRate * 100).toStringAsFixed(1)}% of all',
                    icon: Icons.warning_amber_rounded,
                    color: AppColors.fraudRed,
                  ),
                  AdminKpi(
                    label: 'High risk to review',
                    value: '${stats.unreviewedHighRisk}',
                    icon: Icons.fact_check_outlined,
                    color: AppColors.warningAmber,
                  ),
                ],
              ),
              const SizedBox(height: 24),
              const SectionHeader(
                title: 'Last 7 days',
                subtitle: 'Transactions assessed per day (UTC)',
              ),
              const SizedBox(height: 12),
              DailyTrendChartCard(days: stats.last7Days),
              const SizedBox(height: 24),
              const SectionHeader(
                title: 'Risk distribution',
                subtitle: 'All users, all time',
              ),
              const SizedBox(height: 12),
              if (stats.totalTransactions == 0)
                const AdminMessage(
                  icon: Icons.inbox_outlined,
                  message: 'No transactions have been assessed yet.',
                )
              else ...[
                RiskDistributionChartCard(analytics: analytics),
                const SizedBox(height: 24),
                const SectionHeader(
                  title: 'By transaction type',
                  subtitle: 'All users, all time',
                ),
                const SizedBox(height: 12),
                TransactionTypeBarChartCard(analytics: analytics),
              ],
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Review queue
// ---------------------------------------------------------------------------

enum _QueueFilter { toReview, highRisk, all }

class _ReviewQueueTab extends StatefulWidget {
  const _ReviewQueueTab({required this.service});

  final AdminService service;

  @override
  State<_ReviewQueueTab> createState() => _ReviewQueueTabState();
}

class _ReviewQueueTabState extends State<_ReviewQueueTab>
    with AutomaticKeepAliveClientMixin {
  _QueueFilter _filter = _QueueFilter.toReview;
  late Future<List<AdminTransaction>> _future;
  final Set<String> _busyIds = <String>{};

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<AdminTransaction>> _load() async {
    switch (_filter) {
      case _QueueFilter.toReview:
        final List<AdminTransaction> unreviewed = await widget.service
            .fetchTransactions(reviewed: false);
        return unreviewed
            .where(
              (AdminTransaction t) => t.transaction.riskLevel != RiskLevel.low,
            )
            .toList();
      case _QueueFilter.highRisk:
        return widget.service.fetchTransactions(riskLevel: RiskLevel.high);
      case _QueueFilter.all:
        return widget.service.fetchTransactions();
    }
  }

  Future<void> _reload() async {
    final Future<List<AdminTransaction>> next = _load();
    setState(() {
      _future = next;
    });
    await next.catchError((Object _) => <AdminTransaction>[]);
  }

  void _setFilter(_QueueFilter filter) {
    if (filter == _filter) {
      return;
    }
    _filter = filter;
    _reload();
  }

  Future<void> _toggleReviewed(AdminTransaction item) async {
    final String id = item.transaction.id;
    setState(() {
      _busyIds.add(id);
    });
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    try {
      await widget.service.setReviewed(id, !item.transaction.reviewed);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              item.transaction.reviewed
                  ? '$id marked as not reviewed'
                  : '$id marked as reviewed',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      await _reload();
    } catch (error) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('$error'),
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppColors.fraudRed,
          ),
        );
    } finally {
      if (mounted) {
        setState(() {
          _busyIds.remove(id);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _filterChip('To review', _QueueFilter.toReview),
              _filterChip('High risk', _QueueFilter.highRisk),
              _filterChip('All', _QueueFilter.all),
            ],
          ),
        ),
        Expanded(
          child: AdminFutureView<List<AdminTransaction>>(
            future: _future,
            onRetry: _reload,
            builder: (BuildContext context, List<AdminTransaction> items) {
              if (items.isEmpty) {
                return RefreshIndicator(
                  onRefresh: _reload,
                  child: ListView(
                    children: const [
                      SizedBox(height: 40),
                      AdminMessage(
                        icon: Icons.task_alt_rounded,
                        message: 'Nothing here. Every flagged transaction has been reviewed.',
                      ),
                    ],
                  ),
                );
              }
              return RefreshIndicator(
                onRefresh: _reload,
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  itemCount: items.length,
                  separatorBuilder: (BuildContext context, int index) =>
                      const SizedBox(height: 10),
                  itemBuilder: (BuildContext context, int index) {
                    final AdminTransaction item = items[index];
                    return _QueueTile(
                      item: item,
                      busy: _busyIds.contains(item.transaction.id),
                      onToggleReviewed: () => _toggleReviewed(item),
                    );
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _filterChip(String label, _QueueFilter value) {
    final bool selected = _filter == value;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => _setFilter(value),
      selectedColor: AppColors.navyPrimary,
      backgroundColor: AppColors.white,
      side: const BorderSide(color: AppColors.borderSubtle),
      showCheckmark: false,
      labelStyle: TextStyle(
        color: selected ? AppColors.white : AppColors.textPrimary,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

class _QueueTile extends StatelessWidget {
  const _QueueTile({
    required this.item,
    required this.busy,
    required this.onToggleReviewed,
  });

  final AdminTransaction item;
  final bool busy;
  final VoidCallback onToggleReviewed;

  @override
  Widget build(BuildContext context) {
    final Transaction tx = item.transaction;
    final double? score = tx.riskScore;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: tx.riskLevel.backgroundColor,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    tx.type.icon,
                    color: tx.riskLevel.foregroundColor,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${tx.type.label} · ${formatAmount(tx.amount)}',
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${tx.id} · ${formatTransactionDate(tx.dateTime)}',
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                RiskBadge(riskLevel: tx.riskLevel),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(
                  Icons.person_outline_rounded,
                  size: 16,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '${item.userName} (${item.userEmail})',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ),
                if (score != null)
                  Text(
                    'p = ${(score * 100).toStringAsFixed(1)}%',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: busy
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : TextButton.icon(
                      onPressed: onToggleReviewed,
                      icon: Icon(
                        tx.reviewed
                            ? Icons.undo_rounded
                            : Icons.check_circle_outline_rounded,
                        size: 18,
                      ),
                      label: Text(
                        tx.reviewed ? 'Mark not reviewed' : 'Mark reviewed',
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Users
// ---------------------------------------------------------------------------

class _UsersTab extends StatefulWidget {
  const _UsersTab({required this.service});

  final AdminService service;

  @override
  State<_UsersTab> createState() => _UsersTabState();
}

class _UsersTabState extends State<_UsersTab>
    with AutomaticKeepAliveClientMixin {
  late Future<List<AdminUser>> _future;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _future = widget.service.fetchUsers();
  }

  Future<void> _reload() async {
    final Future<List<AdminUser>> next = widget.service.fetchUsers();
    setState(() {
      _future = next;
    });
    await next.catchError((Object _) => <AdminUser>[]);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return AdminFutureView<List<AdminUser>>(
      future: _future,
      onRetry: _reload,
      builder: (BuildContext context, List<AdminUser> users) {
        return RefreshIndicator(
          onRefresh: _reload,
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: users.length,
            separatorBuilder: (BuildContext context, int index) =>
                      const SizedBox(height: 10),
            itemBuilder: (BuildContext context, int index) {
              final AdminUser user = users[index];
              return Card(
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  leading: CircleAvatar(
                    backgroundColor: AppColors.infoBlueSoft,
                    foregroundColor: AppColors.navyPrimary,
                    child: Text(initialsOf(user.fullName)),
                  ),
                  title: Row(
                    children: [
                      Flexible(
                        child: Text(
                          user.fullName,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (user.isAdmin) ...[
                        const SizedBox(width: 8),
                        const AdminPill(label: 'ADMIN'),
                      ],
                    ],
                  ),
                  subtitle: Text(
                    '${user.email}\n'
                    '${user.transactionCount} assessed · ${user.highRiskCount} high risk',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                  isThreeLine: true,
                ),
              );
            },
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Model
// ---------------------------------------------------------------------------

class _ModelTab extends StatefulWidget {
  const _ModelTab({required this.service});

  final AdminService service;

  @override
  State<_ModelTab> createState() => _ModelTabState();
}

class _ModelTabState extends State<_ModelTab>
    with AutomaticKeepAliveClientMixin {
  late Future<ModelInfo> _future;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _future = widget.service.fetchModelInfo();
  }

  Future<void> _reload() async {
    final Future<ModelInfo> next = widget.service.fetchModelInfo();
    setState(() {
      _future = next;
    });
    await next.catchError(
      (Object _) => const ModelInfo(modelName: 'unavailable'),
    );
  }

  String _pct(double value, {int digits = 2}) =>
      '${(value * 100).toStringAsFixed(digits)}%';

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return AdminFutureView<ModelInfo>(
      future: _future,
      onRetry: _reload,
      builder: (BuildContext context, ModelInfo info) {
        final ModelTestMetrics? m = info.metrics;
        return RefreshIndicator(
          onRefresh: _reload,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              ModelHeroCard(info: info),
              const SizedBox(height: 24),
              if (m == null)
                const AdminMessage(
                  icon: Icons.info_outline_rounded,
                  message:
                      'No test metrics: the backend is using the demo-stub rules, which were never evaluated. Start the Python ML service and set FRAUDSHIELD_ML_MODE=http.',
                )
              else ...[
                SectionHeader(
                  title: 'Measured on the test set',
                  subtitle: info.testRows == null
                      ? 'Held-out PaySim transactions'
                      : '${info.testRows} held-out PaySim transactions '
                            '(${info.testFraudRows} fraud), never used for training',
                ),
                const SizedBox(height: 12),
                AdminKpiGrid(
                  items: [
                    AdminKpi(
                      label: 'Precision',
                      value: _pct(m.precision),
                      caption: 'Flags that were fraud',
                      icon: Icons.gps_fixed_rounded,
                      color: AppColors.navyPrimary,
                    ),
                    AdminKpi(
                      label: 'Recall',
                      value: _pct(m.recall),
                      caption: 'Frauds caught',
                      icon: Icons.radar_rounded,
                      color: AppColors.navyPrimary,
                    ),
                    AdminKpi(
                      label: 'F1 score',
                      value: m.f1.toStringAsFixed(4),
                      caption: 'Balance of both',
                      icon: Icons.balance_rounded,
                      color: AppColors.navyPrimary,
                    ),
                    AdminKpi(
                      label: 'False-positive rate',
                      value: _pct(m.falsePositiveRate, digits: 4),
                      caption: 'Legitimate flagged',
                      icon: Icons.notifications_off_outlined,
                      color: AppColors.navyPrimary,
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                const SectionHeader(
                  title: 'Confusion matrix',
                  subtitle: 'At the high-risk threshold',
                ),
                const SizedBox(height: 12),
                ConfusionMatrixCard(metrics: m),
              ],
              const SizedBox(height: 16),
              const AdminMessage(
                icon: Icons.science_outlined,
                message:
                    'PaySim is synthetic data. Real bank or UPI transactions would score lower. A high-risk result is not proof of fraud.',
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }
}
