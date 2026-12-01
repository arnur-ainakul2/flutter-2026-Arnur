import 'package:flutter_test/flutter_test.dart';
import 'package:tripbook/features/trips/trip_validation.dart';

void main() {
  test('country is required and trimmed', () {
    expect(validateCountry('  '), 'Country is required');
    expect(validateCountry('Japan'), isNull);
  });

  test('budget must be a non-negative number', () {
    expect(validateBudget('abc'), 'Budget must be a number');
    expect(validateBudget('-1'), 'Budget cannot be negative');
    expect(validateBudget('0'), isNull);
    expect(validateBudget('2400'), isNull);
  });

  test('start must not be after the end', () {
    final start = DateTime(2026, 4, 10);
    expect(validateStartDate(start, DateTime(2026, 4, 1)), isNotNull);
    expect(validateStartDate(DateTime(2026, 4, 1), start), isNull);
  });

  test('end must be after the start, not equal', () {
    final start = DateTime(2026, 4, 1);
    expect(validateEndDate(start, start), isNotNull);
    expect(validateEndDate(start, DateTime(2026, 4, 2)), isNull);
  });
}
