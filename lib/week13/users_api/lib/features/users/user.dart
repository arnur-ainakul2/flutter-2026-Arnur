/// `User`, `Address` and `Geo`: one API shape, three classes.
///
/// The casts are deliberate claims about the server contract. A wrong type
/// throws `TypeError` here - at the edge, where the JSON enters the app.
class User {
  const User({
    required this.id,
    required this.name,
    required this.username,
    required this.email,
    required this.phone,
    required this.website,
    required this.address,
  });

  final int id;
  final String name;
  final String username;
  final String email;
  final String phone;
  final String website;
  final Address address;

  /// Kept for the screens: the city is nested in `address` in the API.
  String get city => address.city;

  factory User.fromJson(Map<String, dynamic> json) => User(
    id: json['id'] as int,
    name: json['name'] as String,
    username: json['username'] as String,
    email: json['email'] as String,
    phone: json['phone'] as String,
    website: json['website'] as String,
    address: Address.fromJson(json['address'] as Map<String, dynamic>),
  );

  /// A draft for POST /users; the server assigns the real id.
  factory User.draft({
    required String name,
    required String username,
    required String email,
  }) => User(
    id: 0,
    name: name,
    username: username,
    email: email,
    phone: '',
    website: '',
    address: const Address(
      street: '',
      suite: '',
      city: '',
      zipcode: '',
      geo: Geo(lat: 0, lng: 0),
    ),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'username': username,
    'email': email,
    'phone': phone,
    'website': website,
    'address': address.toJson(),
  };

  /// "1-770-736-8031 x56442" -> "17707368031" (extension dropped).
  String get phoneDigits =>
      phone.split('x').first.replaceAll(RegExp(r'[^0-9+]'), '');
}

class Address {
  const Address({
    required this.street,
    required this.suite,
    required this.city,
    required this.zipcode,
    required this.geo,
  });

  final String street;
  final String suite;
  final String city;
  final String zipcode;
  final Geo geo;

  factory Address.fromJson(Map<String, dynamic> json) => Address(
    street: json['street'] as String,
    suite: json['suite'] as String,
    city: json['city'] as String,
    zipcode: json['zipcode'] as String,
    geo: Geo.fromJson(json['geo'] as Map<String, dynamic>),
  );

  Map<String, dynamic> toJson() => {
    'street': street,
    'suite': suite,
    'city': city,
    'zipcode': zipcode,
    'geo': geo.toJson(),
  };
}

class Geo {
  const Geo({required this.lat, required this.lng});

  final double lat;
  final double lng;

  /// jsonplaceholder sends the coordinates as *strings*: "-37.3159".
  /// A number here is a contract break (Practice 13, Level 5).
  factory Geo.fromJson(Map<String, dynamic> json) => Geo(
    lat: double.parse(json['lat'] as String),
    lng: double.parse(json['lng'] as String),
  );

  /// Round-trips with [Geo.fromJson], so the cache keeps the same shape.
  Map<String, dynamic> toJson() => {
    'lat': lat.toString(),
    'lng': lng.toString(),
  };
}
