import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/app_notification.dart';
import '../models/booking.dart';
import '../models/restaurant.dart';

class FirestoreService {
  FirestoreService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection('users');
  CollectionReference<Map<String, dynamic>> get _restaurants =>
      _firestore.collection('restaurants');
  CollectionReference<Map<String, dynamic>> get _bookings =>
      _firestore.collection('bookings');

  Future<void> saveUserProfile({
    required String uid,
    required String email,
    required String name,
    String role = 'customer',
  }) {
    return _users.doc(uid).set({
      'uid': uid,
      'email': email,
      'name': name,
      'role': role,
      'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  DocumentReference<Map<String, dynamic>> userDocument(String userId) =>
      _users.doc(userId);

  Stream<Map<String, dynamic>?> streamUserProfile(String userId) {
    return userDocument(userId).snapshots().map((doc) => doc.data());
  }

  CollectionReference<Map<String, dynamic>> userNotifications(String userId) =>
      _users.doc(userId).collection('notifications');

  Future<void> seedRestaurantsIfEmpty() async {
    final snapshot = await _restaurants.limit(1).get();
    if (snapshot.docs.isNotEmpty) {
      return;
    }

    final batch = _firestore.batch();
    for (final restaurant in _defaultRestaurants) {
      final document = _restaurants.doc(restaurant['id'] as String);
      final payload = Map<String, dynamic>.from(restaurant)..remove('id');
      batch.set(document, payload, SetOptions(merge: true));
    }
    await batch.commit();
  }

  Stream<List<Restaurant>> streamRestaurants() {
    return _restaurants
        .orderBy('name')
        .snapshots()
        .map((snapshot) => snapshot.docs.map(Restaurant.fromFirestore).toList());
  }

  Stream<List<String>> streamFavoriteRestaurantIds(String userId) {
    return userDocument(userId).snapshots().map((doc) {
      final data = doc.data() ?? <String, dynamic>{};
      final favorites = data['favoriteRestaurantIds'];
      if (favorites is! Iterable) return <String>[];
      return favorites
          .map((item) => item.toString())
          .where((item) => item.trim().isNotEmpty)
          .toList();
    });
  }

  Future<void> saveFavoriteRestaurantIds({
    required String userId,
    required List<String> favoriteRestaurantIds,
  }) {
    return userDocument(userId).set({
      'favoriteRestaurantIds': favoriteRestaurantIds,
    }, SetOptions(merge: true));
  }

  Future<void> updateUserPhoto({
    required String userId,
    required String photoBase64,
  }) {
    return userDocument(userId).set({
      'photoBase64': photoBase64,
      'photoUpdatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Stream<List<AppNotification>> streamNotifications(String userId) {
    return userNotifications(userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs.map(AppNotification.fromFirestore).toList(),
        );
  }

  Future<void> createNotification({
    required String userId,
    required String title,
    required String message,
  }) {
    return userNotifications(userId).add({
      'title': title,
      'message': message,
      'isRead': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> markAllNotificationsAsRead(String userId) async {
    final snapshot = await userNotifications(userId)
        .where('isRead', isEqualTo: false)
        .get();

    if (snapshot.docs.isEmpty) return;

    final batch = _firestore.batch();
    for (final doc in snapshot.docs) {
      batch.update(doc.reference, {'isRead': true});
    }
    await batch.commit();
  }

  Stream<Restaurant?> streamRestaurant(String restaurantId) {
    return _restaurants.doc(restaurantId).snapshots().map((doc) {
      if (!doc.exists) return null;
      return Restaurant.fromFirestore(doc);
    });
  }

  Stream<List<Booking>> streamBookingsForUser(String userId) {
    return _bookings
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) {
      final bookings = snapshot.docs.map(Booking.fromFirestore).toList();
      bookings.sort(_compareBookingsNewestFirst);
      return bookings;
    });
  }

  Stream<List<Booking>> streamBookingsForRestaurant(String restaurantId) {
    return _bookings
        .where('restaurantId', isEqualTo: restaurantId)
        .snapshots()
        .map((snapshot) {
      final bookings = snapshot.docs.map(Booking.fromFirestore).toList();
      bookings.sort(_compareBookingsNewestFirst);
      return bookings;
    });
  }

  Future<void> createBooking({
    required String userId,
    required String restaurantId,
    required String restaurantName,
    required String tableId,
    required String tableLabel,
    required String tableType,
    required DateTime date,
    required String time,
    required int guests,
    String status = 'Pending',
  }) {
    return _bookings.add({
      'userId': userId,
      'restaurantId': restaurantId,
      'restaurantName': restaurantName,
      'tableId': tableId,
      'tableLabel': tableLabel,
      'tableType': tableType,
      'date': Timestamp.fromDate(DateTime(date.year, date.month, date.day)),
      'time': time,
      'guests': guests,
      'status': status,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateBooking({
    required String bookingId,
    required DateTime date,
    required String time,
    required int guests,
    String? status,
  }) {
    final payload = <String, dynamic>{
      'date': Timestamp.fromDate(DateTime(date.year, date.month, date.day)),
      'time': time,
      'guests': guests,
    };
    if (status != null) {
      payload['status'] = status;
    }
    return _bookings.doc(bookingId).update(payload);
  }

  Future<void> updateBookingStatus(String bookingId, String status) {
    return _bookings.doc(bookingId).update({'status': status});
  }

  Future<void> deleteBooking(String bookingId) {
    return _bookings.doc(bookingId).delete();
  }

  Future<void> activateRestaurantSubscription({
    required String restaurantId,
    required String bank,
  }) {
    return _restaurants.doc(restaurantId).set({
      'subscriptionActive': true,
      'subscriptionBank': bank,
      'subscriptionActivatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  int _compareBookingsNewestFirst(Booking a, Booking b) {
    final createdComparison = (b.createdAt ?? b.date).compareTo(a.createdAt ?? a.date);
    if (createdComparison != 0) {
      return createdComparison;
    }
    return b.date.compareTo(a.date);
  }
}

const List<Map<String, dynamic>> _defaultRestaurants = <Map<String, dynamic>>[
  <String, dynamic>{
    'id': 'rest_001',
    'name': 'Abayas',
    'imageUrl': 'assets/images/abayas.jpg',
    'cuisine': 'Fast Food / Cafe',
    'city': 'Taraz',
    'address': 'Aitieva Street, 63',
    'rating': 4.2,
    'priceLevel': '3000-5000 KZT per person',
    'description': 'A cozy cafe in Taraz offering fast food and local dishes in a relaxed atmosphere.',
    'features': <String>['Takeaway', 'Casual dining', 'Family-friendly'],
    'availableTimes': <String>['16:00', '17:00', '18:30', '19:30', '20:30', '21:30'],
    'gallery': <String>['Main Hall', 'Dining Area', 'Front View'],
    'subscriptionActive': false,
    'subscriptionBank': null,
    'subscriptionActivatedAt': null,
  },
  <String, dynamic>{
    'id': 'rest_002',
    'name': 'Chef star',
    'imageUrl': 'assets/images/chefstar.jpg',
    'cuisine': 'Cafe / Breakfast',
    'city': 'Taraz',
    'address': 'Al-Farabi Street, 30A',
    'rating': 4.8,
    'priceLevel': '2000-4000 KZT per person',
    'description': 'Modern coffee shop with breakfast, desserts, and cozy atmosphere.',
    'features': <String>['Coffee', 'Breakfast', 'Outdoor seating', 'Takeaway'],
    'availableTimes': <String>['08:00', '09:30', '11:00', '13:00', '15:00', '18:00'],
    'gallery': <String>['Coffee Bar', 'Breakfast Zone', 'Outdoor Corner'],
    'subscriptionActive': false,
    'subscriptionBank': null,
    'subscriptionActivatedAt': null,
  },
  <String, dynamic>{
    'id': 'rest_003',
    'name': 'Musetti',
    'imageUrl': 'assets/images/musetti.jpg',
    'cuisine': 'Coffee / Desserts',
    'city': 'Taraz',
    'address': 'Aiteke Bi Street, 9',
    'rating': 4.7,
    'priceLevel': '2500-4500 KZT per person',
    'description': 'Popular coffee shop in Taraz with Italian-style coffee and desserts.',
    'features': <String>['Coffee', 'Desserts', 'Cozy atmosphere', 'Takeaway'],
    'availableTimes': <String>['10:00', '11:30', '13:00', '15:00', '17:00', '19:00'],
    'gallery': <String>['Coffee Corner', 'Dessert Bar', 'Seating Area'],
    'subscriptionActive': false,
    'subscriptionBank': null,
    'subscriptionActivatedAt': null,
  },
  <String, dynamic>{
    'id': 'rest_004',
    'name': 'Discovery coffee',
    'imageUrl': 'assets/images/discovery_coffee.jpg',
    'cuisine': 'European / Mixed',
    'city': 'Taraz',
    'address': 'Abay Street, 128',
    'rating': 4.5,
    'priceLevel': '5000-8000 KZT per person',
    'description': 'Modern restaurant with diverse European cuisine and stylish interior.',
    'features': <String>['Indoor dining', 'Events', 'Family-friendly'],
    'availableTimes': <String>['17:00', '18:00', '19:30', '20:30', '21:30', '22:30'],
    'gallery': <String>['Main Dining Hall', 'Event Space', 'Family Section'],
    'subscriptionActive': false,
    'subscriptionBank': null,
    'subscriptionActivatedAt': null,
  },
  <String, dynamic>{
    'id': 'rest_005',
    'name': 'BeshBQ',
    'imageUrl': 'assets/images/beshbq.jpg',
    'cuisine': 'Kazakh / BBQ',
    'city': 'Taraz',
    'address': 'Zhambyl Street, 112',
    'rating': 4.6,
    'priceLevel': '4000-7000 KZT per person',
    'description': 'Restaurant specializing in traditional Kazakh cuisine and barbecue dishes.',
    'features': <String>['Traditional food', 'Grill', 'Family dining'],
    'availableTimes': <String>['16:30', '17:30', '18:30', '19:30', '20:30', '21:30'],
    'gallery': <String>['Kazakh Hall', 'BBQ Zone', 'Family Tables'],
    'subscriptionActive': false,
    'subscriptionBank': null,
    'subscriptionActivatedAt': null,
  },
];
