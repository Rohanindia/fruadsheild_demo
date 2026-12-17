import 'package:material_ui/material_ui.dart';

import '../models/transaction.dart';

/// Colored pill badge displaying a transaction's [RiskLevel].
class RiskBadge extends StatelessWidget {
  const RiskBadge({
    required this.riskLevel,
    super.key,
  });

  final RiskLevel riskLevel;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: riskLevel.backgroundColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        riskLevel.label,
        style: TextStyle(
          color: riskLevel.foregroundColor,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
