/// Plain validation helper functions used across FraudShield forms.
library;

final RegExp _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

/// Validates that [value] is non-empty and at least 2 characters long.
String? validateFullName(String? value) {
  final String trimmed = value?.trim() ?? '';
  if (trimmed.isEmpty) {
    return 'Please enter your full name.';
  }
  if (trimmed.length < 2) {
    return 'Name must be at least 2 characters long.';
  }
  return null;
}

/// Validates that [value] is non-empty and matches a standard email format.
String? validateEmail(String? value) {
  final String trimmed = value?.trim() ?? '';
  if (trimmed.isEmpty) {
    return 'Please enter your email address.';
  }
  if (!_emailRegex.hasMatch(trimmed)) {
    return 'Please enter a valid email address.';
  }
  return null;
}

/// Validates that [value] is non-empty and at least 8 characters long.
String? validatePassword(String? value) {
  if (value == null || value.isEmpty) {
    return 'Please enter your password.';
  }
  if (value.length < 8) {
    return 'Password must be at least 8 characters long.';
  }
  return null;
}

/// Validates that [value] is non-empty and matches [password].
String? validateConfirmPassword(String? value, String password) {
  if (value == null || value.isEmpty) {
    return 'Please confirm your password.';
  }
  if (value != password) {
    return 'Passwords do not match.';
  }
  return null;
}

/// Validates that [value] is a valid number strictly greater than 0.
String? validateAmount(String? value) {
  final String trimmed = value?.trim() ?? '';
  if (trimmed.isEmpty) {
    return 'Please enter an amount.';
  }
  final double? parsed = double.tryParse(trimmed);
  if (parsed == null) {
    return 'Please enter a valid numeric amount.';
  }
  if (parsed <= 0) {
    return 'Amount must be greater than 0.';
  }
  return null;
}

/// Validates that [value] is a whole hour from 0 to 23.
String? validateHourOfDay(String? value) {
  final String trimmed = value?.trim() ?? '';
  if (trimmed.isEmpty) {
    return 'Please enter the hour of day (0-23).';
  }
  final int? parsed = int.tryParse(trimmed);
  if (parsed == null) {
    return 'Hour must be a whole number from 0 to 23.';
  }
  if (parsed < 0 || parsed > 23) {
    return 'Hour must be between 0 and 23.';
  }
  return null;
}

/// Validates that [value] is a valid number greater than or equal to 0.
String? validateBalance(String? value) {
  final String trimmed = value?.trim() ?? '';
  if (trimmed.isEmpty) {
    return 'Please enter the sender balance.';
  }
  final double? parsed = double.tryParse(trimmed);
  if (parsed == null) {
    return 'Please enter a valid numeric balance.';
  }
  if (parsed < 0) {
    return 'Balance must be 0 or greater.';
  }
  return null;
}

/// Validates that [value] contains 10 to 13 digits (allowing spaces, dashes, or +).
String? validateMobile(String? value) {
  final String trimmed = value?.trim() ?? '';
  if (trimmed.isEmpty) {
    return 'Please enter your mobile number.';
  }
  if (!RegExp(r'^\+?[0-9\s\-]+$').hasMatch(trimmed)) {
    return 'Mobile number can only contain digits, spaces, or +.';
  }
  final String digitsOnly = trimmed.replaceAll(RegExp(r'[^0-9]'), '');
  if (digitsOnly.length < 10 || digitsOnly.length > 13) {
    return 'Please enter a valid mobile number (10-13 digits).';
  }
  return null;
}
