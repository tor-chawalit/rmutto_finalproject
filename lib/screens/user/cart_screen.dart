import 'dart:ui';

import 'package:final_project_69/models/restaurant_model.dart';
import 'package:flutter/material.dart';
import '../../constants/colors.dart';
import '../../services/cart_service.dart';
import '../../models/order_item_model.dart';
import 'order_confirmation_screen.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final CartService _cartService = CartService();

  @override
  Widget build(BuildContext context) {
    final restaurantIds = _cartService.cartMap.keys.toList();
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Text(
              'ตะกร้าสินค้า',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 22,
                letterSpacing: -0.5,
              ),
            ),
          ],
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          if (_cartService.isNotEmpty)
            TextButton.icon(
              onPressed: () => _showClearCartDialog(),
              icon: const Icon(Icons.delete_outline, color: Colors.white),
              label: const Text(
                'ล้างตะกร้าทั้งหมด',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
              style: TextButton.styleFrom(
                foregroundColor: Colors.white,
                textStyle: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [AppColors.background, Colors.white],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: _cartService.isEmpty
            ? _buildEmptyCart()
            : ListView.separated(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 18,
                ),
                itemCount: restaurantIds.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final restaurantId = restaurantIds[index];
                  final restaurant = _cartService.restaurantsMap[restaurantId]!;
                  final cartItems = _cartService.cartMap[restaurantId]!;
                  final subtotal = cartItems.fold(
                    0.0,
                    (sum, item) => sum + item.calculateSubtotal(),
                  );
                  return Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.08),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                      border: Border.all(
                        color: AppColors.borderLight,
                        width: 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 26,
                                backgroundColor: AppColors.primary.withOpacity(
                                  0.15,
                                ),
                                child:
                                    (restaurant.restaurantImage != null &&
                                        restaurant.restaurantImage!.isNotEmpty)
                                    ? ClipOval(
                                        child: Image.network(
                                          restaurant.restaurantImage!,
                                          width: 48,
                                          height: 48,
                                          fit: BoxFit.cover,
                                          errorBuilder:
                                              (context, error, stackTrace) =>
                                                  const Icon(
                                                    Icons.storefront,
                                                    color: AppColors.primary,
                                                    size: 32,
                                                  ),
                                        ),
                                      )
                                    : const Icon(
                                        Icons.storefront,
                                        color: AppColors.primary,
                                        size: 32,
                                      ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      restaurant.restaurantName,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 20,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    Text(
                                      'รวม ${cartItems.length} รายการ',
                                      style: const TextStyle(
                                        fontSize: 15,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: AppColors.error,
                                  size: 24,
                                ),
                                onPressed: () => _showClearCartDialog(
                                  restaurantId: restaurantId,
                                ),
                                tooltip: 'ล้างตะกร้าร้านนี้',
                              ),
                            ],
                          ),
                        ),
                        const Divider(height: 1, color: AppColors.borderLight),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: 12,
                            horizontal: 14,
                          ),
                          child: Column(
                            children: List.generate(
                              cartItems.length,
                              (itemIdx) => _buildCartItem(
                                cartItems[itemIdx],
                                itemIdx,
                                restaurantId,
                              ),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(20.0),
                          child: SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 18,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                elevation: 4,
                                textStyle: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18,
                                ),
                              ),
                              onPressed: () =>
                                  _proceedToCheckout(restaurant, cartItems),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.shopping_bag, size: 24),
                                  const SizedBox(width: 12),
                                  Text(
                                    'สั่งซื้อจากร้านนี้ (฿${subtotal.toStringAsFixed(2)})',
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
      ),
    );
  }

  /// Empty cart state
  Widget _buildEmptyCart() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.10),
                  blurRadius: 22,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            padding: const EdgeInsets.all(38),
            child: Icon(
              Icons.shopping_cart_outlined,
              size: 70,
              color: AppColors.primary.withOpacity(0.22),
            ),
          ),
          const SizedBox(height: 28),
          Text(
            'ตะกร้าสินค้าว่างเปล่า',
            style: TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.w800,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'เพิ่มสินค้าลงตะกร้าเพื่อสั่งซื้อ',
            style: TextStyle(fontSize: 16, color: AppColors.textLight),
          ),
          const SizedBox(height: 32),
          ElevatedButton.icon(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.restaurant, size: 22),
            label: const Text(
              'เลือกร้านอาหาร',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              elevation: 3,
            ),
          ),
        ],
      ),
    );
  }

  // ...ตัดออก: _buildRestaurantCartGroup ไม่ใช้แล้ว (รวมใน ListView.builder ตามรูปแบบใหม่)...

  /// Individual cart item (แยกร้าน)
  Widget _buildCartItem(OrderItem item, int index, String restaurantId) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Item name and delete button
          Row(
            children: [
              Expanded(
                child: Text(
                  item.menuItemName,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(
                  Icons.delete_outline,
                  color: Colors.red,
                  size: 22,
                ),
                onPressed: () => _confirmRemoveItem(restaurantId, index),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),

          // Selected modifiers
          if (item.selectedModifiers.isNotEmpty) ...[
            const SizedBox(height: 8),
            ...item.selectedModifiers.map(
              (modifier) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  children: [
                    const Icon(
                      Icons.add_circle_outline,
                      size: 14,
                      color: Colors.grey,
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        modifier.name,
                        style: TextStyle(
                          fontSize: 14,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    if (modifier.price > 0)
                      Text(
                        '+฿${modifier.price.toStringAsFixed(0)}',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],

          // Special instructions
          if (item.specialInstructions != null &&
              item.specialInstructions!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.edit_note, size: 16, color: Colors.orange),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      item.specialInstructions!,
                      style: const TextStyle(
                        fontSize: 13,
                        fontStyle: FontStyle.italic,
                        color: Colors.orange,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 12),

          // Quantity controls and price
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Quantity controls
              Row(
                children: [
                  _buildQuantityButton(
                    icon: Icons.remove,
                    onPressed: () {
                      setState(() {
                        _cartService.updateQuantity(
                          restaurantId,
                          index,
                          item.quantity - 1,
                        );
                      });
                    },
                  ),
                  Container(
                    width: 48,
                    alignment: Alignment.center,
                    child: Text(
                      '${item.quantity}',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  _buildQuantityButton(
                    icon: Icons.add,
                    onPressed: () {
                      setState(() {
                        _cartService.updateQuantity(
                          restaurantId,
                          index,
                          item.quantity + 1,
                        );
                      });
                    },
                  ),
                ],
              ),

              // Item subtotal
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.primary, AppColors.secondary],
                  ),
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withOpacity(0.15),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Text(
                  '฿${item.calculateSubtotal().toStringAsFixed(0)}',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Quantity button
  Widget _buildQuantityButton({
    required IconData icon,
    required VoidCallback onPressed,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.primary.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: IconButton(
        icon: Icon(icon, size: 18),
        color: AppColors.primary,
        onPressed: onPressed,
        padding: const EdgeInsets.all(4),
        constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
      ),
    );
  }

  /// Checkout button
  Widget _buildCheckoutButton() {
    final firstRestaurantId = _cartService.cartMap.keys.first;
    final restaurant = _cartService.restaurantsMap[firstRestaurantId]!;
    final cartItems = _cartService.cartMap[firstRestaurantId]!;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Price breakdown
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'ยอดรวม (${_cartService.totalQuantity} รายการ)',
                  style: TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                  ),
                ),
                Text(
                  '฿${_cartService.subtotal.toStringAsFixed(0)}',
                  style: TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'ยอดรวมทั้งหมด',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                Text(
                  '฿${_cartService.totalAmount.toStringAsFixed(0)}',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: () => _proceedToCheckout(restaurant, cartItems),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'ยืนยันคำสั่งซื้อ',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Confirm remove item dialog (แยกร้าน)
  void _confirmRemoveItem(String restaurantId, int index) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('ลบรายการ'),
        content: const Text('คุณต้องการลบรายการนี้ออกจากตะกร้าหรือไม่?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('ยกเลิก'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() {
                _cartService.removeItem(restaurantId, index);
              });
            },
            child: const Text('ลบ', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  /// Clear cart dialog (รองรับทั้งล้างร้านเดียว/ล้างทั้งหมด)
  void _showClearCartDialog({String? restaurantId}) {
    final isAll = restaurantId == null;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isAll ? 'ล้างตะกร้าทั้งหมด' : 'ล้างตะกร้าร้านนี้'),
        content: Text(
          isAll
              ? 'คุณต้องการลบสินค้าทั้งหมดออกจากตะกร้าหรือไม่?'
              : 'คุณต้องการลบสินค้าทั้งหมดของร้านนี้ออกจากตะกร้าหรือไม่?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('ยกเลิก'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() {
                if (isAll) {
                  _cartService.clearCart();
                } else {
                  _cartService.cartMap.remove(restaurantId);
                  _cartService.restaurantsMap.remove(restaurantId);
                  // แจ้งเตือน listeners
                  _cartService.notifyListeners();
                }
              });
            },
            child: Text(
              isAll ? 'ล้างตะกร้าทั้งหมด' : 'ล้างตะกร้าร้านนี้',
              style: const TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }

  /// Proceed to checkout (แยกร้าน)
  void _proceedToCheckout(
    RestaurantModel restaurant,
    List<OrderItem> cartItems,
  ) {
    if (cartItems.isEmpty) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => OrderConfirmationScreen(
          restaurant: restaurant,
          cartItems: cartItems,
          totalAmount: cartItems.fold(
            0.0,
            (sum, item) => sum + item.calculateSubtotal(),
          ),
        ),
      ),
    );
  }
}
