import 'package:flutter/material.dart';

import '../../models/booking.dart';
import '../../models/restaurant.dart';
import '../../services/firestore_service.dart';
import '../../services/local_table_store.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({
    super.key,
    required this.firestoreService,
    required this.tableStore,
    required this.restaurantId,
    required this.onLogout,
  });

  final FirestoreService firestoreService;
  final LocalTableStore tableStore;
  final String restaurantId;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Restaurant?>(
      stream: firestoreService.streamRestaurant(restaurantId),
      builder: (context, restaurantSnapshot) {
        if (restaurantSnapshot.hasError) {
          return const _ErrorScaffold(message: 'Could not load restaurant dashboard.');
        }
        if (restaurantSnapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }

        final restaurant = restaurantSnapshot.data;
        if (restaurant == null) {
          return const _ErrorScaffold(message: 'Restaurant not found.');
        }

        return StreamBuilder<List<Booking>>(
          stream: firestoreService.streamBookingsForRestaurant(restaurantId),
          builder: (context, bookingsSnapshot) {
            if (bookingsSnapshot.hasError) {
              return const _ErrorScaffold(message: 'Could not load bookings.');
            }
            if (bookingsSnapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(body: Center(child: CircularProgressIndicator()));
            }

            final bookings = bookingsSnapshot.data ?? const <Booking>[];
            final guestCount =
                bookings.fold<int>(0, (sum, item) => sum + item.guests);

            return AnimatedBuilder(
              animation: tableStore,
              builder: (context, _) {
                final tablesFree = tableStore.availableCount(restaurantId);
                return Scaffold(
                  appBar: AppBar(
                    title: const Text('Restaurant Dashboard'),
                    actions: [
                      TextButton(
                        onPressed: () {
                          onLogout();
                          Navigator.pushReplacementNamed(context, '/login');
                        },
                        child: const Text('Log Out'),
                      ),
                    ],
                  ),
                  body: ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(24),
                          gradient: const LinearGradient(
                            colors: <Color>[Color(0xFF7D5331), Color(0xFFB07A4D)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              restaurant.name,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 26,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Today overview for your restaurant operations and bookings.',
                              style: TextStyle(color: Colors.white),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(child: _StatCard(title: 'Bookings', value: '${bookings.length}')),
                          const SizedBox(width: 12),
                          Expanded(child: _StatCard(title: 'Guests', value: '$guestCount')),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(child: _StatCard(title: 'Tables Free', value: '$tablesFree')),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _StatCard(
                              title: 'Rating',
                              value: restaurant.rating.toStringAsFixed(1),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      _ActionTile(
                        title: 'Manage Tables',
                        subtitle: 'Update table types and availability',
                        icon: Icons.table_restaurant_outlined,
                        onTap: () => Navigator.pushNamed(context, '/admin/tables'),
                      ),
                      _ActionTile(
                        title: 'Reservations',
                        subtitle: 'Accept, reject, and view bookings',
                        icon: Icons.event_available_outlined,
                        onTap: () => Navigator.pushNamed(context, '/admin/reservations'),
                      ),
                      _ActionTile(
                        title: 'Payments',
                        subtitle: 'Manage app subscription for bookings',
                        icon: Icons.payments_outlined,
                        onTap: () => Navigator.pushNamed(context, '/admin/payments'),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.title, required this.value});

  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title),
            const SizedBox(height: 8),
            Text(value, style: Theme.of(context).textTheme.headlineMedium),
          ],
        ),
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: ListTile(
          contentPadding: const EdgeInsets.all(16),
          leading: Icon(icon),
          title: Text(title),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(subtitle),
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: onTap,
        ),
      ),
    );
  }
}

class _ErrorScaffold extends StatelessWidget {
  const _ErrorScaffold({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            message,
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
