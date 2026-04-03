import 'package:cloud_firestore/cloud_firestore.dart';

class Restaurant {
  const Restaurant({
    required this.id,
    required this.name,
    required this.imageUrl,
    required this.cuisine,
    required this.city,
    required this.address,
    required this.rating,
    required this.priceLevel,
    required this.description,
    required this.features,
    required this.availableTimes,
    required this.gallery,
    required this.subscriptionActive,
    required this.subscriptionBank,
    required this.subscriptionActivatedAt,
  });

  final String id;
  final String name;
  final String imageUrl;
  final String cuisine;
  final String city;
  final String address;
  final double rating;
  final String priceLevel;
  final String description;
  final List<String> features;
  final List<String> availableTimes;
  final List<String> gallery;
  final bool subscriptionActive;
  final String? subscriptionBank;
  final DateTime? subscriptionActivatedAt;

  bool get hasNetworkImage => imageUrl.startsWith('http://') || imageUrl.startsWith('https://');

  factory Restaurant.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};
    final features = _stringList(data['features']);
    return Restaurant(
      id: doc.id,
      name: (data['name'] as String?)?.trim() ?? 'Unnamed restaurant',
      imageUrl: (data['imageUrl'] as String?)?.trim() ?? '',
      cuisine: (data['cuisine'] as String?)?.trim() ?? 'Unknown cuisine',
      city: (data['city'] as String?)?.trim() ?? 'Unknown city',
      address: (data['address'] as String?)?.trim() ?? 'No address provided',
      rating: _toDouble(data['rating']),
      priceLevel: (data['priceLevel'] as String?)?.trim() ?? 'Price unavailable',
      description: (data['description'] as String?)?.trim() ?? '',
      features: features,
      availableTimes: _stringList(data['availableTimes']),
      gallery: _stringList(data['gallery']).isNotEmpty
          ? _stringList(data['gallery'])
          : features.take(3).toList(growable: false),
      subscriptionActive: data['subscriptionActive'] as bool? ?? false,
      subscriptionBank: (data['subscriptionBank'] as String?)?.trim(),
      subscriptionActivatedAt: _toDateTime(data['subscriptionActivatedAt']),
    );
  }

  static List<String> _stringList(dynamic value) {
    if (value is! Iterable) return <String>[];
    return value.map((item) => item.toString()).where((item) => item.trim().isNotEmpty).toList();
  }

  static double _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0;
    return 0;
  }

  static DateTime? _toDateTime(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }
}
