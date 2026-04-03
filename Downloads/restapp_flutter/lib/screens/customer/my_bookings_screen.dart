import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../models/booking.dart';
import '../../services/firestore_service.dart';
import '../../widgets/app_shell.dart';

class MyBookingsScreen extends StatefulWidget {
  const MyBookingsScreen({super.key, required this.firestoreService});

  final FirestoreService firestoreService;

  @override
  State<MyBookingsScreen> createState() => _MyBookingsScreenState();
}

class _MyBookingsScreenState extends State<MyBookingsScreen> {
  bool _isSaving = false;

  Future<void> _cancelBooking(String bookingId) async {
    try {
      await widget.firestoreService.updateBookingStatus(bookingId, 'Cancelled');
      if (!mounted) return;
      _showSnackBar('Booking cancelled');
    } catch (_) {
      if (!mounted) return;
      _showSnackBar('Could not cancel booking');
    }
  }

  Future<void> _deleteBooking(String bookingId) async {
    try {
      await widget.firestoreService.deleteBooking(bookingId);
      if (!mounted) return;
      _showSnackBar('Booking deleted');
    } catch (_) {
      if (!mounted) return;
      _showSnackBar('Could not delete booking');
    }
  }

  Future<void> _showEditDialog(Booking booking) async {
    DateTime selectedDate = booking.date;
    final TextEditingController timeController =
        TextEditingController(text: booking.time);
    final TextEditingController guestsController =
        TextEditingController(text: booking.guests.toString());

    final updated = await showDialog<bool>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Edit booking'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Date: ${_formatDate(selectedDate)}'),
                  TextButton(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: selectedDate,
                        firstDate: DateTime.now(),
                        lastDate: DateTime.now().add(const Duration(days: 90)),
                      );
                      if (picked != null) {
                        setDialogState(() => selectedDate = picked);
                      }
                    },
                    child: const Text('Change date'),
                  ),
                  TextField(
                    controller: timeController,
                    decoration: const InputDecoration(labelText: 'Time'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: guestsController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Guests'),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Close'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final guests = int.tryParse(guestsController.text.trim());
                    final time = timeController.text.trim();
                    if (guests == null || guests < 1 || time.isEmpty) {
                      _showSnackBar('Enter a valid time and guest count');
                      return;
                    }
                    if (_isSaving) return;
                    setState(() => _isSaving = true);
                    try {
                      await widget.firestoreService.updateBooking(
                        bookingId: booking.id,
                        date: selectedDate,
                        time: time,
                        guests: guests,
                      );
                      if (!mounted) return;
                      Navigator.pop(context, true);
                      _showSnackBar('Booking updated');
                    } catch (_) {
                      if (!mounted) return;
                      _showSnackBar('Could not update booking');
                    } finally {
                      if (mounted) {
                        setState(() => _isSaving = false);
                      }
                    }
                  },
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );

    timeController.dispose();
    guestsController.dispose();

    if (updated == true && mounted) {
      setState(() {});
    }
  }

  Future<void> _confirmDelete(Booking booking) async {
    final approved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete booking'),
        content: Text('Delete your booking at ${booking.restaurantName}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (approved == true) {
      await _deleteBooking(booking.id);
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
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

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return AppShell(
        title: 'My Bookings',
        currentIndex: 2,
        child: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text('Sign in to see your bookings.'),
          ),
        ),
      );
    }

    return AppShell(
      title: 'My Bookings',
      currentIndex: 2,
      child: StreamBuilder<List<Booking>>(
        stream: widget.firestoreService.streamBookingsForUser(user.uid),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text('Could not load your bookings.'),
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
                child: Text('No bookings yet. Reserve a table to get started.'),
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
                child: ListTile(
                  contentPadding: const EdgeInsets.all(16),
                  title: Text(booking.restaurantName),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      '${booking.displayDate} • ${booking.time} • ${booking.guests} guests\n${booking.tableLabel} • ${booking.tableType}',
                    ),
                  ),
                  trailing: Wrap(
                    spacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (booking.status == 'Pending')
                        TextButton(
                          onPressed: () => _cancelBooking(booking.id),
                          child: const Text('Cancel'),
                        )
                      else
                        Chip(label: Text(booking.status)),
                      PopupMenuButton<String>(
                        onSelected: (value) {
                          if (value == 'edit') {
                            _showEditDialog(booking);
                          } else if (value == 'delete') {
                            _confirmDelete(booking);
                          }
                        },
                        itemBuilder: (context) => const [
                          PopupMenuItem<String>(
                            value: 'edit',
                            child: Text('Edit'),
                          ),
                          PopupMenuItem<String>(
                            value: 'delete',
                            child: Text('Delete'),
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
