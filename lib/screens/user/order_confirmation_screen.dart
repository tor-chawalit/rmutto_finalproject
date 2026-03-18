import 'package:cloud_firestore/cloud_firestore.dart' show FirebaseFirestore;
import 'package:final_project_69/services/notification_service.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../constants/colors.dart';
import '../../models/restaurant_model.dart';
import '../../models/order_item_model.dart';
import '../../models/order_model.dart';
import '../../services/order_service.dart';
import '../../services/notification_service.dart';
import '../../services/cart_service.dart';

class OrderConfirmationScreen extends StatefulWidget {
  final RestaurantModel restaurant;
  final List<OrderItem> cartItems;
  final double totalAmount;

  const OrderConfirmationScreen({
    super.key,
    required this.restaurant,
    required this.cartItems,
    required this.totalAmount,
  });

  @override
  State<OrderConfirmationScreen> createState() =>
      _OrderConfirmationScreenState();
}

class _OrderConfirmationScreenState extends State<OrderConfirmationScreen> {
  final TextEditingController _noteController = TextEditingController();
  final OrderService _orderService = OrderService();
  final CartService _cartService = CartService();
  bool _isCreatingOrder = false;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('ยืนยันคำสั่งซื้อ')),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Restaurant info
            _buildRestaurantInfo(),

            const SizedBox(height: 8),

            // Order items
            _buildOrderItems(),

            const SizedBox(height: 8),

            // Order note
            _buildOrderNote(),

            const SizedBox(height: 8),

            // Price summary
            _buildPriceSummary(),

            const SizedBox(height: 16),
          ],
        ),
      ),
      bottomNavigationBar: _buildConfirmButton(),
    );
  }

  /// Restaurant information
  Widget _buildRestaurantInfo() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.restaurant,
                  color: AppColors.primary,
                  size: 32,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.restaurant.restaurantName,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          Icons.people_rounded,
                          size: 16,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'คิว ${widget.restaurant.queueCount} คน',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Order items list
  Widget _buildOrderItems() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'รายการสั่งซื้อ',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          ...widget.cartItems.map((item) => _buildOrderItemRow(item)),
        ],
      ),
    );
  }

  /// Individual order item row
  Widget _buildOrderItemRow(OrderItem item) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Quantity badge
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Center(
              child: Text(
                '${item.quantity}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),

          // Item details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.menuItemName,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (item.selectedModifiers.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  ...item.selectedModifiers.map(
                    (modifier) => Text(
                      '  + ${modifier.name}',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
                if (item.specialInstructions != null &&
                    item.specialInstructions!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    '  หมายเหตุ: ${item.specialInstructions!}',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.orange.shade700,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Price
          Text(
            '฿${item.calculateSubtotal().toStringAsFixed(0)}',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }

  /// Order note input
  Widget _buildOrderNote() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'หมายเหตุถึงร้าน (ถ้ามี)',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _noteController,
            maxLines: 3,
            decoration: InputDecoration(
              hintText: 'เช่น ไม่ใส่ผัก, ขอช้อนส้อมเพิ่ม',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: AppColors.primary, width: 2),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Price summary
  Widget _buildPriceSummary() {
    final subtotal = widget.totalAmount;
    final deliveryFee = 0.0;
    final serviceFee = 0.0;
    final total = subtotal + deliveryFee + serviceFee;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'สรุปยอดชำระ',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          _buildPriceRow('ยอดรวม', subtotal),
          const Divider(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'ยอดรวมทั้งหมด',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              Text(
                '฿${total.toStringAsFixed(0)}',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Price row
  Widget _buildPriceRow(String label, double amount) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
          ),
          Text(
            '฿${amount.toStringAsFixed(0)}',
            style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  /// Confirm order button
  Widget _buildConfirmButton() {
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
        child: SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton(
            onPressed: _isCreatingOrder ? null : _confirmOrder,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              disabledBackgroundColor: Colors.grey,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: _isCreatingOrder
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : const Text(
                    'ยืนยันคำสั่งซื้อ',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  /// Confirm order and create it
  Future<void> _confirmOrder() async {
    setState(() {
      _isCreatingOrder = true;
    });

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception('กรุณาเข้าสู่ระบบก่อน');
      }

      // Create Order object
      final order = Order(
        id: '', // Will be generated by OrderService
        orderNumber: '', // Will be generated by OrderService
        customerId: user.uid,
        customerName: user.displayName ?? 'Customer',
        restaurantId: widget.restaurant.restaurantId,
        restaurantName: widget.restaurant.restaurantName,
        items: widget.cartItems,
        status: Order.statusPendingConfirmation, // รอร้านยืนยัน
        paymentMethod: 'pending', // ยังไม่ได้เลือกวิธีชำระเงิน
        specialInstructions: _noteController.text.isNotEmpty
            ? _noteController.text
            : null,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      // Create order
      final orderId = await _orderService.createOrder(order);
      try {
        // ดึงข้อมูลร้านค้าล่าสุดจาก DB เพื่อเอา fcmToken (ป้องกันกรณีข้อมูลในหน้าแอปเก่าไป)
        final restaurantDoc = await FirebaseFirestore.instance
            .collection('restaurants')
            .doc(widget.restaurant.restaurantId)
            .get();

        if (restaurantDoc.exists) {
          final fcmToken = restaurantDoc.data()?['fcmToken'];

          if (fcmToken != null && fcmToken.isNotEmpty) {
            await NotificationService().sendPushNotification(
              targetToken: fcmToken,
              title: "🍣 มีออเดอร์ใหม่เข้ามา!",
              body:
                  "มีออเดอร์ใหม่จาก ${order.customerName} จำนวน ${order.items.length} รายการ",
              orderId: orderId, // ส่ง ID ออเดอร์ที่เพิ่งสร้างเสร็จไป
            );
          }
        }
      } catch (e) {
        print("แจ้งเตือนไม่สำเร็จแต่สร้างออเดอร์แล้ว: $e");
      }
      // Clear cart
      _cartService.clearCartByRestaurant(widget.restaurant.restaurantId);

      // Show success dialog
      if (!mounted) return;
      _showSuccessDialog(orderId);
    } catch (e) {
      setState(() {
        _isCreatingOrder = false;
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('เกิดข้อผิดพลาด: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // ภายใน _OrderConfirmationScreenState
  // ภายในฟังก์ชันที่กดปุ่มสั่งซื้อ
  // Future<void> _handlePlaceOrder() async {
  //   setState(() => _isCreatingOrder = true);

  //   try {
  //     // ✅ เปลี่ยนจาก OrderModel เป็น Order (ตามชื่อ class ใน order_model.dart)
  //     final newOrder = Order(
  //       id: '', // เว้นว่างไว้ให้ Service เป็นคนสร้าง ID จาก Firestore
  //       orderNumber:
  //           'ORD${DateTime.now().millisecondsSinceEpoch}', // สร้างเลขที่ออเดอร์คร่าวๆ
  //       customerId: FirebaseAuth.instance.currentUser!.uid,
  //       customerName:
  //           FirebaseAuth.instance.currentUser?.displayName ?? 'ลูกค้า',
  //       restaurantId: widget.restaurant.restaurantId,
  //       restaurantName: widget.restaurant.name,
  //       items: widget.cartItems,
  //       status: 'pending_confirmation',
  //       createdAt: DateTime.now(),
  //       updatedAt: DateTime.now(),
  //       specialInstructions: _noteController.text, // เก็บโน้ตจากลูกค้า
  //     );

  //     // บันทึกลง Database
  //     String? orderId = await _orderService.createOrder(newOrder);

  //     if (orderId != null) {
  //       // 🚩 ยิงแจ้งเตือนไปหา "ร้านค้า"
  //       if (widget.restaurant.fcmToken != null &&
  //           widget.restaurant.fcmToken!.isNotEmpty) {
  //         await NotificationService().sendPushNotification(
  //           targetToken: widget.restaurant.fcmToken!,
  //           title: '📦 มีคำสั่งซื้อใหม่!',
  //           body:
  //               'ร้าน ${widget.restaurant.name} มีออเดอร์ใหม่จากลูกค้า ยอดรวม ฿${widget.totalAmount}',
  //           orderId: orderId,
  //         );
  //       }

  //       _cartService.clearCartByRestaurant(widget.restaurant.restaurantId);
  //       _showSuccessDialog();
  //     }
  //   } catch (e) {
  //     print("Error placing order: $e");
  //   } finally {
  //     setState(() => _isCreatingOrder = false);
  //   }
  // }

  /// Show success dialog
  void _showSuccessDialog(String orderId) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: Colors.green.shade100,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.check_circle,
                size: 60,
                color: Colors.green.shade600,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'สั่งอาหารสำเร็จ!',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Text(
              'รอร้านค้ายืนยันคำสั่งซื้อ',
              style: TextStyle(fontSize: 16, color: AppColors.textSecondary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'เมื่อร้านยืนยันแล้ว\nระบบจะแจ้งเตือนให้ชำระเงิน',
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                Navigator.of(
                  context,
                ).pushNamedAndRemoveUntil('/home', (route) => false);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text(
                'เรียบร้อย',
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
    );
  }
}
