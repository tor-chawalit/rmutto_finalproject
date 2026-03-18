import 'dart:async';
import 'package:final_project_69/services/user_service.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/order_model.dart';
import '../../services/order_service.dart';
import '../../constants/colors.dart';
import 'restaurant_order_detail_screen.dart';

class RestaurantOrdersScreen extends StatefulWidget {
  final String restaurantId;
  final String restaurantName;

  const RestaurantOrdersScreen({
    super.key,
    required this.restaurantId,
    required this.restaurantName,
  });

  @override
  State<RestaurantOrdersScreen> createState() => _RestaurantOrdersScreenState();
}

class _RestaurantOrdersScreenState extends State<RestaurantOrdersScreen>
    with SingleTickerProviderStateMixin {
  final OrderService _orderService = OrderService();
  late TabController _tabController;
  Map<String, int> _orderCounts = {};
  StreamSubscription<List<Order>>? _ordersSubscription;
  Set<String> _seenOrderIds = {};
  List<Order> _latestOrders = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 6, vsync: this);
    _loadSeenOrderIds();
  }

  Future<void> _loadSeenOrderIds() async {
    final prefs = await SharedPreferences.getInstance();
    final seen =
        prefs.getStringList('seen_orders_${widget.restaurantId}') ?? [];
    if (mounted) {
      setState(() {
        _seenOrderIds = seen.toSet();
      });
    }
    _startOrdersSubscription();
  }

  void _startOrdersSubscription() {
    _ordersSubscription = _orderService
        .streamOrdersByRestaurant(widget.restaurantId)
        .listen((orders) {
          if (mounted) {
            _latestOrders = orders;
            _recomputeCounts();
          }
        });
  }

  void _recomputeCounts() {
    if (!mounted) return;
    setState(() {
      _orderCounts = {
        Order.statusPendingConfirmation: _latestOrders
            .where(
              (o) =>
                  o.status == Order.statusPendingConfirmation &&
                  !_seenOrderIds.contains(o.id),
            )
            .length,
        Order.statusPendingPayment: _latestOrders
            .where(
              (o) =>
                  o.status == Order.statusPendingPayment &&
                  !_seenOrderIds.contains(o.id),
            )
            .length,
        Order.statusPreparing: _latestOrders
            .where(
              (o) =>
                  o.status == Order.statusPreparing &&
                  !_seenOrderIds.contains(o.id),
            )
            .length,
        Order.statusCompleted: _latestOrders
            .where(
              (o) =>
                  o.status == Order.statusCompleted &&
                  !_seenOrderIds.contains(o.id),
            )
            .length,
        Order.statusCancelled: _latestOrders
            .where(
              (o) =>
                  o.status == Order.statusCancelled &&
                  !_seenOrderIds.contains(o.id),
            )
            .length,
        'all': _latestOrders.where((o) => !_seenOrderIds.contains(o.id)).length,
      };
    });
  }

  Future<void> _markOrderAsSeen(String orderId) async {
    if (_seenOrderIds.contains(orderId)) return;
    _seenOrderIds.add(orderId);
    _recomputeCounts();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      'seen_orders_${widget.restaurantId}',
      _seenOrderIds.toList(),
    );
  }

  @override
  void dispose() {
    _ordersSubscription?.cancel();
    _tabController.dispose();
    super.dispose();
  }

  Future<String> _getCustomerName(String customerId) async {
    try {
      final userService = UserService();
      final userModel = await userService.getUserById(customerId);
      return userModel?.name ?? '';
    } catch (_) {
      return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'จัดการคำสั่งซื้อ',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            Text(
              widget.restaurantName,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.normal,
              ),
            ),
          ],
        ),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: Colors.white,
          tabs: [
            Tab(
              child: _buildTabLabel(
                'รอยืนยัน',
                _orderCounts[Order.statusPendingConfirmation] ?? 0,
              ),
            ),
            Tab(
              child: _buildTabLabel(
                'รอชำระเงิน',
                _orderCounts[Order.statusPendingPayment] ?? 0,
              ),
            ),
            Tab(
              child: _buildTabLabel(
                'กำลังเตรียม',
                _orderCounts[Order.statusPreparing] ?? 0,
              ),
            ),
            Tab(
              child: _buildTabLabel(
                'เสร็จสิ้น',
                _orderCounts[Order.statusCompleted] ?? 0,
              ),
            ),
            Tab(
              child: _buildTabLabel(
                'ยกเลิก',
                _orderCounts[Order.statusCancelled] ?? 0,
              ),
            ),
            Tab(child: _buildTabLabel('ทั้งหมด', _orderCounts['all'] ?? 0)),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildOrderList(Order.statusPendingConfirmation),
          _buildOrderList(Order.statusPendingPayment),
          _buildOrderList(Order.statusPreparing),
          _buildOrderList(Order.statusCompleted),
          _buildOrderList(Order.statusCancelled),
          _buildAllOrdersList(),
        ],
      ),
    );
  }

  Widget _buildTabLabel(String label, int count) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label),
        if (count > 0) ...[
          const SizedBox(width: 5),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
            ),
            constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
            child: Text(
              count > 99 ? '99+' : count.toString(),
              style: TextStyle(
                color: AppColors.primary,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildOrderList(String status) {
    return StreamBuilder<List<Order>>(
      stream: _orderService.streamOrdersByRestaurant(widget.restaurantId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(child: Text('เกิดข้อผิดพลาด: ${snapshot.error}'));
        }

        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const Center(child: Text('ยังไม่มีคำสั่งซื้อ'));
        }

        final orders = snapshot.data!
            .where((order) => order.status == status)
            .toList();

        if (orders.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  _getStatusIcon(status),
                  size: 64,
                  color: Colors.grey.shade300,
                ),
                const SizedBox(height: 16),
                Text(
                  'ไม่มีคำสั่งซื้อในสถานะนี้',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: () async {
            setState(() {});
          },
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: orders.length,
            itemBuilder: (context, index) {
              return _buildOrderCard(orders[index]);
            },
          ),
        );
      },
    );
  }

  Widget _buildAllOrdersList() {
    return StreamBuilder<List<Order>>(
      stream: _orderService.streamOrdersByRestaurant(widget.restaurantId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(child: Text('เกิดข้อผิดพลาด: ${snapshot.error}'));
        }

        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const Center(child: Text('ยังไม่มีคำสั่งซื้อ'));
        }

        final orders = snapshot.data!;

        return RefreshIndicator(
          onRefresh: () async {
            setState(() {});
          },
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: orders.length,
            itemBuilder: (context, index) {
              return _buildOrderCard(orders[index]);
            },
          ),
        );
      },
    );
  }

  Widget _buildOrderCard(Order order) {
    final isUnseen = !_seenOrderIds.contains(order.id);
    return InkWell(
      onTap: () async {
        await _markOrderAsSeen(order.id);
        if (!mounted) return;
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) =>
                RestaurantOrderDetailScreen(orderId: order.id),
          ),
        );
      },
      child: Stack(
        children: [
          Card(
            margin: const EdgeInsets.only(bottom: 16),
            elevation: isUnseen ? 4 : 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: isUnseen
                  ? BorderSide(
                      color: AppColors.primary.withOpacity(0.4),
                      width: 1.5,
                    )
                  : BorderSide.none,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: _getStatusBackgroundColor(order.status),
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(12),
                      topRight: Radius.circular(12),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(
                            _getStatusIcon(order.status),
                            color: _getStatusColor(order.status),
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            order.orderNumber,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: _getStatusColor(order.status),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          order.getStatusText(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Content
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Customer info
                      FutureBuilder<String>(
                        future: _getCustomerName(order.customerId),
                        builder: (context, snapshot) {
                          final customerName =
                              (snapshot.connectionState ==
                                      ConnectionState.done &&
                                  snapshot.hasData &&
                                  snapshot.data!.isNotEmpty)
                              ? snapshot.data!
                              : order.customerName;
                          return Row(
                            children: [
                              const Icon(
                                Icons.person,
                                size: 18,
                                color: Colors.grey,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                customerName,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 8),

                      // Time
                      Row(
                        children: [
                          const Icon(
                            Icons.access_time,
                            size: 18,
                            color: Colors.grey,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            order.isCompleted && order.completedAt != null
                                ? 'เสร็จ: ${_formatDateTime(order.completedAt!)}'
                                : order.isCancelled
                                ? 'ยกเลิก: ${_formatDateTime(order.updatedAt)}'
                                : 'สั่ง: ${_formatDateTime(order.createdAt)}',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Items
                      const Divider(),
                      const SizedBox(height: 8),
                      ...order.items.map(
                        (item) => Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  '${item.quantity}x ${item.menuItemName}',
                                  style: const TextStyle(fontSize: 14),
                                ),
                              ),
                              Text(
                                '฿${item.calculateSubtotal().toStringAsFixed(0)}',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      // Special instructions
                      if (order.specialInstructions != null &&
                          order.specialInstructions!.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.orange.shade50,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.orange.shade200),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.note,
                                size: 16,
                                color: Colors.orange.shade700,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  order.specialInstructions!,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.orange.shade900,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],

                      const SizedBox(height: 12),
                      const Divider(),

                      // Total
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'ยอดรวม',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            '฿${order.calculateTotalAmount().toStringAsFixed(0)}',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),

                      // Action buttons for pending confirmation
                      if (order.isPendingConfirmation) ...[
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => _showRejectDialog(order),
                                icon: const Icon(Icons.close),
                                label: const Text('ปฏิเสธ'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.red,
                                  side: const BorderSide(color: Colors.red),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 12,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              flex: 2,
                              child: ElevatedButton.icon(
                                onPressed: () => _confirmOrder(order),
                                icon: const Icon(Icons.check),
                                label: const Text('รับออเดอร์'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.green,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 12,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],

                      // Complete button for preparing orders
                      if (order.isPreparing) ...[
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: () => _completeOrder(order),
                            icon: const Icon(Icons.check_circle),
                            label: const Text('เสร็จสิ้น'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Unseen dot indicator
          if (isUnseen)
            Positioned(
              top: 10,
              right: 10,
              child: Container(
                width: 10,
                height: 10,
                decoration: const BoxDecoration(
                  color: Colors.red,
                  shape: BoxShape.circle,
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Confirm order
  Future<void> _confirmOrder(Order order) async {
    try {
      // Show confirmation dialog
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('ยืนยันการรับออเดอร์'),
          content: Text(
            'คุณต้องการรับออเดอร์ ${order.orderNumber} ใช่หรือไม่?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('ยกเลิก'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
              ),
              child: const Text('ยืนยัน'),
            ),
          ],
        ),
      );

      if (confirmed != true) return;

      // Show loading
      if (!mounted) return;
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(child: CircularProgressIndicator()),
      );

      // Confirm order
      await _orderService.confirmOrder(order.id);

      // Close loading
      if (!mounted) return;
      Navigator.pop(context);

      // Show success message
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('รับออเดอร์ ${order.orderNumber} สำเร็จ'),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      // Close loading if open
      if (mounted && Navigator.canPop(context)) {
        Navigator.pop(context);
      }

      // Show error
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('เกิดข้อผิดพลาด: $e'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  /// Show reject dialog
  Future<void> _showRejectDialog(Order order) async {
    final TextEditingController reasonController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('ปฏิเสธออเดอร์'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'ออเดอร์: ${order.orderNumber}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              const Text('กรุณาระบุเหตุผลในการปฏิเสธ:'),
              const SizedBox(height: 8),
              TextFormField(
                controller: reasonController,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText: 'เช่น วัตถุดิบหมด, ปิดร้านแล้ว, etc.',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  filled: true,
                  fillColor: Colors.grey.shade50,
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'กรุณาระบุเหตุผล';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('ยกเลิก'),
          ),
          ElevatedButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(context, true);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('ปฏิเสธออเดอร์'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      // Show loading
      if (!mounted) return;
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(child: CircularProgressIndicator()),
      );

      // Cancel order with reason
      await _orderService.cancelOrderByRestaurant(
        order.id,
        reasonController.text.trim(),
      );

      // Close loading
      if (!mounted) return;
      Navigator.pop(context);

      // Show success message
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('ปฏิเสธออเดอร์ ${order.orderNumber} สำเร็จ'),
          backgroundColor: Colors.orange,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      // Close loading if open
      if (mounted && Navigator.canPop(context)) {
        Navigator.pop(context);
      }

      // Show error
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('เกิดข้อผิดพลาด: $e'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  /// Complete order
  Future<void> _completeOrder(Order order) async {
    try {
      // Show confirmation dialog
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('ยืนยันการทำเสร็จ'),
          content: Text(
            'ออเดอร์ ${order.orderNumber} เสร็จสิ้นแล้วใช่หรือไม่?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('ยกเลิก'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
              child: const Text('ยืนยัน'),
            ),
          ],
        ),
      );

      if (confirmed != true) return;

      // Show loading
      if (!mounted) return;
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(child: CircularProgressIndicator()),
      );

      // Complete order
      await _orderService.completeOrder(order.id);

      // Close loading
      if (!mounted) return;
      Navigator.pop(context);

      // Show success message
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('ออเดอร์ ${order.orderNumber} เสร็จสิ้น'),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      // Close loading if open
      if (mounted && Navigator.canPop(context)) {
        Navigator.pop(context);
      }

      // Show error
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('เกิดข้อผิดพลาด: $e'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  IconData _getStatusIcon(String status) {
    switch (status) {
      case Order.statusPendingConfirmation:
        return Icons.schedule;
      case Order.statusPendingPayment:
        return Icons.payment;
      case Order.statusPreparing:
        return Icons.restaurant;
      case Order.statusCompleted:
        return Icons.check_circle;
      case Order.statusCancelled:
        return Icons.cancel;
      default:
        return Icons.info;
    }
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case Order.statusPendingConfirmation:
        return Colors.orange;
      case Order.statusPendingPayment:
        return Colors.blue;
      case Order.statusPreparing:
        return Colors.purple;
      case Order.statusCompleted:
        return Colors.green;
      case Order.statusCancelled:
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  Color _getStatusBackgroundColor(String status) {
    switch (status) {
      case Order.statusPendingConfirmation:
        return Colors.orange.shade50;
      case Order.statusPendingPayment:
        return Colors.blue.shade50;
      case Order.statusPreparing:
        return Colors.purple.shade50;
      case Order.statusCompleted:
        return Colors.green.shade50;
      case Order.statusCancelled:
        return Colors.red.shade50;
      default:
        return Colors.grey.shade50;
    }
  }

  String _formatDateTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inMinutes < 1) {
      return 'เมื่อสักครู่';
    } else if (difference.inHours < 1) {
      return '${difference.inMinutes} นาทีที่แล้ว';
    } else if (difference.inDays < 1) {
      return '${difference.inHours} ชั่วโมงที่แล้ว';
    } else {
      return '${dateTime.day}/${dateTime.month}/${dateTime.year} ${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
    }
  }
}
