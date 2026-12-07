String? requiredText(String? value) =>
    value == null || value.trim().isEmpty ? 'Enter a value.' : null;

String? validNumber(String? value, {bool allowZero = false}) {
  final number = double.tryParse(value?.trim() ?? '');
  if (number == null ||
      !number.isFinite ||
      number < 0 ||
      (!allowZero && number == 0)) {
    return allowZero ? 'Enter zero or more.' : 'Enter a positive number.';
  }
  return null;
}
