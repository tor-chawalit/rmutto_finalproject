import 'package:cloud_firestore/cloud_firestore.dart';
import 'modifier_model.dart';

class OrderItem {
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'menuItemId': menuItemId,
      'menuItemName': menuItemName,
      'basePrice': basePrice,
      'selectedModifiers': selectedModifiers.map((e) => e.toJson()).toList(),
      'quantity': quantity,
      'specialInstructions': specialInstructions,
      'isAvailable': isAvailable,
      'cancelReason': cancelReason,
    };
  }

  factory OrderItem.fromJson(Map<String, dynamic> json) {
    return OrderItem(
      id: json['id'],
      menuItemId: json['menuItemId'],
      menuItemName: json['menuItemName'],
      basePrice: (json['basePrice'] as num).toDouble(),
      selectedModifiers: (json['selectedModifiers'] as List)
          .map((e) => Modifier.fromJson(e))
          .toList(),
      quantity: json['quantity'],
      specialInstructions: json['specialInstructions'],
      isAvailable: json['isAvailable'] ?? true,
      cancelReason: json['cancelReason'],
    );
  }
  final String id;
  final String menuItemId;
  final String menuItemName;
  final double basePrice;
  final List<Modifier> selectedModifiers;
  final int quantity;
  final String? specialInstructions;
  final bool isAvailable; // true = มี, false = ร้านยกเลิก
  final String? cancelReason; // เหตุผลที่ร้านยกเลิกเมนูนี้

  OrderItem({
    required this.id,
    required this.menuItemId,
    required this.menuItemName,
    required this.basePrice,
    required this.selectedModifiers,
    required this.quantity,
    this.specialInstructions,
    this.isAvailable = true,
    this.cancelReason,
  });

  /// Calculate subtotal: (basePrice + modifier prices) * quantity
  /// Returns 0 if item is not available (cancelled by restaurant)
  double calculateSubtotal() {
    if (!isAvailable) return 0.0;
    double modifierTotal = selectedModifiers.fold(
      0.0,
      (sum, modifier) => sum + modifier.price,
    );
    return (basePrice + modifierTotal) * quantity;
  }

  /// Get total modifier price for display
  double get modifierPrice {
    return selectedModifiers.fold(0.0, (sum, modifier) => sum + modifier.price);
  }

  /// Get price per item (including modifiers)
  double get pricePerItem {
    return basePrice + modifierPrice;
  }

  /// Check if item has modifiers
  bool get hasModifiers => selectedModifiers.isNotEmpty;

  /// Check if item has special instructions
  bool get hasSpecialInstructions =>
      specialInstructions != null && specialInstructions!.isNotEmpty;

  // Firestore serialization
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'menuItemId': menuItemId,
      'menuItemName': menuItemName,
      'basePrice': basePrice,
      'selectedModifiers': selectedModifiers.map((m) => m.toMap()).toList(),
      'quantity': quantity,
      'specialInstructions': specialInstructions,
      'isAvailable': isAvailable,
      'cancelReason': cancelReason,
      'subtotal': calculateSubtotal(),
    };
  }

  factory OrderItem.fromMap(Map<String, dynamic> map) {
    return OrderItem(
      id: map['id'] ?? '',
      menuItemId: map['menuItemId'] ?? '',
      menuItemName: map['menuItemName'] ?? '',
      basePrice: (map['basePrice'] ?? 0).toDouble(),
      selectedModifiers:
          (map['selectedModifiers'] as List<dynamic>?)
              ?.map((m) => Modifier.fromMap(m as Map<String, dynamic>))
              .toList() ??
          [],
      quantity: map['quantity'] ?? 1,
      specialInstructions: map['specialInstructions'],
      isAvailable: map['isAvailable'] ?? true,
      cancelReason: map['cancelReason'],
    );
  }

  factory OrderItem.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return OrderItem.fromMap(data);
  }

  Map<String, dynamic> toFirestore() {
    return toMap();
  }

  // CopyWith method for immutability
  OrderItem copyWith({
    String? id,
    String? menuItemId,
    String? menuItemName,
    double? basePrice,
    List<Modifier>? selectedModifiers,
    int? quantity,
    String? specialInstructions,
    bool? isAvailable,
    String? cancelReason,
  }) {
    return OrderItem(
      id: id ?? this.id,
      menuItemId: menuItemId ?? this.menuItemId,
      menuItemName: menuItemName ?? this.menuItemName,
      basePrice: basePrice ?? this.basePrice,
      selectedModifiers: selectedModifiers ?? this.selectedModifiers,
      quantity: quantity ?? this.quantity,
      specialInstructions: specialInstructions ?? this.specialInstructions,
      isAvailable: isAvailable ?? this.isAvailable,
      cancelReason: cancelReason ?? this.cancelReason,
    );
  }

  // Equality operators
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is OrderItem &&
        other.id == id &&
        other.menuItemId == menuItemId &&
        other.menuItemName == menuItemName &&
        other.basePrice == basePrice &&
        _listEquals(other.selectedModifiers, selectedModifiers) &&
        other.quantity == quantity &&
        other.specialInstructions == specialInstructions;
  }

  @override
  int get hashCode {
    return id.hashCode ^
        menuItemId.hashCode ^
        menuItemName.hashCode ^
        basePrice.hashCode ^
        selectedModifiers.hashCode ^
        quantity.hashCode ^
        (specialInstructions?.hashCode ?? 0);
  }

  bool _listEquals<T>(List<T>? a, List<T>? b) {
    if (a == null) return b == null;
    if (b == null || a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  String toString() {
    return 'OrderItem(id: $id, menuItemName: $menuItemName, quantity: $quantity, subtotal: ${calculateSubtotal()})';
  }
}
