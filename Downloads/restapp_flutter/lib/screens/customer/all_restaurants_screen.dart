import 'package:flutter/material.dart';

import '../../models/restaurant.dart';
import '../../services/firestore_service.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/restaurant_card.dart';
import 'restaurant_details_screen.dart';

class AllRestaurantsScreen extends StatelessWidget {
  const AllRestaurantsScreen({super.key, required this.firestoreService});

  final FirestoreService firestoreService;

  @override
  Widget build(BuildContext context) {
    return AppShell(
      title: 'All Restaurants',
      currentIndex: 0,
      child: StreamBuilder<List<Restaurant>>(
        stream: firestoreService.streamRestaurants(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _StateMessage(message: 'Could not load restaurants.');
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final restaurants = (snapshot.data ?? const <Restaurant>[])
              .where((restaurant) => restaurant.city == 'Taraz')
              .toList();

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                '${restaurants.length} restaurants in Taraz',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: 14),
              if (restaurants.isEmpty)
                const _StateMessage(message: 'No restaurants available right now.')
              else
                ...restaurants.map(
                  (restaurant) => Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: RestaurantCard(
                      restaurant: restaurant,
                      onTap: () => _openRestaurant(context, restaurant),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  void _openRestaurant(BuildContext context, Restaurant restaurant) {
    Navigator.pushNamed(
      context,
      '/restaurant-details',
      arguments: RestaurantDetailsArgs(restaurant),
    );
  }
}

class _StateMessage extends StatelessWidget {
  const _StateMessage({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: Text(
          message,
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
