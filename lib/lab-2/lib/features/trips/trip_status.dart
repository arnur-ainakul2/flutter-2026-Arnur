/// The state of a trip; the label is what the user reads.
enum TripStatus {
  planned('Planned'),
  booked('Booked'),
  done('Done');

  const TripStatus(this.label);

  final String label;

  /// Unknown values fall back to `planned` instead of crashing the list.
  static TripStatus fromJson(String? raw) {
    for (final status in TripStatus.values) {
      if (status.name == raw) return status;
    }
    return TripStatus.planned;
  }
}
