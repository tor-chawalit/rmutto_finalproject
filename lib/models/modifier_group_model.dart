import 'modifier_model.dart';

/// ModifierGroup Model - กลุ่มของตัวเลือก
/// เช่น "เลือกเนื้อสัตว์", "เพิ่มไข่"
class ModifierGroup {
  final String id;
  final String name; // ชื่อกลุ่ม เช่น "เลือกเนื้อสัตว์", "เพิ่มไข่"
  final int
  minSelection; // จำนวนขั้นต่ำที่ต้องเลือก (0 = ไม่บังคับ, 1 = ต้องเลือก)
  final int maxSelection; // จำนวนสูงสุดที่เลือกได้
  final List<Modifier> modifiers; // รายการตัวเลือกในกลุ่ม

  ModifierGroup({
    required this.id,
    required this.name,
    this.minSelection = 0,
    this.maxSelection = 1,
    this.modifiers = const [],
  });

  // ✅ สร้าง ModifierGroup จาก Map (Firestore)
  factory ModifierGroup.fromMap(Map<String, dynamic> map) {
    final modifiersList =
        (map['modifiers'] as List<dynamic>?)
            ?.map((m) => Modifier.fromMap(m as Map<String, dynamic>))
            .toList() ??
        [];

    return ModifierGroup(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      minSelection: map['minSelection'] ?? 0,
      maxSelection: map['maxSelection'] ?? 1,
      modifiers: modifiersList,
    );
  }

  // ✅ แปลง ModifierGroup เป็น Map (บันทึกลง Firestore)
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'minSelection': minSelection,
      'maxSelection': maxSelection,
      'modifiers': modifiers.map((m) => m.toMap()).toList(),
    };
  }

  // ✅ Helper Methods
  bool get isRequired => minSelection > 0; // กลุ่มนี้บังคับเลือกหรือไม่
  bool get allowMultiple => maxSelection > 1; // เลือกได้หลายอย่างหรือไม่

  /// เช็คว่าการเลือก modifiers ถูกต้องตามกฎหรือไม่
  bool isValidSelection(List<Modifier> selectedModifiers) {
    final count = selectedModifiers.length;
    return count >= minSelection && count <= maxSelection;
  }

  /// ดึง modifiers ที่เปิดขายอยู่
  List<Modifier> get availableModifiers {
    return modifiers.where((m) => m.available).toList();
  }

  /// ดึง modifier ที่เป็น default
  List<Modifier> get defaultModifiers {
    return modifiers.where((m) => m.isDefault && m.available).toList();
  }

  // ✅ CopyWith
  ModifierGroup copyWith({
    String? id,
    String? name,
    int? minSelection,
    int? maxSelection,
    List<Modifier>? modifiers,
  }) {
    return ModifierGroup(
      id: id ?? this.id,
      name: name ?? this.name,
      minSelection: minSelection ?? this.minSelection,
      maxSelection: maxSelection ?? this.maxSelection,
      modifiers: modifiers ?? this.modifiers,
    );
  }

  @override
  String toString() {
    return 'ModifierGroup(id: $id, name: $name, min: $minSelection, max: $maxSelection, modifiers: ${modifiers.length})';
  }
}
