import 'package:cloud_firestore/cloud_firestore.dart';

class Booking {
  const Booking({
    required this.id,
    required this.userId,
    required this.restaurantId,
    required this.restaurantName,
    required this.tableId,
    required this.tableLabel,
    required this.tableType,
    required this.date,
    required this.time,
    required this.guests,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final String userId;
  final String restaurantId;
  final String restaurantName;
  final String tableId;
  final String tableLabel;
  final String tableType;
  final DateTime date;
  final String time;
  final int guests;
  final String status;
  final DateTime? createdAt;

  String get displayDate {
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

  Booking copyWith({
    String? id,
    String? userId,
    String? restaurantId,
    String? restaurantName,
    String? tableId,
    String? tableLabel,
    String? tableType,
    DateTime? date,
    String? time,
    int? guests,
    String? status,
    DateTime? createdAt,
  }) {
    return Booking(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      restaurantId: restaurantId ?? this.restaurantId,
      restaurantName: restaurantName ?? this.restaurantName,
      tableId: tableId ?? this.tableId,
      tableLabel: tableLabel ?? this.tableLabel,
      tableType: tableType ?? this.tableType,
      date: date ?? this.date,
      time: time ?? this.time,
      guests: guests ?? this.guests,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  factory Booking.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};
    return Booking(
      id: doc.id,
      userId: (data['userId'] as String?)?.trim() ?? '',
      restaurantId: (data['restaurantId'] as String?)?.trim() ?? '',
      restaurantName: (data['restaurantName'] as String?)?.trim() ?? 'Restaurant',
      tableId: (data['tableId'] as String?)?.trim() ?? '',
      tableLabel: (data['tableLabel'] as String?)?.trim() ?? 'Any table',
      tableType: (data['tableType'] as String?)?.trim() ?? 'Standard',
      date: _toDateTime(data['date']) ?? DateTime.now(),
      time: (data['time'] as String?)?.trim() ?? '',
      guests: _toInt(data['guests']),
      status: (data['status'] as String?)?.trim() ?? 'Pending',
      createdAt: _toDateTime(data['createdAt']),
    );
  }

  static DateTime? _toDateTime(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  static int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 1;
    return 1;
  }
}
