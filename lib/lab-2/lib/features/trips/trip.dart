/// The user's own resource: a trip saved to the CRUD backend.
///
/// Eight fields, dates as [DateTime], numbers read as `num` and converted.
class Trip {
  const Trip({
    required this.id,
    required this.countryCode,
    required this.countryName,
    required this.startDate,
    required this.endDate,
    required this.budget,
    required this.notes,
    required this.rating,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final String countryCode;
  final String countryName;
  final DateTime startDate;
  final DateTime endDate;
  final int budget;
  final String notes;
  final int rating;
  final TripStatus status;
  final DateTime createdAt;

  /// Draft: no server id yet.
  factory Trip.draft({
    required String countryCode,
    required String countryName,
    required DateTime startDate,
    required DateTime endDate,
    int budget = 0,
    String notes = '',
    int rating = 3,
    TripStatus status = TripStatus.planned,
  }) => Trip(
    id: '',
    countryCode: countryCode,
    countryName: countryName,
    startDate: startDate,
    endDate: endDate,
    budget: budget,
    notes: notes,
    rating: rating,
    status: status,
    createdAt: DateTime.now(),
  );

  factory Trip.fromJson(Map<String, dynamic> json) => Trip(
    id: json['id'] as String? ?? '',
    countryCode: json['countryCode'] as String? ?? '',
    countryName: json['countryName'] as String? ?? '',
    startDate: DateTime.parse(json['startDate'] as String),
    endDate: DateTime.parse(json['endDate'] as String),
    budget: (json['budget'] as num?)?.toInt() ?? 0,
    notes: json['notes'] as String? ?? '',
    rating: (json['rating'] as num?)?.toInt() ?? 3,
    status: TripStatus.fromJson(json['status'] as String?),
    createdAt: DateTime.parse(json['createdAt'] as String),
  );

  /// The `data` object sent to the backend; the server owns `id`.
  Map<String, dynamic> toJson() => {
    'kind': 'trip',
    'countryCode': countryCode,
    'countryName': countryName,
    'startDate': startDate.toIso8601String(),
    'endDate': endDate.toIso8601String(),
    'budget': budget,
    'notes': notes,
    'rating': rating,
    'status': status.name,
    'createdAt': createdAt.toIso8601String(),
  };

  /// Derived value in the model, not in `build()`.
  int get nights => endDate.difference(startDate).inDays;

  bool get isUpcoming => endDate.isAfter(DateTime.now());

  Trip copyWith({
    String? id,
    String? countryCode,
    String? countryName,
    DateTime? startDate,
    DateTime? endDate,
    int? budget,
    String? notes,
    int? rating,
    TripStatus? status,
    DateTime? createdAt,
  }) => Trip(
    id: id ?? this.id,
    countryCode: countryCode ?? this.countryCode,
    countryName: countryName ?? this.countryName,
    startDate: startDate ?? this.startDate,
    endDate: endDate ?? this.endDate,
    budget: budget ?? this.budget,
    notes: notes ?? this.notes,
    rating: rating ?? this.rating,
    status: status ?? this.status,
    createdAt: createdAt ?? this.createdAt,
  );
}

enum TripStatus {
  planned('Planned'),
  booked('Booked'),
  done('Done');

  const TripStatus(this.label);

  final String label;

  static TripStatus fromJson(String? raw) {
    for (final status in TripStatus.values) {
      if (status.name == raw) return status;
    }
    return TripStatus.planned;
  }
}
