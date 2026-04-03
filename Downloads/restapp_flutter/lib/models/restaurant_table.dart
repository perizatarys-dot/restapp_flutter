class RestaurantTable {
  final String id;
  final String restaurantId;
  final String label;
  final int seats;
  final String type;
  final bool isAvailable;

  RestaurantTable({
    required this.id,
    required this.restaurantId,
    required this.label,
    required this.seats,
    required this.type,
    required this.isAvailable,
  });

  RestaurantTable copyWith({
    String? id,
    String? restaurantId,
    String? label,
    int? seats,
    String? type,
    bool? isAvailable,
  }) {
    return RestaurantTable(
      id: id ?? this.id,
      restaurantId: restaurantId ?? this.restaurantId,
      label: label ?? this.label,
      seats: seats ?? this.seats,
      type: type ?? this.type,
      isAvailable: isAvailable ?? this.isAvailable,
    );
  }
}
