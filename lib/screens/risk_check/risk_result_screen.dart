import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/risk_assessment.dart';
import '../../models/risk_input.dart';
import '../../models/transaction.dart';
import '../../providers/transaction_provider.dart';
import '../../theme/app_colors.dart';
import '../../utils/formatters.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/section_header.dart';

/// Displays the risk assessment result for a submitted [RiskInput]: from the
/// trained ML model when the backend is connected, or from demo rules.
class RiskResultScreen extends StatefulWidget {
  const RiskResultScreen({
    required this.input,
    required this.assessment,
    this.onSaved,
    super.key,
  });

  final RiskInput input;
  final RiskAssessment assessment;
  final VoidCallback? onSaved;

  @override
  State<RiskResultScreen> createState() => _RiskResultScreenState();
}

class _RiskResultScreenState extends State<RiskResultScreen> {
  String? _savedTransactionId;
  bool _isSaving = false;

  bool get _isSaved => _savedTransactionId != null;

  /// True when a trained model (not the demo rules) produced this result.
  bool get _isModelResult {
    final String? name = widget.assessment.modelName;
    return name != null && name != 'demo-stub';
  }

  String get _sourceNote {
    if (!_isModelResult) {
      return 'Demo estimate. Not the machine-learning model.';
    }
    final double? p = widget.assessment.probability;
    final String probability = p == null
        ? ''
        : ' · fraud probability ${(p * 100).toStringAsFixed(1)}%';
    return 'Model ${widget.assessment.modelName}$probability';
  }

  @override
  void initState() {
    super.initState();
    // With the backend connected, the assessment is already saved to history.
    _savedTransactionId = widget.assessment.savedTransaction?.id;
  }

  Future<void> _saveToHistory() async {
    if (_isSaved || _isSaving) {
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final Transaction created = await context
          .read<TransactionProvider>()
          .addTransaction(widget.input, widget.assessment);

      if (!mounted) {
        return;
      }

      setState(() {
        _isSaving = false;
        _savedTransactionId = created.id;
      });

      widget.onSaved?.call();

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Saved ${created.id} to history'),
            behavior: SnackBarBehavior.floating,
          ),
        );
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isSaving = false;
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Could not save transaction. Please try again.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final RiskLevel level = widget.assessment.level;
    final String levelTitle = '${level.label} Risk';

    return Scaffold(
      backgroundColor: AppColors.subtleBlueBackground,
      appBar: AppBar(
        title: const Text('Risk Result'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.infoBlueSoft,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.borderSubtle),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          _isModelResult
                              ? Icons.psychology_outlined
                              : Icons.science_outlined,
                          size: 18,
                          color: AppColors.navyPrimary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _sourceNote,
                            style: const TextStyle(
                              color: AppColors.navyPrimary,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: level.backgroundColor,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: level.foregroundColor.withValues(alpha: 0.45),
                        width: 1.5,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.white.withValues(alpha: 0.75),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Icon(
                                level == RiskLevel.low
                                    ? Icons.verified_user_rounded
                                    : Icons.warning_amber_rounded,
                                color: level.foregroundColor,
                                size: 30,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    levelTitle,
                                    style: TextStyle(
                                      color: level.foregroundColor,
                                      fontSize: 24,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.3,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${widget.input.type.label} • ${formatAmount(widget.input.amount)}',
                                    style: const TextStyle(
                                      color: AppColors.textPrimary,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          widget.assessment.explanation,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 14,
                            height: 1.45,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _InputPill(
                              label: 'Hour: ${widget.input.hourOfDay}:00',
                            ),
                            _InputPill(
                              label:
                                  'Balance: ${formatAmount(widget.input.senderBalanceBefore)}',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  SectionHeader(
                    title: _isModelResult ? 'Warning indicators' : 'Rule indicators',
                    subtitle: _isModelResult
                        ? 'What the model saw in this transaction.'
                        : 'Demo estimate. Not the machine-learning model.',
                  ),
                  const SizedBox(height: 10),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      child: Column(
                        children: [
                          for (
                            int i = 0;
                            i < widget.assessment.indicators.length;
                            i++
                          ) ...[
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: Icon(
                                      Icons.circle,
                                      size: 8,
                                      color: level.foregroundColor,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      widget.assessment.indicators[i],
                                      style: const TextStyle(
                                        color: AppColors.textPrimary,
                                        fontSize: 14,
                                        height: 1.4,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (i < widget.assessment.indicators.length - 1)
                              const Divider(
                                height: 1,
                                color: AppColors.borderSubtle,
                              ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Card(
                    color: AppColors.white,
                    child: const Padding(
                      padding: EdgeInsets.all(14),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.info_outline_rounded,
                            size: 18,
                            color: AppColors.navyPrimary,
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'A high-risk result indicates potentially suspicious activity. It does not prove fraud.',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 13,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  PrimaryButton(
                    label: _isSaved
                        ? 'Saved ($_savedTransactionId)'
                        : 'Save to history',
                    isLoading: _isSaving,
                    onPressed: (_isSaved || _isSaving) ? null : _saveToHistory,
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.navyPrimary,
                        side: const BorderSide(
                          color: AppColors.navyPrimary,
                          width: 1.4,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'Check another',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _InputPill extends StatelessWidget {
  const _InputPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.white.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: AppColors.textPrimary,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
