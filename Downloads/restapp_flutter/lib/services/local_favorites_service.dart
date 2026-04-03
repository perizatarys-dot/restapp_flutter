import 'dart:async';

import 'package:flutter/foundation.dart';

import 'firestore_service.dart';

class LocalFavoritesService extends ChangeNotifier {
  LocalFavoritesService({required this.firestoreService});

  final FirestoreService firestoreService;
  final Set<String> _favoriteRestaurantIds = <String>{};
  StreamSubscription<List<String>>? _favoritesSubscription;
  String? _userId;

  List<String> get favoriteRestaurantIds => _favoriteRestaurantIds.toList(growable: false);

  bool isFavoriteRestaurant(String restaurantId) =>
      _favoriteRestaurantIds.contains(restaurantId);

  void bindUser(String? userId) {
    _favoritesSubscription?.cancel();
    _userId = userId;
    _favoriteRestaurantIds.clear();

    if (userId == null) {
      notifyListeners();
      return;
    }

    _favoritesSubscription =
        firestoreService.streamFavoriteRestaurantIds(userId).listen((favorites) {
      _favoriteRestaurantIds
        ..clear()
        ..addAll(favorites);
      notifyListeners();
    });
  }

  void toggleFavoriteRestaurant(String restaurantId) {
    if (_favoriteRestaurantIds.contains(restaurantId)) {
      _favoriteRestaurantIds.remove(restaurantId);
    } else {
      _favoriteRestaurantIds.add(restaurantId);
    }
    notifyListeners();

    final userId = _userId;
    if (userId == null) return;
    unawaited(
      firestoreService.saveFavoriteRestaurantIds(
        userId: userId,
        favoriteRestaurantIds: favoriteRestaurantIds,
      ),
    );
  }

  @override
  void dispose() {
    _favoritesSubscription?.cancel();
    super.dispose();
  }
}
