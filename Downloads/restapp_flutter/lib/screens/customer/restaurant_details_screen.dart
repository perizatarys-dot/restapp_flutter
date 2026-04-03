import 'package:flutter/material.dart';

import '../../models/restaurant.dart';
import '../../services/local_favorites_service.dart';
import '../../widgets/section_title.dart';

class RestaurantDetailsArgs {
  RestaurantDetailsArgs(this.restaurant);

  final Restaurant restaurant;
}

class RestaurantDetailsScreen extends StatefulWidget {
  const RestaurantDetailsScreen({
    super.key,
    required this.restaurant,
    required this.favoritesService,
  });

  final Restaurant restaurant;
  final LocalFavoritesService favoritesService;

  @override
  State<RestaurantDetailsScreen> createState() => _RestaurantDetailsScreenState();
}

class _RestaurantDetailsScreenState extends State<RestaurantDetailsScreen> {
  int guestCount = 2;
  String? selectedTime;
  final List<String> _customTimes = <String>[];

  @override
  void initState() {
    super.initState();
    final times = widget.restaurant.availableTimes;
    selectedTime = times.isNotEmpty ? times.first : '18:00';
  }

  @override
  Widget build(BuildContext context) {
    final restaurant = widget.restaurant;
    final allTimes = <String>[...restaurant.availableTimes, ..._customTimes];
    final isFavorite = widget.favoritesService.isFavoriteRestaurant(restaurant.id);

    return Scaffold(
      appBar: AppBar(
        title: Text(restaurant.name),
        actions: [
          IconButton(
            onPressed: () {
              widget.favoritesService.toggleFavoriteRestaurant(restaurant.id);
              final updatedFavorite =
                  widget.favoritesService.isFavoriteRestaurant(restaurant.id);
              setState(() {});
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    updatedFavorite ? 'Added to favorites' : 'Removed from favorites',
                  ),
                ),
              );
            },
            icon: Icon(isFavorite ? Icons.favorite : Icons.favorite_border),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            height: 200,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: _RestaurantDetailsImage(imageUrl: restaurant.imageUrl),
            ),
          ),
          const SizedBox(height: 18),
          Text(restaurant.name, style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 8),
          Text('${restaurant.cuisine} • ${restaurant.priceLevel} • ${restaurant.city}'),
          const SizedBox(height: 12),
          Text(restaurant.description),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: restaurant.features.map((feature) => Chip(label: Text(feature))).toList(),
          ),
          const SizedBox(height: 24),
          const SectionTitle(title: 'Choose time'),
          const SizedBox(height: 10),
          if (allTimes.isEmpty)
            const Text('No available times yet. Choose a custom time below.')
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: allTimes.map((time) {
                final selected = selectedTime == time;
                return ChoiceChip(
                  label: Text(time),
                  selected: selected,
                  onSelected: (_) => setState(() => selectedTime = time),
                );
              }).toList(),
            ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _pickCustomTime,
            icon: const Icon(Icons.schedule_outlined),
            label: const Text('Choose custom time'),
          ),
          const SizedBox(height: 20),
          const SectionTitle(title: 'Guests'),
          Row(
            children: [
              IconButton(
                onPressed: guestCount > 1 ? () => setState(() => guestCount--) : null,
                icon: const Icon(Icons.remove_circle_outline),
              ),
              Text('$guestCount people', style: Theme.of(context).textTheme.titleMedium),
              IconButton(
                onPressed: () => setState(() => guestCount++),
                icon: const Icon(Icons.add_circle_outline),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const SectionTitle(title: 'Gallery'),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: restaurant.gallery
                .map(
                  (item) => Chip(
                    avatar: const Icon(Icons.photo_library_outlined, size: 16),
                    label: Text(item),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: selectedTime == null
                ? null
                : () {
                    Navigator.pushNamed(
                      context,
                      '/booking-confirmation',
                      arguments: BookingConfirmationArgs(
                        restaurant: restaurant,
                        bookingTime: selectedTime!,
                        guestCount: guestCount,
                      ),
                    );
                  },
            child: const Text('Continue to booking'),
          ),
        ],
      ),
    );
  }

  Future<void> _pickCustomTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (picked == null) return;

    final timeText =
        '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';

    setState(() {
      if (!widget.restaurant.availableTimes.contains(timeText) &&
          !_customTimes.contains(timeText)) {
        _customTimes.add(timeText);
      }
      selectedTime = timeText;
    });
  }
}

class BookingConfirmationArgs {
  BookingConfirmationArgs({
    required this.restaurant,
    required this.bookingTime,
    required this.guestCount,
  });

  final Restaurant restaurant;
  final String bookingTime;
  final int guestCount;
}

class _RestaurantDetailsImage extends StatelessWidget {
  const _RestaurantDetailsImage({required this.imageUrl});

  final String imageUrl;

  @override
  Widget build(BuildContext context) {
    if (imageUrl.startsWith('http://') || imageUrl.startsWith('https://')) {
      return Image.network(
        imageUrl,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const _DetailsImageFallback(),
      );
    }
    if (imageUrl.isNotEmpty) {
      return Image.asset(
        imageUrl,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const _DetailsImageFallback(),
      );
    }
    return const _DetailsImageFallback();
  }
}

class _DetailsImageFallback extends StatelessWidget {
  const _DetailsImageFallback();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: <Color>[Color(0xFFF5E8D8), Color(0xFFE8D0B5)]),
      ),
      child: Center(
        child: Icon(Icons.restaurant, size: 72, color: Color(0xFF7D5331)),
      ),
    );
  }
}
