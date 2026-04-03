import 'package:flutter/material.dart';

import '../../models/restaurant.dart';
import '../../services/firestore_service.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/restaurant_card.dart';
import '../../widgets/section_title.dart';
import 'restaurant_details_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.firestoreService});

  final FirestoreService firestoreService;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const List<String> _filters = <String>[
    'Takeaway',
    'Breakfast',
    'Coffee',
    'European',
    'Kazakh',
  ];

  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String? _activeFilter;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      title: 'Tablee',
      currentIndex: 0,
      child: StreamBuilder<List<Restaurant>>(
        stream: widget.firestoreService.streamRestaurants(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _MessageState(
              message: 'Could not load restaurants right now.',
            );
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final filteredRestaurants = _filteredRestaurants(snapshot.data ?? const <Restaurant>[]);
          final hasActiveFiltering =
              _activeFilter != null || _searchQuery.trim().isNotEmpty;
          final restaurants = hasActiveFiltering
              ? filteredRestaurants
              : filteredRestaurants.take(2).toList();

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  gradient: const LinearGradient(
                    colors: <Color>[Color(0xFF9C6B42), Color(0xFFC18A5B)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Find your perfect table',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Discover modern restaurants, reserve quickly, and manage dining plans with ease.',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.9),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              TextField(
                controller: _searchController,
                onChanged: (value) => setState(() => _searchQuery = value),
                decoration: InputDecoration(
                  hintText: 'Search restaurant, street, city, or cuisine',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                          icon: const Icon(Icons.close),
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _filters.map((filter) {
                  final selected = _activeFilter == filter;
                  return ChoiceChip(
                    label: Text(filter),
                    selected: selected,
                    onSelected: (_) {
                      setState(() {
                        _activeFilter = selected ? null : filter;
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 24),
              SectionTitle(
                title: 'Popular restaurants',
                action: 'See all',
                onTap: () => Navigator.pushNamed(context, '/restaurants'),
              ),
              const SizedBox(height: 14),
              if (restaurants.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 20),
                  child: Center(
                    child: Text(
                      'No restaurants found. Try another filter.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                ),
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

  List<Restaurant> _filteredRestaurants(List<Restaurant> restaurants) {
    return restaurants.where((restaurant) {
      if (restaurant.city != 'Taraz') return false;

      final query = _searchQuery.toLowerCase().trim();
      final matchesQuery =
          query.isEmpty ||
          restaurant.name.toLowerCase().contains(query) ||
          restaurant.city.toLowerCase().contains(query) ||
          restaurant.cuisine.toLowerCase().contains(query) ||
          restaurant.address.toLowerCase().contains(query) ||
          restaurant.description.toLowerCase().contains(query) ||
          restaurant.features.any(
            (feature) => feature.toLowerCase().contains(query),
          );

      final matchesFilter =
          _activeFilter == null ||
          restaurant.features
              .map((feature) => feature.toLowerCase())
              .contains(_activeFilter!.toLowerCase());

      return matchesQuery && matchesFilter;
    }).toList();
  }

  void _openRestaurant(BuildContext context, Restaurant restaurant) {
    Navigator.pushNamed(
      context,
      '/restaurant-details',
      arguments: RestaurantDetailsArgs(restaurant),
    );
  }
}

class _MessageState extends StatelessWidget {
  const _MessageState({required this.message});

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
