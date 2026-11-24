class User {
  const User({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.website,
    required this.city,
  });

  final int id;
  final String name;
  final String email;
  final String phone;
  final String website;
  final String city;

  /// jsonplaceholder.typicode.com/users shape (city is nested in address).
  factory User.fromApi(Map<String, dynamic> j) => User(
    id: (j['id'] as num?)?.toInt() ?? 0,
    name: j['name'] as String? ?? '',
    email: j['email'] as String? ?? '',
    phone: j['phone'] as String? ?? '',
    website: j['website'] as String? ?? '',
    city: (j['address'] as Map<String, dynamic>?)?['city'] as String? ?? '',
  );

  /// Flat shape used by the cache file (round trip with toJson).
  factory User.fromJson(Map<String, dynamic> j) => User(
    id: (j['id'] as num?)?.toInt() ?? 0,
    name: j['name'] as String? ?? '',
    email: j['email'] as String? ?? '',
    phone: j['phone'] as String? ?? '',
    website: j['website'] as String? ?? '',
    city: j['city'] as String? ?? '',
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'phone': phone,
    'website': website,
    'city': city,
  };

  /// "1-770-736-8031 x56442" -> "17707368031" (extension dropped).
  String get phoneDigits =>
      phone.split('x').first.replaceAll(RegExp(r'[^0-9+]'), '');
}
