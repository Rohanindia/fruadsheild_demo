import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/risk_assessment.dart';
import '../../models/risk_input.dart';
import '../../models/transaction.dart';
import '../../providers/transaction_provider.dart';
import '../../providers/user_provider.dart';
import '../../services/api/api_client.dart';
import '../../services/risk_assessment_service.dart';
import '../../theme/app_colors.dart';
import '../../utils/validators.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/primary_button.dart';
import 'risk_result_screen.dart';

/// Check Risk tab allowing the user to submit transaction details for risk
/// assessment through the abstract [RiskAssessmentService].
class CheckRiskScreen extends StatefulWidget {
  const CheckRiskScreen({super.key});

  @override
  State<CheckRiskScreen> createState() => _CheckRiskScreenState();
}

class _CheckRiskScreenState extends State<CheckRiskScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  late final TextEditingController _hourController;
  late final TextEditingController _balanceController;

  TransactionType? _selectedType;
  bool _isAnalysing = false;

  @override
  void initState() {
    super.initState();
    _amountController = TextEditingController();
    _hourController = TextEditingController();
    _balanceController = TextEditingController();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _hourController.dispose();
    _balanceController.dispose();
    super.dispose();
  }

  void _clearForm() {
    _formKey.currentState?.reset();
    _amountController.clear();
    _hourController.clear();
    _balanceController.clear();
    setState(() {
      _selectedType = null;
    });
  }

  OutlineInputBorder _buildDropdownBorder(Color color, {double width = 1}) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: color, width: width),
    );
  }

  Future<void> _handleAnalyse() async {
    if (_isAnalysing) {
      return;
    }

    final bool isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid || _selectedType == null) {
      return;
    }

    FocusScope.of(context).unfocus();

    final RiskInput input = RiskInput(
      type: _selectedType!,
      amount: double.parse(_amountController.text.trim()),
      hourOfDay: int.parse(_hourController.text.trim()),
      senderBalanceBefore: double.parse(_balanceController.text.trim()),
    );

    setState(() {
      _isAnalysing = true;
    });

    final RiskAssessmentService riskService =
        context.read<RiskAssessmentService>();
    final TransactionProvider txProvider = context.read<TransactionProvider>();

    try {
      final RiskAssessment assessment = await riskService.assess(input);

      // The backend saves every assessment; show it in history and alerts now.
      if (assessment.isSaved) {
        await txProvider.addTransaction(input, assessment);
      }

      if (!mounted) {
        return;
      }

      setState(() {
        _isAnalysing = false;
      });

      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (BuildContext context) => RiskResultScreen(
            input: input,
            assessment: assessment,
            onSaved: _clearForm,
          ),
        ),
      );

      // Saved by the backend during assessment, so start a fresh form.
      if (assessment.isSaved && mounted) {
        _clearForm();
      }
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isAnalysing = false;
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              error is ApiException
                  ? error.message
                  : 'Unable to analyse transaction right now.',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isDemo = context.select<UserProvider, bool>(
      (UserProvider provider) => provider.isDemo,
    );

    return Scaffold(
      backgroundColor: AppColors.subtleBlueBackground,
      appBar: AppBar(
        title: const Text('Check Risk'),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.navySecondary,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              isDemo ? 'Demo rules' : 'ML model',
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
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Assess Transaction Risk',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    isDemo
                        ? 'Enter simulated or historical transaction fields to preview a demo risk estimate.'
                        : 'Enter the transaction details. The trained model scores the risk and the result is saved to your history.',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            DropdownButtonFormField<TransactionType>(
                              initialValue: _selectedType,
                              decoration: InputDecoration(
                                labelText: 'Transaction Type',
                                labelStyle: const TextStyle(
                                  color: AppColors.textSecondary,
                                ),
                                filled: true,
                                fillColor: AppColors.white,
                                prefixIcon: const Icon(
                                  Icons.category_outlined,
                                  color: AppColors.textSecondary,
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 16,
                                ),
                                border: _buildDropdownBorder(
                                  AppColors.borderSubtle,
                                ),
                                enabledBorder: _buildDropdownBorder(
                                  AppColors.borderSubtle,
                                ),
                                focusedBorder: _buildDropdownBorder(
                                  AppColors.navyPrimary,
                                  width: 1.6,
                                ),
                                errorBorder: _buildDropdownBorder(
                                  AppColors.fraudRed,
                                ),
                                focusedErrorBorder: _buildDropdownBorder(
                                  AppColors.fraudRed,
                                  width: 1.6,
                                ),
                                errorStyle: const TextStyle(
                                  color: AppColors.fraudRed,
                                  fontSize: 12,
                                ),
                              ),
                              hint: const Text(
                                'Select type',
                                style: TextStyle(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              items: TransactionType.values
                                  .map(
                                    (TransactionType type) =>
                                        DropdownMenuItem<TransactionType>(
                                          value: type,
                                          child: Row(
                                            children: [
                                              Icon(
                                                type.icon,
                                                size: 18,
                                                color: AppColors.navyPrimary,
                                              ),
                                              const SizedBox(width: 10),
                                              Text(
                                                type.label,
                                                style: const TextStyle(
                                                  color: AppColors.textPrimary,
                                                  fontSize: 15,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                  )
                                  .toList(),
                              onChanged: _isAnalysing
                                  ? null
                                  : (TransactionType? value) {
                                      setState(() {
                                        _selectedType = value;
                                      });
                                    },
                              validator: (TransactionType? value) {
                                if (value == null) {
                                  return 'Please select a transaction type.';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),
                            AppTextField(
                              controller: _amountController,
                              label: 'Amount',
                              hintText: 'e.g. 25000',
                              prefixIcon: Icons.currency_rupee_rounded,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              textInputAction: TextInputAction.next,
                              enabled: !_isAnalysing,
                              inputFormatters: [
                                FilteringTextInputFormatter.allow(
                                  RegExp(r'^\d*\.?\d{0,2}'),
                                ),
                              ],
                              validator: validateAmount,
                            ),
                            const SizedBox(height: 16),
                            AppTextField(
                              controller: _hourController,
                              label: 'Hour of Day (0-23)',
                              hintText: 'e.g. 14',
                              prefixIcon: Icons.schedule_rounded,
                              keyboardType: TextInputType.number,
                              textInputAction: TextInputAction.next,
                              enabled: !_isAnalysing,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              validator: validateHourOfDay,
                            ),
                            const SizedBox(height: 16),
                            AppTextField(
                              controller: _balanceController,
                              label: 'Sender Balance Before Transaction',
                              hintText: 'e.g. 50000',
                              prefixIcon: Icons.account_balance_wallet_outlined,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              textInputAction: TextInputAction.done,
                              enabled: !_isAnalysing,
                              inputFormatters: [
                                FilteringTextInputFormatter.allow(
                                  RegExp(r'^\d*\.?\d{0,2}'),
                                ),
                              ],
                              validator: validateBalance,
                              onFieldSubmitted: (_) => _handleAnalyse(),
                            ),
                            const SizedBox(height: 16),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.subtleBlueBackground,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: AppColors.borderSubtle,
                                ),
                              ),
                              child: const Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    Icons.info_outline_rounded,
                                    size: 16,
                                    color: AppColors.navyPrimary,
                                  ),
                                  SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Fields are provisional and will be finalised after model training',
                                      style: TextStyle(
                                        color: AppColors.textSecondary,
                                        fontSize: 12,
                                        height: 1.35,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 20),
                            PrimaryButton(
                              label: 'Analyse',
                              isLoading: _isAnalysing,
                              onPressed: _handleAnalyse,
                            ),
                          ],
                        ),
                      ),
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
}
