import 'package:flutter/material.dart';

import '../../models/restaurant.dart';
import '../../services/firestore_service.dart';
import '../../services/local_favorites_service.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/restaurant_card.dart';
import 'restaurant_details_screen.dart';

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({
    super.key,
    required this.firestoreService,
    required this.favoritesService,
  });

  final FirestoreService firestoreService;
  final LocalFavoritesService favoritesService;

  @override
  Widget build(BuildContext context) {
    return AppShell(
      title: 'Favorites',
      currentIndex: 1,
      child: AnimatedBuilder(
        animation: favoritesService,
        builder: (context, _) {
          return StreamBuilder<List<Restaurant>>(
            stream: firestoreService.streamRestaurants(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return _EmptyState(message: 'Could not load favorites.');
              }
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              final restaurants = snapshot.data ?? const <Restaurant>[];
              final favorites = restaurants
                  .where((restaurant) => favoritesService.isFavoriteRestaurant(restaurant.id))
                  .toList();

              if (favorites.isEmpty) {
                return const _EmptyState(
                  message: 'No favorites yet. Tap heart icon on a restaurant to add it.',
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(20),
                itemCount: favorites.length,
                itemBuilder: (context, index) => Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: RestaurantCard(
                    restaurant: favorites[index],
                    onTap: () => Navigator.pushNamed(
                      context,
                      '/restaurant-details',
                      arguments: RestaurantDetailsArgs(favorites[index]),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          message,
          style: Theme.of(context).textTheme.bodyLarge,
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
