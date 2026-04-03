import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../models/booking.dart';
import '../../models/restaurant.dart';
import '../../models/restaurant_table.dart';
import '../../services/firestore_service.dart';
import '../../services/in_app_notification_service.dart';
import '../../services/local_table_store.dart';

class BookingConfirmationScreen extends StatefulWidget {
  const BookingConfirmationScreen({
    super.key,
    required this.restaurant,
    required this.bookingTime,
    required this.guestCount,
    required this.firestoreService,
    required this.notificationService,
    required this.tableStore,
  });

  final Restaurant restaurant;
  final String bookingTime;
  final int guestCount;
  final FirestoreService firestoreService;
  final InAppNotificationService notificationService;
  final LocalTableStore tableStore;

  @override
  State<BookingConfirmationScreen> createState() => _BookingConfirmationScreenState();
}

class _BookingConfirmationScreenState extends State<BookingConfirmationScreen> {
  static const Duration _bookingSlotDuration = Duration(hours: 3);

  late DateTime _selectedDate;
  bool _isSubmitting = false;
  String? _selectedTableType;

  @override
  void initState() {
    super.initState();
    _selectedDate = DateTime.now().add(const Duration(days: 1));
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _selectedDate.isBefore(now) ? now : _selectedDate,
      firstDate: now,
      lastDate: now.add(const Duration(days: 90)),
    );

    if (pickedDate != null) {
      setState(() => _selectedDate = pickedDate);
    }
  }

  String _formatDate(DateTime date) {
    const months = <String>[
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[date.month - 1]} ${date.day}';
  }

  DateTime _combineDateAndTime(DateTime date, String time) {
    final parts = time.split(':');
    final hour = parts.isNotEmpty ? int.tryParse(parts[0]) ?? 0 : 0;
    final minute = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
    return DateTime(date.year, date.month, date.day, hour, minute);
  }

  bool _overlaps(DateTime firstStart, DateTime secondStart) {
    final firstEnd = firstStart.add(_bookingSlotDuration);
    final secondEnd = secondStart.add(_bookingSlotDuration);
    return firstStart.isBefore(secondEnd) && secondStart.isBefore(firstEnd);
  }

  List<RestaurantTable> _availableTablesForSlot(List<Booking> bookings) {
    final slotStart = _combineDateAndTime(_selectedDate, widget.bookingTime);
    final restaurantTables = widget.tableStore
        .tablesForRestaurant(widget.restaurant.id)
        .where((table) => table.seats >= widget.guestCount)
        .toList();

    return restaurantTables.where((table) {
      if (!table.isAvailable) return false;

      final conflictingBooking = bookings.any((booking) {
        if (booking.status == 'Cancelled') return false;
        if (booking.tableId != table.id) return false;
        final bookingStart = _combineDateAndTime(booking.date, booking.time);
        return _overlaps(slotStart, bookingStart);
      });

      return !conflictingBooking;
    }).toList();
  }

  Map<String, List<RestaurantTable>> _groupTablesByType(
    List<RestaurantTable> tables,
  ) {
    final grouped = <String, List<RestaurantTable>>{};
    for (final table in tables) {
      grouped.putIfAbsent(table.type, () => <RestaurantTable>[]).add(table);
    }
    final sortedKeys = grouped.keys.toList()..sort();
    return <String, List<RestaurantTable>>{
      for (final key in sortedKeys) key: grouped[key]!..sort((a, b) => a.label.compareTo(b.label)),
    };
  }

  RestaurantTable? _selectedTableFromGroups(
    Map<String, List<RestaurantTable>> groupedTables,
  ) {
    if (groupedTables.isEmpty) return null;

    final availableTypes = groupedTables.keys.toList();
    if (_selectedTableType == null || !groupedTables.containsKey(_selectedTableType)) {
      _selectedTableType = availableTypes.first;
    }

    final tablesForType = groupedTables[_selectedTableType];
    if (tablesForType == null || tablesForType.isEmpty) return null;
    return tablesForType.first;
  }

  Future<void> _confirmReservation(RestaurantTable selectedTable) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      _showSnackBar('Please sign in again to confirm your booking.');
      return;
    }
    if (_isSubmitting) return;

    setState(() => _isSubmitting = true);
    try {
      await widget.firestoreService.createBooking(
        userId: user.uid,
        restaurantId: widget.restaurant.id,
        restaurantName: widget.restaurant.name,
        tableId: selectedTable.id,
        tableLabel: selectedTable.label,
        tableType: selectedTable.type,
        date: _selectedDate,
        time: widget.bookingTime,
        guests: widget.guestCount,
      );
      widget.notificationService.addBookingNotification(
        restaurantName: widget.restaurant.name,
        date: _formatDate(_selectedDate),
        time: widget.bookingTime,
        tableLabel: selectedTable.label,
      );
      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(context, '/bookings', (route) => false);
    } catch (_) {
      if (!mounted) return;
      _showSnackBar('Could not confirm reservation. Please try again.');
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final displayDate = _formatDate(_selectedDate);

    return StreamBuilder<List<Booking>>(
      stream: widget.firestoreService.streamBookingsForRestaurant(widget.restaurant.id),
      builder: (context, snapshot) {
        final bookings = snapshot.data ?? const <Booking>[];
        final availableTables = _availableTablesForSlot(bookings);
        final groupedTables = _groupTablesByType(availableTables);
        final selectedTable = _selectedTableFromGroups(groupedTables);

        return Scaffold(
          appBar: AppBar(title: const Text('Confirm booking')),
          body: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.restaurant.name,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(child: Text('Date: $displayDate')),
                          TextButton(
                            onPressed: _pickDate,
                            child: const Text('Choose date'),
                          ),
                        ],
                      ),
                      Text('Time: ${widget.bookingTime}'),
                      Text('Guests: ${widget.guestCount}'),
                      Text('Address: ${widget.restaurant.address}'),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: const Color(0xFFF0E6DB)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Choose your seating area',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Each booking blocks one matching table for 3 hours. Availability updates for your selected date and time.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 14),
                    if (snapshot.hasError)
                      const Text('Could not load table availability right now.')
                    else if (snapshot.connectionState == ConnectionState.waiting)
                      const Center(child: CircularProgressIndicator())
                    else if (groupedTables.isEmpty)
                      const Text(
                        'No matching tables are available for this guest count and time.',
                      )
                    else ...[
                      ...groupedTables.entries.map(
                        (entry) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _TableTypeCard(
                            type: entry.key,
                            tables: entry.value,
                            selected: _selectedTableType == entry.key,
                            onTap: () => setState(() => _selectedTableType = entry.key),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (selectedTable != null)
                        Text(
                          'Selected table: ${selectedTable.label}',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const TextField(
                maxLines: 4,
                decoration: InputDecoration(
                  labelText: 'Special request',
                  hintText: 'Birthday setup, window table, allergy note...',
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _isSubmitting || selectedTable == null
                    ? null
                    : () => _confirmReservation(selectedTable),
                child: _isSubmitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Confirm reservation'),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _TableTypeCard extends StatelessWidget {
  const _TableTypeCard({
    required this.type,
    required this.tables,
    required this.selected,
    required this.onTap,
  });

  final String type;
  final List<RestaurantTable> tables;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final seatsRange = tables.map((table) => table.seats).toList()..sort();
    final minimumSeats = seatsRange.first;
    final maximumSeats = seatsRange.last;
    final seatsText = minimumSeats == maximumSeats
        ? '$minimumSeats seats each'
        : '$minimumSeats-$maximumSeats seats';

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFF6EBDD) : Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: selected ? const Color(0xFF9C6B42) : const Color(0xFFF0E6DB),
            width: selected ? 1.4 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Icon(Icons.table_restaurant_outlined),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(type, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text('${tables.length} tables available • $seatsText'),
                ],
              ),
            ),
            Icon(
              selected ? Icons.check_circle : Icons.radio_button_unchecked,
              color: selected ? const Color(0xFF9C6B42) : Colors.grey,
            ),
          ],
        ),
      ),
    );
  }
}
