/// Modifier Model - ตัวเลือกเสริมเดี่ยวๆ
/// เช่น "ไก่", "หมู", "ไข่ดาว"
class Modifier {
  Map<String, dynamic> toJson() => toMap();
  factory Modifier.fromJson(Map<String, dynamic> json) =>
      Modifier.fromMap(json);
  final String id;
  final String name; // ชื่อตัวเลือก เช่น "ไก่", "หมู", "ไข่ดาว"
  final double price; // ราคาเพิ่ม (0 = ไม่มีค่าใช้จ่ายเพิ่ม)
  final bool available; // เปิด/ปิดขาย (ร้านสามารถปิดได้เมื่อวัตถุดิบหมด)
  final bool isDefault; // ตัวเลือกเริ่มต้น (เลือกไว้ให้อัตโนมัติ)

  Modifier({
    required this.id,
    required this.name,
    this.price = 0.0,
    this.available = true,
    this.isDefault = false,
  });

  // ✅ สร้าง Modifier จาก Map (Firestore)
  factory Modifier.fromMap(Map<String, dynamic> map) {
    return Modifier(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      price: (map['price'] ?? 0.0).toDouble(),
      available: map['available'] ?? true,
      isDefault: map['isDefault'] ?? false,
    );
  }

  // ✅ แปลง Modifier เป็น Map (บันทึกลง Firestore)
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'price': price,
      'available': available,
      'isDefault': isDefault,
    };
  }

  // ✅ CopyWith (สำหรับอัพเดทบางฟิลด์)
  Modifier copyWith({
    String? id,
    String? name,
    double? price,
    bool? available,
    bool? isDefault,
  }) {
    return Modifier(
      id: id ?? this.id,
      name: name ?? this.name,
      price: price ?? this.price,
      available: available ?? this.available,
      isDefault: isDefault ?? this.isDefault,
    );
  }

  @override
  String toString() {
    return 'Modifier(id: $id, name: $name, price: $price฿, available: $available)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Modifier && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
