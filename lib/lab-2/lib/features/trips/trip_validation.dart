/// Plain functions so each form rule has a unit test.
String? validateCountry(String? value) =>
    (value ?? '').trim().isEmpty ? 'Country is required' : null;

String? validateBudget(String? value) {
  final parsed = int.tryParse((value ?? '').trim());
  if (parsed == null) return 'Budget must be a number';
  if (parsed < 0) return 'Budget cannot be negative';
  return null;
}

String? validateStartDate(DateTime start, DateTime end) =>
    start.isAfter(end) ? 'Start must be before the end' : null;

String? validateEndDate(DateTime start, DateTime end) =>
    !end.isAfter(start) ? 'End must be after the start' : null;
