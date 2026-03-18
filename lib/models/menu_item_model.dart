import 'package:cloud_firestore/cloud_firestore.dart';
import 'modifier_group_model.dart';

/// MenuItem Model - เมนูอาหาร
class MenuItemModel {
  final String menuItemId;
  final String restaurantId; // ID ร้านเจ้าของเมนู
  final String name; // ชื่อเมนู
  final String description; // คำอธิบาย
  final double price; // ราคาหลัก (ก่อนเพิ่ม modifiers)
  final String? imageUrl; // รูปภาพเมนู (URL)
  final String? menuImage; // รูปภาพเมนู (Base64)
  final String category; // หมวดหมู่ เช่น "ข้าวแกง", "ผัด", "ทอด"
  final bool available; // เปิด/ปิดขาย
  final bool isFeatured; // เมนูแนะนำ (ร้านตั้งเอง)
  final int orderCount; // จำนวนขาย (สำหรับคำนวณ Best Seller)
  final List<ModifierGroup> modifierGroups; // กลุ่มตัวเลือกเสริม
  final bool allowSpecialInstructions; // อนุญาตให้เขียนหมายเหตุหรือไม่
  final int maxInstructionsLength; // ความยาวหมายเหตุสูงสุด
  final DateTime createdAt;
  final DateTime updatedAt;

  MenuItemModel({
    required this.menuItemId,
    required this.restaurantId,
    required this.name,
    required this.description,
    required this.price,
    this.imageUrl,
    this.menuImage,
    required this.category,
    this.available = true,
    this.isFeatured = false,
    this.orderCount = 0,
    this.modifierGroups = const [],
    this.allowSpecialInstructions = true,
    this.maxInstructionsLength = 200,
    required this.createdAt,
    required this.updatedAt,
  });

  // ✅ สร้าง MenuItemModel จาก Firestore Document
  factory MenuItemModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    // แปลง modifierGroups จาก List<dynamic> เป็น List<ModifierGroup>
    final groupsList =
        (data['modifierGroups'] as List<dynamic>?)
            ?.map((g) => ModifierGroup.fromMap(g as Map<String, dynamic>))
            .toList() ??
        [];

    return MenuItemModel(
      menuItemId: doc.id,
      restaurantId: data['restaurantId'] ?? '',
      name: data['name'] ?? '',
      description: data['description'] ?? '',
      price: (data['price'] ?? 0.0).toDouble(),
      imageUrl: data['imageUrl'],
      menuImage: data['menuImage'],
      category: data['category'] ?? '',
      available: data['available'] ?? true,
      isFeatured: data['isFeatured'] ?? false,
      orderCount: data['orderCount'] ?? 0,
      modifierGroups: groupsList,
      allowSpecialInstructions: data['allowSpecialInstructions'] ?? true,
      maxInstructionsLength: data['maxInstructionsLength'] ?? 200,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
    );
  }

  // ✅ แปลง MenuItemModel เป็น Map สำหรับบันทึกลง Firestore
  Map<String, dynamic> toFirestore() {
    return {
      'restaurantId': restaurantId,
      'name': name,
      'description': description,
      'price': price,
      'imageUrl': imageUrl,
      'menuImage': menuImage,
      'category': category,
      'available': available,
      'isFeatured': isFeatured,
      'orderCount': orderCount,
      'modifierGroups': modifierGroups.map((g) => g.toMap()).toList(),
      'allowSpecialInstructions': allowSpecialInstructions,
      'maxInstructionsLength': maxInstructionsLength,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  // ✅ Helper Methods

  /// เมนูนี้มี modifiers หรือไม่
  bool get hasModifiers => modifierGroups.isNotEmpty;

  /// เมนูนี้เป็น Best Seller หรือไม่ (ขายไปแล้วมากกว่า 50 รายการ)
  bool get isBestSeller => orderCount >= 50;

  // getter menuImage มีใน field แล้ว

  /// คำนวณราคารวม (ราคาหลัก + modifiers ที่เลือก)
  double calculateTotalPrice(List<String> selectedModifierIds) {
    double total = price;

    for (final group in modifierGroups) {
      for (final modifier in group.modifiers) {
        if (selectedModifierIds.contains(modifier.id)) {
          total += modifier.price;
        }
      }
    }

    return total;
  }

  /// ตรวจสอบว่ากลุ่ม modifiers ที่จำเป็นถูกเลือกครบหรือไม่
  bool areRequiredModifiersSelected(List<String> selectedModifierIds) {
    for (final group in modifierGroups) {
      if (group.isRequired) {
        final selectedInGroup = group.modifiers
            .where((m) => selectedModifierIds.contains(m.id))
            .length;
        if (selectedInGroup < group.minSelection) {
          return false;
        }
      }
    }
    return true;
  }

  // ✅ CopyWith (สำหรับอัพเดทบางฟิลด์)
  MenuItemModel copyWith({
    String? name,
    String? description,
    double? price,
    String? imageUrl,
    String? menuImage,
    String? category,
    bool? available,
    bool? isFeatured,
    int? orderCount,
    List<ModifierGroup>? modifierGroups,
    bool? allowSpecialInstructions,
    int? maxInstructionsLength,
  }) {
    return MenuItemModel(
      menuItemId: menuItemId,
      restaurantId: restaurantId,
      name: name ?? this.name,
      description: description ?? this.description,
      price: price ?? this.price,
      imageUrl: imageUrl ?? this.imageUrl,
      menuImage: menuImage ?? this.menuImage,
      category: category ?? this.category,
      available: available ?? this.available,
      isFeatured: isFeatured ?? this.isFeatured,
      orderCount: orderCount ?? this.orderCount,
      modifierGroups: modifierGroups ?? this.modifierGroups,
      allowSpecialInstructions:
          allowSpecialInstructions ?? this.allowSpecialInstructions,
      maxInstructionsLength:
          maxInstructionsLength ?? this.maxInstructionsLength,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }

  @override
  String toString() {
    return 'MenuItemModel(id: $menuItemId, name: $name, price: $price฿, available: $available, featured: $isFeatured, orderCount: $orderCount)';
  }
}
