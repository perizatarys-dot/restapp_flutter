import 'package:flutter/foundation.dart';

import '../models/restaurant_table.dart';

class LocalTableStore extends ChangeNotifier {
  final List<RestaurantTable> _tables = <RestaurantTable>[
    RestaurantTable(
      id: 't1',
      restaurantId: 'rest_001',
      label: 'Table 1',
      seats: 2,
      type: 'Window',
      isAvailable: true,
    ),
    RestaurantTable(
      id: 't2',
      restaurantId: 'rest_001',
      label: 'Table 2',
      seats: 4,
      type: 'Family',
      isAvailable: false,
    ),
    RestaurantTable(
      id: 't3',
      restaurantId: 'rest_001',
      label: 'VIP 1',
      seats: 6,
      type: 'VIP',
      isAvailable: true,
    ),
    RestaurantTable(
      id: 't4',
      restaurantId: 'rest_002',
      label: 'Window 1',
      seats: 2,
      type: 'Window',
      isAvailable: true,
    ),
    RestaurantTable(
      id: 't5',
      restaurantId: 'rest_002',
      label: 'Table 1',
      seats: 4,
      type: 'Standard',
      isAvailable: true,
    ),
    RestaurantTable(
      id: 't6',
      restaurantId: 'rest_002',
      label: 'Outdoor 1',
      seats: 4,
      type: 'Outdoor',
      isAvailable: true,
    ),
    RestaurantTable(
      id: 't7',
      restaurantId: 'rest_003',
      label: 'Coffee Corner 1',
      seats: 2,
      type: 'Booth',
      isAvailable: true,
    ),
    RestaurantTable(
      id: 't8',
      restaurantId: 'rest_003',
      label: 'Window 1',
      seats: 2,
      type: 'Window',
      isAvailable: true,
    ),
    RestaurantTable(
      id: 't9',
      restaurantId: 'rest_003',
      label: 'Table 1',
      seats: 4,
      type: 'Standard',
      isAvailable: true,
    ),
    RestaurantTable(
      id: 't10',
      restaurantId: 'rest_004',
      label: 'Family 1',
      seats: 4,
      type: 'Family',
      isAvailable: true,
    ),
    RestaurantTable(
      id: 't11',
      restaurantId: 'rest_004',
      label: 'Family 2',
      seats: 4,
      type: 'Family',
      isAvailable: true,
    ),
    RestaurantTable(
      id: 't12',
      restaurantId: 'rest_004',
      label: 'VIP 1',
      seats: 6,
      type: 'VIP',
      isAvailable: true,
    ),
    RestaurantTable(
      id: 't13',
      restaurantId: 'rest_005',
      label: 'Outdoor 1',
      seats: 4,
      type: 'Outdoor',
      isAvailable: true,
    ),
    RestaurantTable(
      id: 't14',
      restaurantId: 'rest_005',
      label: 'Outdoor 2',
      seats: 4,
      type: 'Outdoor',
      isAvailable: true,
    ),
    RestaurantTable(
      id: 't15',
      restaurantId: 'rest_005',
      label: 'VIP 1',
      seats: 6,
      type: 'VIP',
      isAvailable: true,
    ),
  ];
  int _nextId = 16;

  List<RestaurantTable> tablesForRestaurant(String restaurantId) {
    final tables =
        _tables.where((table) => table.restaurantId == restaurantId).toList();
    tables.sort((a, b) => a.label.compareTo(b.label));
    return List<RestaurantTable>.unmodifiable(tables);
  }

  int availableCount(String restaurantId) {
    return _tables
        .where((table) => table.restaurantId == restaurantId && table.isAvailable)
        .length;
  }

  List<RestaurantTable> availableTablesForBooking(String restaurantId, int guests) {
    final tables = _tables
        .where(
          (table) =>
              table.restaurantId == restaurantId &&
              table.isAvailable &&
              table.seats >= guests,
        )
        .toList();
    tables.sort((a, b) => a.label.compareTo(b.label));
    return List<RestaurantTable>.unmodifiable(tables);
  }

  void toggleTableAvailability(String tableId) {
    final index = _tables.indexWhere((item) => item.id == tableId);
    if (index == -1) return;
    _tables[index] = _tables[index].copyWith(
      isAvailable: !_tables[index].isAvailable,
    );
    notifyListeners();
  }

  void addTables({
    required String restaurantId,
    required String baseLabel,
    required int count,
    required int seats,
    required String type,
  }) {
    final normalizedBase = baseLabel.trim();
    final nextNumber = _nextLabelNumber(
      restaurantId: restaurantId,
      baseLabel: normalizedBase,
    );

    for (var i = 0; i < count; i++) {
      final suffix = count == 1 && nextNumber == 1 ? '' : ' ${nextNumber + i}';
      _tables.add(
        RestaurantTable(
          id: 't${_nextId++}',
          restaurantId: restaurantId,
          label: '$normalizedBase$suffix',
          seats: seats,
          type: type,
          isAvailable: true,
        ),
      );
    }
    notifyListeners();
  }

  void updateTable(RestaurantTable updatedTable) {
    final index = _tables.indexWhere((item) => item.id == updatedTable.id);
    if (index == -1) return;
    _tables[index] = updatedTable;
    notifyListeners();
  }

  void deleteTable(String tableId) {
    _tables.removeWhere((item) => item.id == tableId);
    notifyListeners();
  }

  int _nextLabelNumber({
    required String restaurantId,
    required String baseLabel,
  }) {
    final escapedBase = RegExp.escape(baseLabel);
    final numberedPattern = RegExp('^$escapedBase(?:\\s+(\\d+))?\$');

    var maxNumber = 0;
    for (final table in _tables.where((item) => item.restaurantId == restaurantId)) {
      final match = numberedPattern.firstMatch(table.label.trim());
      if (match == null) continue;
      final value = int.tryParse(match.group(1) ?? '1') ?? 1;
      if (value > maxNumber) {
        maxNumber = value;
      }
    }
    return maxNumber + 1;
  }
}
