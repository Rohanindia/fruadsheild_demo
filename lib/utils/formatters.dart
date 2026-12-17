/// Pure Dart formatting helpers (no external date/number packages required).
library;

const List<String> _monthNames = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// Formats a numeric amount with thousand separators and 2 decimal places.
String formatAmount(double amount, {String currencySymbol = '₹'}) {
  final bool isNegative = amount < 0;
  final String fixed = amount.abs().toStringAsFixed(2);
  final List<String> parts = fixed.split('.');
  final String integerPart = parts[0];
  final String decimalPart = parts[1];

  final StringBuffer grouped = StringBuffer();
  for (int i = 0; i < integerPart.length; i++) {
    final int remaining = integerPart.length - i;
    if (i > 0 && remaining % 3 == 0) {
      grouped.write(',');
    }
    grouped.write(integerPart[i]);
  }

  final String sign = isNegative ? '-' : '';
  return '$sign$currencySymbol${grouped.toString()}.$decimalPart';
}

/// Formats a [DateTime] into a concise readable timestamp, e.g. `12 Dec 2026, 09:45`.
String formatTransactionDate(DateTime dateTime) {
  final String day = dateTime.day.toString().padLeft(2, '0');
  final String month = _monthNames[dateTime.month - 1];
  final String year = dateTime.year.toString();
  final String hour = dateTime.hour.toString().padLeft(2, '0');
  final String minute = dateTime.minute.toString().padLeft(2, '0');
  return '$day $month $year, $hour:$minute';
}
