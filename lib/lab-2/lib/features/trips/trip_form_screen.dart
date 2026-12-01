import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_exception.dart';
import '../../core/ui/state_views.dart';
import 'trip.dart';
import 'trip_validation.dart';
import 'trips_model.dart';

class TripFormScreen extends StatefulWidget {
  const TripFormScreen({
    super.key,
    this.trip,
    this.countryName,
    this.countryCode,
  });

  final Trip? trip;
  final String? countryName;
  final String? countryCode;

  @override
  State<TripFormScreen> createState() => _TripFormScreenState();
}

class _TripFormScreenState extends State<TripFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _dates = DateFormat('d MMM yyyy');

  late final TextEditingController _country;
  late final TextEditingController _budget;
  late final TextEditingController _notes;
  late final TextEditingController _start;
  late final TextEditingController _end;

  late DateTime _startDate;
  late DateTime _endDate;
  late int _rating;
  late TripStatus _status;
  late String _countryCode;

  bool _dirty = false;
  bool _saving = false;

  bool get _editing => widget.trip != null;

  @override
  void initState() {
    super.initState();
    final trip = widget.trip;
    _country = TextEditingController(
      text: trip?.countryName ?? widget.countryName ?? '',
    );
    _budget = TextEditingController(
      text: trip == null ? '' : trip.budget.toString(),
    );
    _notes = TextEditingController(text: trip?.notes ?? '');
    _startDate =
        trip?.startDate ??
        _dateOnly(DateTime.now().add(const Duration(days: 30)));
    _endDate = trip?.endDate ?? _startDate.add(const Duration(days: 7));
    _start = TextEditingController(text: _dates.format(_startDate));
    _end = TextEditingController(text: _dates.format(_endDate));
    _rating = trip?.rating ?? 3;
    _status = trip?.status ?? TripStatus.planned;
    _countryCode = trip?.countryCode ?? widget.countryCode ?? '';
  }

  @override
  void dispose() {
    _country.dispose();
    _budget.dispose();
    _notes.dispose();
    _start.dispose();
    _end.dispose();
    super.dispose();
  }

  static DateTime _dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  void _touch() {
    if (!_dirty) setState(() => _dirty = true);
  }

  Future<void> _pickDate({required bool start}) async {
    final initial = start ? _startDate : _endDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (start) {
        _startDate = _dateOnly(picked);
        _start.text = _dates.format(_startDate);
      } else {
        _endDate = _dateOnly(picked);
        _end.text = _dates.format(_endDate);
      }
      _dirty = true;
    });
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    final draft = Trip(
      id: widget.trip?.id ?? '',
      countryCode: _countryCode,
      countryName: _country.text.trim(),
      startDate: _startDate,
      endDate: _endDate,
      budget: int.tryParse(_budget.text.trim()) ?? 0,
      notes: _notes.text.trim(),
      rating: _rating,
      status: _status,
      createdAt: widget.trip?.createdAt ?? DateTime.now(),
    );
    try {
      final model = context.read<TripsModel>();
      final saved = _editing
          ? await model.update(draft)
          : await model.create(draft);
      if (!mounted) return;
      setState(() {
        _saving = false;
        _dirty = false;
      });
      Navigator.of(context).pop(saved);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(apiMessage(error))));
    }
  }

  Future<void> _confirmDiscard() async {
    if (_saving) return;
    final discard = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Discard this trip?'),
        content: const Text('The form has changes that are not saved.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Keep editing'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Discard'),
          ),
        ],
      ),
    );
    if (discard == true && mounted) {
      setState(() => _dirty = false);
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_dirty && !_saving,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_confirmDiscard());
      },
      child: Scaffold(
        appBar: AppBar(title: Text(_editing ? 'Edit trip' : 'New trip')),
        body: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextFormField(
                controller: _country,
                textInputAction: TextInputAction.next,
                onChanged: (_) => _touch(),
                onTapOutside: (_) => FocusScope.of(context).unfocus(),
                validator: validateCountry,
                decoration: const InputDecoration(
                  labelText: 'Country',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _start,
                readOnly: true,
                onTap: () => unawaited(_pickDate(start: true)),
                validator: (_) => validateStartDate(_startDate, _endDate),
                decoration: const InputDecoration(
                  labelText: 'Start date',
                  prefixIcon: Icon(Icons.event),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _end,
                readOnly: true,
                onTap: () => unawaited(_pickDate(start: false)),
                validator: (_) => validateEndDate(_startDate, _endDate),
                decoration: const InputDecoration(
                  labelText: 'End date',
                  prefixIcon: Icon(Icons.event_available),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _budget,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                onChanged: (_) => _touch(),
                onTapOutside: (_) => FocusScope.of(context).unfocus(),
                validator: validateBudget,
                decoration: const InputDecoration(
                  labelText: 'Budget',
                  prefixIcon: Icon(Icons.payments_outlined),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<int>(
                initialValue: _rating,
                decoration: const InputDecoration(
                  labelText: 'Rating',
                  prefixIcon: Icon(Icons.star_outline),
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (var star = 1; star <= 5; star++)
                    DropdownMenuItem(
                      value: star,
                      child: Text('$star ${star == 1 ? 'star' : 'stars'}'),
                    ),
                ],
                onChanged: (value) {
                  if (value == null) return;
                  setState(() => _rating = value);
                  _touch();
                },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<TripStatus>(
                initialValue: _status,
                decoration: const InputDecoration(
                  labelText: 'Status',
                  prefixIcon: Icon(Icons.flag_outlined),
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final status in TripStatus.values)
                    DropdownMenuItem(value: status, child: Text(status.label)),
                ],
                onChanged: (value) {
                  if (value == null) return;
                  setState(() => _status = value);
                  _touch();
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _notes,
                minLines: 3,
                maxLines: 5,
                textInputAction: TextInputAction.newline,
                onChanged: (_) => _touch(),
                onTapOutside: (_) => FocusScope.of(context).unfocus(),
                decoration: const InputDecoration(
                  labelText: 'Notes',
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _saving ? null : () => unawaited(_save()),
                child: _saving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(_editing ? 'Save changes' : 'Add trip'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
