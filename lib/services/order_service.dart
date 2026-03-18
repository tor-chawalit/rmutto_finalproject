import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import '../models/order_model.dart';
import '../models/order_item_model.dart';
import 'restaurant_service.dart';
import 'menu_item_service.dart';
import 'notification_service.dart';

class OrderService {
  /// ตรวจสอบว่า transRef ถูกใช้กับออเดอร์อื่นไปแล้วหรือยัง
  Future<bool> isTransRefUsed(String transRef) async {
    final query = await FirebaseFirestore.instance
        .collection('orders')
        .where('transRef', isEqualTo: transRef)
        .get();
    return query.docs.isNotEmpty;
  }

  // ย้ายตัวแปรมาไว้บนสุด
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final String _collection = 'orders';
  final RestaurantService _restaurantService = RestaurantService();
  final MenuItemService _menuItemService = MenuItemService();

  Future<void> confirmPaymentAfterVerify({
    required String orderId,
    required String restaurantId,
    required String transRef,
  }) async {
    try {
      // ดึงข้อมูลออเดอร์ก่อนเพื่อเอา customerName และ restaurantName
      final order = await getOrderById(orderId);

      // ใช้ Transaction เพื่อให้ข้อมูลทั้งสองที่ (Order และ Restaurant) อัปเดตพร้อมกันและถูกต้อง
      await _firestore.runTransaction((transaction) async {
        final orderRef = _firestore.collection('orders').doc(orderId);
        final restaurantRef = _firestore
            .collection('restaurants')
            .doc(restaurantId);

        // 1. คำนวณเลขคิวสำหรับออเดอร์นี้
        final queueNumber = await _generateQueueNumber(restaurantId);

        // 2. อัปเดตข้อมูลใน Order
        transaction.update(orderRef, {
          'status': 'preparing',
          'queueNumber': queueNumber,
          'transRef': transRef,
          'paidAt': FieldValue.serverTimestamp(),
          'paymentMethod': 'promptpay_verified',
        });

        // 3. ✅ อัปเดต queueCount ที่ฝั่ง Restaurant (เพิ่มขึ้น 1)
        // ใช้ FieldValue.increment(1) เพื่อความแม่นยำแม้คนสั่งพร้อมกัน
        transaction.update(restaurantRef, {
          'queueCount': FieldValue.increment(1),
        });
      });

      // แจ้งเตือนร้านค้าว่ามีลูกค้าชำระเงินแล้ว
      if (order != null) {
        NotificationService().sendNotificationToRestaurant(
          restaurantId: restaurantId,
          title: "💰 ลูกค้าชำระเงินแล้ว!",
          body:
              "${order.customerName} ชำระเงินสำเร็จ ออเดอร์ #${order.orderNumber} กรุณาเตรียมอาหาร",
          orderId: orderId,
        );
      }

      print('✅ ยืนยันชำระเงินและอัปเดตคิวร้านค้าเรียบร้อย');
    } catch (e) {
      print('❌ Error confirmPaymentAfterVerify: $e');
      rethrow;
    }
  }

  /// Generate unique order number
  Future<String> _generateOrderNumber() async {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final random = timestamp % 10000;
    return 'ORD${timestamp.toString().substring(timestamp.toString().length - 6)}${random.toString().padLeft(4, '0')}';
  }

  /// Generate queue number for restaurant
  Future<int> _generateQueueNumber(String restaurantId) async {
    final querySnapshot = await _firestore
        .collection(_collection)
        .where('restaurantId', isEqualTo: restaurantId)
        .where('status', isEqualTo: 'preparing')
        .get();
    return querySnapshot.docs.length + 1;
  }

  /// Create a new order
  Future<String> createOrder(Order order) async {
    try {
      final docRef = _firestore.collection(_collection).doc();
      final orderNumber = await _generateOrderNumber();

      final newOrder = order.copyWith(id: docRef.id, orderNumber: orderNumber);

      await docRef.set(newOrder.toFirestore());

      // แจ้งเตือนร้านค้าว่ามีออเดอร์ใหม่
      NotificationService().sendNotificationToRestaurant(
        restaurantId: newOrder.restaurantId,
        title: '🛒 มีออเดอร์ใหม่!',
        body:
            '${newOrder.customerName} สั่งอาหาร ${newOrder.totalItems} รายการ มูลค่า ฿${newOrder.calculateTotalAmount().toStringAsFixed(0)}',
        orderId: docRef.id,
      );

      return docRef.id;
    } catch (e) {
      throw Exception('Failed to create order: $e');
    }
  }

  /// Get order by ID
  Future<Order?> getOrderById(String orderId) async {
    try {
      final doc = await _firestore.collection(_collection).doc(orderId).get();
      if (doc.exists) {
        return Order.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      throw Exception('Failed to get order: $e');
    }
  }

  /// Get orders by customer ID
  Future<List<Order>> getOrdersByCustomer(String customerId) async {
    try {
      final querySnapshot = await _firestore
          .collection(_collection)
          .where('customerId', isEqualTo: customerId)
          .get();

      final orders = querySnapshot.docs
          .map((doc) => Order.fromFirestore(doc))
          .toList();
      orders.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return orders;
    } catch (e) {
      throw Exception('Failed to get customer orders: $e');
    }
  }

  /// Get orders by restaurant ID
  Future<List<Order>> getOrdersByRestaurant(String restaurantId) async {
    try {
      final querySnapshot = await _firestore
          .collection(_collection)
          .where('restaurantId', isEqualTo: restaurantId)
          .get();

      final orders = querySnapshot.docs
          .map((doc) => Order.fromFirestore(doc))
          .toList();
      orders.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return orders;
    } catch (e) {
      throw Exception('Failed to get restaurant orders: $e');
    }
  }

  /// Get active orders for customer
  Future<List<Order>> getActiveOrdersByCustomer(String customerId) async {
    try {
      final querySnapshot = await _firestore
          .collection(_collection)
          .where('customerId', isEqualTo: customerId)
          .where(
            'status',
            whereIn: [
              Order.statusPendingConfirmation,
              Order.statusPendingPayment,
              Order.statusPreparing,
            ],
          )
          .get();

      final orders = querySnapshot.docs
          .map((doc) => Order.fromFirestore(doc))
          .toList();
      orders.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return orders;
    } catch (e) {
      throw Exception('Failed to get active orders: $e');
    }
  }

  /// Get active orders for restaurant
  Future<List<Order>> getActiveOrdersByRestaurant(String restaurantId) async {
    try {
      final querySnapshot = await _firestore
          .collection(_collection)
          .where('restaurantId', isEqualTo: restaurantId)
          .where(
            'status',
            whereIn: [
              Order.statusPendingConfirmation,
              Order.statusPendingPayment,
              Order.statusPreparing,
            ],
          )
          .get();

      final orders = querySnapshot.docs
          .map((doc) => Order.fromFirestore(doc))
          .toList();
      orders.sort((a, b) => a.createdAt.compareTo(b.createdAt));
      return orders;
    } catch (e) {
      throw Exception('Failed to get active restaurant orders: $e');
    }
  }

  /// Get orders by status
  Future<List<Order>> getOrdersByStatus(
    String restaurantId,
    String status,
  ) async {
    try {
      final querySnapshot = await _firestore
          .collection(_collection)
          .where('restaurantId', isEqualTo: restaurantId)
          .where('status', isEqualTo: status)
          .get();

      final orders = querySnapshot.docs
          .map((doc) => Order.fromFirestore(doc))
          .toList();
      orders.sort((a, b) => a.createdAt.compareTo(b.createdAt));
      return orders;
    } catch (e) {
      throw Exception('Failed to get orders by status: $e');
    }
  }

  /// Update order
  Future<void> updateOrder(Order order) async {
    try {
      await _firestore
          .collection(_collection)
          .doc(order.id)
          .update(order.toFirestore());
    } catch (e) {
      throw Exception('Failed to update order: $e');
    }
  }

  /// Confirm order (restaurant confirms the order without modifications)
  Future<void> confirmOrder(String orderId) async {
    try {
      final order = await getOrderById(orderId);
      if (order == null) {
        throw Exception('Order not found');
      }

      if (!order.canConfirm()) {
        throw Exception('Order cannot be confirmed');
      }

      await _firestore.collection(_collection).doc(orderId).update({
        'status': Order.statusPendingPayment,
        'confirmedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // แจ้งเตือนลูกค้าว่าร้านยืนยันออเดอร์แล้ว
      NotificationService().sendNotificationToUser(
        userId: order.customerId,
        title: "✅ ร้านยืนยันออเดอร์แล้ว!",
        body:
            "${order.restaurantName} ยืนยันออเดอร์ของคุณแล้ว กรุณาชำระเงินเพื่อดำเนินการต่อ",
        orderId: orderId,
      );
    } catch (e) {
      throw Exception('Failed to confirm order: $e');
    }
  }

  /// Confirm order with modifications (some items cancelled by restaurant)
  Future<void> confirmOrderWithModifications(
    String orderId,
    List<OrderItem> modifiedItems,
  ) async {
    try {
      final order = await getOrderById(orderId);
      if (order == null) {
        throw Exception('Order not found');
      }

      if (!order.canConfirm()) {
        throw Exception('Order cannot be confirmed');
      }

      // Calculate original amount before modifications
      final originalAmount = order.calculateTotalAmount();

      // Check if any items were cancelled OR quantity reduced
      final hasChanges = modifiedItems.any((modified) {
        if (!modified.isAvailable) return true;
        final original = order.items.firstWhere(
          (o) => o.id == modified.id,
          orElse: () => modified,
        );
        return modified.quantity < original.quantity;
      });

      if (!hasChanges) {
        // No modifications, use regular confirm
        await confirmOrder(orderId);
        return;
      }

      // Update order with modified items - keep status as pendingConfirmation
      // so customer must review and accept the changes before paying
      await _firestore.collection(_collection).doc(orderId).update({
        'items': modifiedItems.map((item) => item.toMap()).toList(),
        'isModified': true,
        'originalAmount': originalAmount,
        'status': Order.statusPendingConfirmation,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // แจ้งเตือนลูกค้าให้ตรวจสอบและยืนยันการแก้ไข
      NotificationService().sendNotificationToUser(
        userId: order.customerId,
        title: "⚠️ ร้านแก้ไขออเดอร์ของคุณ!",
        body:
            "${order.restaurantName} ปรับข้อมูลออเดอร์ กรุณาตรวจสอบและยืนยันก่อนชำระเงิน",
        orderId: orderId,
      );
    } catch (e) {
      throw Exception('Failed to confirm order with modifications: $e');
    }
  }

  /// Accept modified order by customer - moves to pending payment
  Future<void> acceptModifiedOrder(String orderId) async {
    try {
      final order = await getOrderById(orderId);
      if (order == null) throw Exception('Order not found');

      await _firestore.collection(_collection).doc(orderId).update({
        'status': Order.statusPendingPayment,
        'confirmedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // แจ้งเตือนร้านค้าว่าลูกค้ายอมรับการแก้ไข
      NotificationService().sendNotificationToRestaurant(
        restaurantId: order.restaurantId,
        title: '✅ ลูกค้ายืนยันออเดอร์ที่แก้ไขแล้ว',
        body: '${order.customerName} ยอมรับการแก้ไข และกำลังจะชำระเงิน',
        orderId: orderId,
      );
    } catch (e) {
      throw Exception('Failed to accept modified order: $e');
    }
  }

  /// Cancel order by restaurant (reject entire order)
  Future<void> cancelOrderByRestaurant(
    String orderId,
    String cancelReason,
  ) async {
    try {
      final order = await getOrderById(orderId);
      if (order == null) {
        throw Exception('Order not found');
      }

      if (!order.canConfirm()) {
        throw Exception('Order cannot be cancelled at this stage');
      }

      await _firestore.collection(_collection).doc(orderId).update({
        'status': Order.statusCancelled,
        'cancelReason': cancelReason,
        'cancelledBy': 'restaurant',
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // แจ้งเตือนลูกค้าว่าร้านยกเลิกออเดอร์
      NotificationService().sendNotificationToUser(
        userId: order.customerId,
        title: "❌ ออเดอร์ถูกยกเลิก",
        body: "${order.restaurantName} ยกเลิกออเดอร์ของคุณ: $cancelReason",
        orderId: orderId,
      );
    } catch (e) {
      throw Exception('Failed to cancel order by restaurant: $e');
    }
  }

  /// Cancel order by customer
  Future<void> cancelOrderByCustomer(
    String orderId,
    String cancelReason,
  ) async {
    try {
      final order = await getOrderById(orderId);
      if (order == null) {
        throw Exception('Order not found');
      }

      if (!order.canCancel()) {
        throw Exception('Order cannot be cancelled');
      }

      final Map<String, dynamic> updates = {
        'status': Order.statusCancelled,
        'cancelReason': cancelReason,
        'cancelledBy': 'customer',
        'updatedAt': FieldValue.serverTimestamp(),
      };

      await _firestore.collection(_collection).doc(orderId).update(updates);

      // If order was being prepared, decrement queue count
      if (order.isPreparing) {
        await _restaurantService.decrementQueueCount(order.restaurantId);
      }

      // แจ้งเตือนร้านค้าว่าลูกค้ายกเลิกออเดอร์
      NotificationService().sendNotificationToRestaurant(
        restaurantId: order.restaurantId,
        title: '❌ ลูกค้ายกเลิกออเดอร์',
        body:
            '${order.customerName} ยกเลิกออเดอร์ #${order.orderNumber}: $cancelReason',
        orderId: orderId,
      );
    } catch (e) {
      throw Exception('Failed to cancel order by customer: $e');
    }
  }

  /// Mark order as paid and start preparing
  Future<void> markAsPaid(String orderId, String? paymentSlipUrl) async {
    try {
      final order = await getOrderById(orderId);
      if (order == null) {
        throw Exception('Order not found');
      }

      if (!order.isPendingPayment) {
        throw Exception('Order is not pending payment');
      }

      // Generate queue number
      final queueNumber = await _generateQueueNumber(order.restaurantId);

      // Update order status
      await _firestore.collection(_collection).doc(orderId).update({
        'status': Order.statusPreparing,
        'paymentSlipUrl': paymentSlipUrl,
        'queueNumber': queueNumber,
        'paidAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // Increment restaurant queue count
      await _restaurantService.incrementQueueCount(order.restaurantId);
    } catch (e) {
      throw Exception('Failed to mark order as paid: $e');
    }
  }

  /// Complete order
  Future<void> completeOrder(String orderId) async {
    try {
      final order = await getOrderById(orderId);
      if (order == null) throw Exception('Order not found');

      // ตรวจสอบสถานะก่อนป้องกันการกดซ้ำ
      if (order.status == Order.statusCompleted) return;

      // 1. อัปเดตสถานะ Order
      await _firestore.collection(_collection).doc(orderId).update({
        'status': Order.statusCompleted,
        'completedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // 2. รันการอัปเดตส่วนที่เหลือไปพร้อมๆ กันเพื่อความเร็ว
      await Future.wait([
        // ลดคิวร้านค้า
        _restaurantService.decrementQueueCount(order.restaurantId),

        // เพิ่มยอดขายเมนู (ทำทุกเมนูพร้อมกัน)
        ...order.items.map(
          (item) => _menuItemService.incrementOrderCount(
            item.menuItemId,
            item.quantity,
          ),
        ),
      ]);

      // แจ้งเตือนลูกค้าว่าอาหารเสร็จแล้ว
      NotificationService().sendNotificationToUser(
        userId: order.customerId,
        title: "🍽️ อาหารของคุณพร้อมแล้ว!",
        body:
            "${order.restaurantName} เตรียมอาหารเสร็จแล้ว คิวที่ ${order.queueNumber} มารับได้เลย!",
        orderId: orderId,
      );

      print('✅ ออเดอร์ ${order.orderNumber} เสร็จสมบูรณ์');
    } catch (e) {
      print('❌ Failed to complete order: $e');
      throw Exception('Failed to complete order: $e');
    }
  }

  /// Cancel order
  Future<void> cancelOrder(String orderId, {String? cancelReason}) async {
    try {
      final order = await getOrderById(orderId);
      if (order == null) {
        throw Exception('Order not found');
      }

      if (!order.canCancel()) {
        throw Exception('Order cannot be cancelled');
      }

      final Map<String, dynamic> updates = {
        'status': Order.statusCancelled,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (cancelReason != null) {
        updates['cancelReason'] = cancelReason;
      }

      await _firestore.collection(_collection).doc(orderId).update(updates);

      // If order was being prepared, decrement queue count
      if (order.isPreparing) {
        await _restaurantService.decrementQueueCount(order.restaurantId);
      }
    } catch (e) {
      throw Exception('Failed to cancel order: $e');
    }
  }

  /// Update order status
  Future<void> updateOrderStatus(String orderId, String newStatus) async {
    try {
      await _firestore.collection(_collection).doc(orderId).update({
        'status': newStatus,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to update order status: $e');
    }
  }

  /// Add special instructions to order
  Future<void> addSpecialInstructions(
    String orderId,
    String instructions,
  ) async {
    try {
      await _firestore.collection(_collection).doc(orderId).update({
        'specialInstructions': instructions,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to add special instructions: $e');
    }
  }

  /// Get order statistics for restaurant
  Future<Map<String, dynamic>> getRestaurantOrderStats(
    String restaurantId,
  ) async {
    try {
      final allOrders = await getOrdersByRestaurant(restaurantId);

      final completed = allOrders.where((o) => o.isCompleted).length;
      final cancelled = allOrders.where((o) => o.isCancelled).length;
      final active = allOrders.where((o) => o.isActive).length;

      final totalRevenue = allOrders
          .where((o) => o.isCompleted)
          .fold(0.0, (sum, order) => sum + order.calculateTotalAmount());

      return {
        'totalOrders': allOrders.length,
        'completedOrders': completed,
        'cancelledOrders': cancelled,
        'activeOrders': active,
        'totalRevenue': totalRevenue,
      };
    } catch (e) {
      throw Exception('Failed to get order statistics: $e');
    }
  }

  /// Get customer order history
  Future<List<Order>> getCustomerOrderHistory(String customerId) async {
    try {
      final querySnapshot = await _firestore
          .collection(_collection)
          .where('customerId', isEqualTo: customerId)
          .where(
            'status',
            whereIn: [Order.statusCompleted, Order.statusCancelled],
          )
          .limit(20)
          .get();

      final orders = querySnapshot.docs
          .map((doc) => Order.fromFirestore(doc))
          .toList();
      orders.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return orders;
    } catch (e) {
      throw Exception('Failed to get customer order history: $e');
    }
  }

  /// Stream orders by customer (real-time)
  Stream<List<Order>> streamOrdersByCustomer(String customerId) {
    return _firestore
        .collection(_collection)
        .where('customerId', isEqualTo: customerId)
        .snapshots()
        .map((snapshot) {
          final orders = snapshot.docs
              .map((doc) => Order.fromFirestore(doc))
              .toList();
          orders.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return orders;
        });
  }

  /// Stream active orders by customer (real-time)
  Stream<List<Order>> streamActiveOrdersByCustomer(String customerId) {
    return _firestore
        .collection(_collection)
        .where('customerId', isEqualTo: customerId)
        .where(
          'status',
          whereIn: [
            Order.statusPendingConfirmation,
            Order.statusPendingPayment,
            Order.statusPreparing,
          ],
        )
        .snapshots()
        .map((snapshot) {
          final orders = snapshot.docs
              .map((doc) => Order.fromFirestore(doc))
              .toList();
          orders.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return orders;
        });
  }

  /// Stream orders by restaurant (real-time)
  Stream<List<Order>> streamOrdersByRestaurant(String restaurantId) {
    return _firestore
        .collection(_collection)
        .where('restaurantId', isEqualTo: restaurantId)
        .snapshots()
        .map((snapshot) {
          final orders = snapshot.docs
              .map((doc) => Order.fromFirestore(doc))
              .toList();
          orders.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return orders;
        });
  }

  /// Stream active orders by restaurant (real-time)
  Stream<List<Order>> streamActiveOrdersByRestaurant(String restaurantId) {
    return _firestore
        .collection(_collection)
        .where('restaurantId', isEqualTo: restaurantId)
        .where(
          'status',
          whereIn: [
            Order.statusPendingConfirmation,
            Order.statusPendingPayment,
            Order.statusPreparing,
          ],
        )
        .snapshots()
        .map((snapshot) {
          final orders = snapshot.docs
              .map((doc) => Order.fromFirestore(doc))
              .toList();
          orders.sort((a, b) => a.createdAt.compareTo(b.createdAt));
          return orders;
        });
  }

  /// Stream single order (real-time)
  Stream<Order?> streamOrder(String orderId) {
    return _firestore.collection(_collection).doc(orderId).snapshots().map((
      doc,
    ) {
      if (doc.exists) {
        return Order.fromFirestore(doc);
      }
      return null;
    });
  }
}
