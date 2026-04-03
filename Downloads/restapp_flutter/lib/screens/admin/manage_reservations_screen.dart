import 'package:flutter/material.dart';

import '../../models/booking.dart';
import '../../services/firestore_service.dart';

class ManageReservationsScreen extends StatelessWidget {
  const ManageReservationsScreen({
    super.key,
    required this.firestoreService,
    required this.restaurantId,
  });

  final FirestoreService firestoreService;
  final String restaurantId;

  Future<void> _updateStatus(
    BuildContext context,
    String bookingId,
    String status,
  ) async {
    try {
      await firestoreService.updateBookingStatus(bookingId, status);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Reservation marked as $status')),
      );
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not update reservation')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Reservations')),
      body: StreamBuilder<List<Booking>>(
        stream: firestoreService.streamBookingsForRestaurant(restaurantId),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text('Could not load reservations.'),
              ),
            );
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final bookings = snapshot.data ?? const <Booking>[];
          if (bookings.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text('No reservations yet.'),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(20),
            itemCount: bookings.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final booking = bookings[index];
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        booking.restaurantName,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${booking.displayDate} • ${booking.time} • ${booking.guests} guests',
                      ),
                      const SizedBox(height: 4),
                      Text('${booking.tableLabel} • ${booking.tableType}'),
                      const SizedBox(height: 8),
                      Chip(label: Text(booking.status)),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: booking.status == 'Cancelled'
                                  ? null
                                  : () => _updateStatus(context, booking.id, 'Cancelled'),
                              child: const Text('Reject'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: booking.status == 'Confirmed'
                                  ? null
                                  : () => _updateStatus(context, booking.id, 'Confirmed'),
                              child: const Text('Accept'),
                            ),
                          ),
                        ],
                      ),
                    ],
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
