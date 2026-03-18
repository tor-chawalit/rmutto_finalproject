import 'package:flutter/foundation.dart';
import '../models/order_item_model.dart';
import '../models/restaurant_model.dart';
import '../models/modifier_model.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// Cart Service - Singleton pattern for global cart management

class CartService extends ChangeNotifier {
  static final CartService _instance = CartService._internal();
  factory CartService() => _instance;
  CartService._internal() {
    loadCart();
  }
  static const String _cartPrefsKey = 'cart_data';
  static const String _restaurantsPrefsKey = 'cart_restaurants';

  /// โหลดข้อมูลตะกร้าจาก SharedPreferences (เรียกตอนเริ่มแอพ)
  Future<void> loadCart() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cartJson = prefs.getString(_cartPrefsKey);
      final restaurantsJson = prefs.getString(_restaurantsPrefsKey);

      if (cartJson != null) {
        final decoded = json.decode(cartJson) as Map<String, dynamic>;
        _cartMap.clear();
        decoded.forEach((restaurantId, itemsList) {
          final items = (itemsList as List)
              .map((itemJson) => OrderItem.fromJson(itemJson))
              .toList();
          _cartMap[restaurantId] = items;
        });
      }

      if (restaurantsJson != null) {
        final decoded = json.decode(restaurantsJson) as Map<String, dynamic>;
        _restaurantsMap.clear();
        decoded.forEach((restaurantId, restaurantJson) {
          // ✅ แปลงกลับเป็น Object RestaurantModel เพื่อดึงรูปภาพมาใช้
          _restaurantsMap[restaurantId] = RestaurantModel.fromJson(
            restaurantJson,
          );
        });
      }

      notifyListeners();
      print("โหลดข้อมูลสำเร็จ: ${_restaurantsMap.length} ร้าน");
    } catch (e) {
      print("Error loading cart: $e");
    }
  }

  /// บันทึกข้อมูลตะกร้าลง SharedPreferences
  Future<void> saveCart() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // 1. เซฟรายการอาหาร
      final cartJson = json.encode(
        _cartMap.map(
          (key, value) =>
              MapEntry(key, value.map((item) => item.toJson()).toList()),
        ),
      );

      // ✅ 2. เซฟข้อมูลร้านค้า (สำคัญมากเพื่อให้รูปภาพไม่หาย)
      final restaurantsJson = json.encode(
        _restaurantsMap.map((key, value) => MapEntry(key, value.toJson())),
      );

      await prefs.setString(_cartPrefsKey, cartJson);
      await prefs.setString(_restaurantsPrefsKey, restaurantsJson);

      print("บันทึกลงเครื่องสำเร็จ: $restaurantsJson"); // เอาไว้เช็คใน Console
    } catch (e) {
      print("Error saving cart: $e");
    }
  }

  // Map<restaurantId, List<OrderItem>>
  final Map<String, List<OrderItem>> _cartMap = {};
  // Map<restaurantId, RestaurantModel>
  final Map<String, RestaurantModel> _restaurantsMap = {};

  // Getters
  Map<String, List<OrderItem>> get cartMap => _cartMap;
  Map<String, RestaurantModel> get restaurantsMap => _restaurantsMap;

  /// รวมจำนวนสินค้าทั้งหมดในทุกร้าน
  int get totalQuantity {
    int sum = 0;
    _cartMap.values.forEach((list) {
      sum += list.fold(0, (s, item) => s + item.quantity);
    });
    return sum;
  }

  /// รวมจำนวนรายการทั้งหมดในทุกร้าน
  int get itemCount {
    int count = 0;
    _cartMap.values.forEach((list) => count += list.length);
    return count;
  }

  bool get isEmpty =>
      _cartMap.isEmpty || _cartMap.values.every((list) => list.isEmpty);
  bool get isNotEmpty => !isEmpty;

  /// รวมราคาสินค้าทั้งหมด (ทุกร้าน)
  double get subtotal {
    double sum = 0.0;
    _cartMap.values.forEach((list) {
      sum += list.fold(0.0, (s, item) => s + item.calculateSubtotal());
    });
    return sum;
  }

  /// Delivery fee (example: 0 for now)
  double get deliveryFee => 0.0;
  double get serviceFee => 0.0;
  double get totalAmount => subtotal + deliveryFee + serviceFee;

  /// เพิ่มสินค้าเข้า cart ของร้านนั้น ๆ
  void addItem(RestaurantModel restaurant, OrderItem newItem) {
    final restaurantId = restaurant.restaurantId;

    if (!_cartMap.containsKey(restaurantId)) {
      _cartMap[restaurantId] = [];
      _restaurantsMap[restaurantId] = restaurant;
    }

    final items = _cartMap[restaurantId]!;
    int existingIndex = -1;

    for (int i = 0; i < items.length; i++) {
      if (items[i].menuItemId == newItem.menuItemId &&
          _hasSameModifiers(
            items[i].selectedModifiers,
            newItem.selectedModifiers,
          )) {
        existingIndex = i;
        break;
      }
    }

    if (existingIndex != -1) {
      final existingItem = items[existingIndex];
      items[existingIndex] = existingItem.copyWith(
        quantity: existingItem.quantity + newItem.quantity,
      );
    } else {
      items.add(newItem);
    }

    // ✅ 2. ต้องเรียก saveCart() ทุกครั้งที่มีการเปลี่ยนแปลง
    saveCart();
    notifyListeners();
  }

  /// ดึงรายการอาหารเฉพาะร้าน
  List<OrderItem> getItemsByRestaurant(String restaurantId) {
    return List.unmodifiable(_cartMap[restaurantId] ?? []);
  }

  /// คำนวณราคารวมแยกตามแต่ละร้าน
  double getSubtotalByRestaurant(String restaurantId) {
    final items = _cartMap[restaurantId] ?? [];
    return items.fold(0.0, (sum, item) => sum + item.calculateSubtotal());
  }

  /// อัปเดตจำนวนสินค้าในร้านนั้น ๆ
  void updateQuantity(String restaurantId, int index, int newQuantity) {
    final items = _cartMap[restaurantId];
    if (items == null || index < 0 || index >= items.length) return;

    if (newQuantity <= 0) {
      removeItem(restaurantId, index);
    } else {
      items[index] = OrderItem(
        id: items[index].id,
        menuItemId: items[index].menuItemId,
        menuItemName: items[index].menuItemName,
        basePrice: items[index].basePrice,
        quantity: newQuantity,
        selectedModifiers: items[index].selectedModifiers,
        specialInstructions: items[index].specialInstructions,
      );
      saveCart();
      notifyListeners();
    }
  }

  /// ลบสินค้าออกจากร้านนั้น ๆ
  void removeItem(String restaurantId, int index) {
    final items = _cartMap[restaurantId];
    if (items == null || index < 0 || index >= items.length) return;
    items.removeAt(index);

    // ถ้าไม่มีสินค้าเหลือในร้านนั้น ให้ลบร้านออกจาก map
    if (items.isEmpty) {
      _cartMap.remove(restaurantId);
      _restaurantsMap.remove(restaurantId);
    }

    saveCart();
    notifyListeners();
  }

  /// ล้างตะกร้าทั้งหมด (ทุกร้าน)
  void clearCart() {
    _cartMap.clear();
    _restaurantsMap.clear();
    saveCart();
    notifyListeners();
  }

  /// เปรียบเทียบ modifiers ว่าเหมือนกันหรือไม่
  bool _hasSameModifiers(List<Modifier> list1, List<Modifier> list2) {
    if (list1.length != list2.length) return false;
    final sorted1 = List<Modifier>.from(list1)
      ..sort((a, b) => a.id.compareTo(b.id));
    final sorted2 = List<Modifier>.from(list2)
      ..sort((a, b) => a.id.compareTo(b.id));
    for (int i = 0; i < sorted1.length; i++) {
      if (sorted1[i].id != sorted2[i].id) {
        return false;
      }
    }
    return true;
  }

  /// ดึง OrderItem เฉพาะ index ในร้านนั้น (สำหรับแสดงผล)
  OrderItem? getItem(String restaurantId, int index) {
    final items = _cartMap[restaurantId];
    if (items == null || index < 0 || index >= items.length) return null;
    return items[index];
  }

  void clearCartByRestaurant(String restaurantId) {
    _cartMap.remove(restaurantId);
    _restaurantsMap.remove(restaurantId);
    saveCart();
    notifyListeners();
  }
}
