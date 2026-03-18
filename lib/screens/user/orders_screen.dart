import 'dart:async';
import 'package:final_project_69/services/user_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../constants/colors.dart';
import '../../models/order_model.dart';
import '../../services/order_service.dart';
import '../../services/review_service.dart';
import '../../models/review_model.dart';
import 'order_detail_screen.dart';
import 'review_bottom_sheet.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen>
    with SingleTickerProviderStateMixin {
  final OrderService _orderService = OrderService();
  final ReviewService _reviewService = ReviewService();
  final FirebaseAuth _auth = FirebaseAuth.instance;
  late TabController _tabController;
  Map<String, int> _orderCounts = {};
  StreamSubscription<List<Order>>? _ordersSubscription;
  Set<String> _seenOrderIds = {};
  List<Order> _latestOrders = [];
  String? _userId;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
    _userId = _auth.currentUser?.uid;
    if (_userId != null) {
      _loadSeenOrderIds();
    }
  }

  Future<void> _loadSeenOrderIds() async {
    final prefs = await SharedPreferences.getInstance();
    final seen = prefs.getStringList('seen_orders_user_$_userId') ?? [];
    if (mounted) {
      setState(() {
        _seenOrderIds = seen.toSet();
      });
    }
    _startOrdersSubscription();
  }

  void _startOrdersSubscription() {
    _ordersSubscription = _orderService.streamOrdersByCustomer(_userId!).listen(
      (orders) {
        if (mounted) {
          _latestOrders = orders;
          _recomputeCounts();
        }
      },
    );
  }

  void _recomputeCounts() {
    if (!mounted) return;
    setState(() {
      _orderCounts = {
        'pending_confirmation': _latestOrders
            .where(
              (o) =>
                  o.status == 'pending_confirmation' &&
                  !_seenOrderIds.contains(o.id),
            )
            .length,
        'pending_payment': _latestOrders
            .where(
              (o) =>
                  o.status == 'pending_payment' &&
                  !_seenOrderIds.contains(o.id),
            )
            .length,
        'preparing': _latestOrders
            .where(
              (o) => o.status == 'preparing' && !_seenOrderIds.contains(o.id),
            )
            .length,
        'completed': _latestOrders
            .where(
              (o) => o.status == 'completed' && !_seenOrderIds.contains(o.id),
            )
            .length,
        'cancelled': _latestOrders
            .where(
              (o) => o.status == 'cancelled' && !_seenOrderIds.contains(o.id),
            )
            .length,
      };
    });
  }

  Future<void> _markOrderAsSeen(String orderId) async {
    if (_seenOrderIds.contains(orderId)) return;
    _seenOrderIds.add(orderId);
    _recomputeCounts();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      'seen_orders_user_$_userId',
      _seenOrderIds.toList(),
    );
  }

  @override
  void dispose() {
    _ordersSubscription?.cancel();
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final userId = _auth.currentUser?.uid;

    if (userId == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('คำสั่งซื้อ'),
          backgroundColor: Colors.white,
          foregroundColor: AppColors.textPrimary,
          elevation: 0,
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.shopping_bag_outlined,
                size: 80,
                color: Colors.grey.shade300,
              ),
              const SizedBox(height: 16),
              Text(
                'กรุณาเข้าสู่ระบบ',
                style: TextStyle(fontSize: 18, color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Text(
              'คำสั่งซื้อของฉัน',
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
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(56),
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.primary,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.08),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: TabBar(
              controller: _tabController,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white.withOpacity(0.7),
              indicator: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                color: Colors.white.withOpacity(0.18),
              ),
              labelStyle: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
              unselectedLabelStyle: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
              tabs: [
                Tab(
                  child: _buildTabLabel(
                    'รอยืนยัน',
                    _orderCounts['pending_confirmation'] ?? 0,
                  ),
                ),
                Tab(
                  child: _buildTabLabel(
                    'รอชำระเงิน',
                    _orderCounts['pending_payment'] ?? 0,
                  ),
                ),
                Tab(
                  child: _buildTabLabel(
                    'กำลังเตรียม',
                    _orderCounts['preparing'] ?? 0,
                  ),
                ),
                Tab(
                  child: _buildTabLabel(
                    'เสร็จสิ้น',
                    _orderCounts['completed'] ?? 0,
                  ),
                ),
                Tab(
                  child: _buildTabLabel(
                    'ยกเลิก',
                    _orderCounts['cancelled'] ?? 0,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [AppColors.background, Colors.white],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: TabBarView(
          controller: _tabController,
          children: [
            _buildOrderList(userId, ['pending_confirmation']),
            _buildOrderList(userId, ['pending_payment']),
            _buildOrderList(userId, ['preparing']),
            _buildOrderList(userId, ['completed']),
            _buildOrderList(userId, ['cancelled']),
          ],
        ),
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

  Widget _buildOrderList(String userId, List<String> statuses) {
    return StreamBuilder<List<Order>>(
      stream: _orderService.streamOrdersByCustomer(userId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error_outline, size: 64, color: AppColors.error),
                const SizedBox(height: 16),
                Text(
                  'เกิดข้อผิดพลาด',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  snapshot.error.toString(),
                  style: TextStyle(fontSize: 14, color: AppColors.textLight),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          );
        }

        final allOrders = snapshot.data ?? [];
        final filteredOrders = allOrders
            .where((order) => statuses.contains(order.status))
            .toList();

        if (filteredOrders.isEmpty) {
          return _buildEmptyState(statuses);
        }

        return ListView.separated(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          itemCount: filteredOrders.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final order = filteredOrders[index];
            return _buildOrderCard(order);
          },
        );
      },
    );
  }

  Widget _buildEmptyState(List<String> statuses) {
    String message;
    IconData icon;

    if (statuses.contains('pending_confirmation')) {
      message = 'ยังไม่มีคำสั่งซื้อที่กำลังดำเนินการ';
      icon = Icons.shopping_bag_outlined;
    } else if (statuses.contains('completed')) {
      message = 'ยังไม่มีคำสั่งซื้อที่เสร็จสิ้น';
      icon = Icons.check_circle_outline;
    } else {
      message = 'ไม่มีคำสั่งซื้อที่ถูกยกเลิก';
      icon = Icons.cancel_outlined;
    }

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
                  color: Colors.black.withOpacity(0.07),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            padding: const EdgeInsets.all(24),
            child: Icon(
              icon,
              size: 60,
              color: AppColors.primary.withOpacity(0.18),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            message,
            style: TextStyle(
              fontSize: 17,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderCard(Order order) {
    final user = _auth.currentUser;
    final isUnseen = !_seenOrderIds.contains(order.id);
    return Stack(
      children: [
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: isUnseen
                ? Border.all(
                    color: AppColors.primary.withOpacity(0.4),
                    width: 1.5,
                  )
                : null,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(isUnseen ? 0.10 : 0.06),
                blurRadius: isUnseen ? 20 : 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () async {
                await _markOrderAsSeen(order.id);
                if (!mounted) return;
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => OrderDetailScreen(orderId: order.id),
                  ),
                );
              },
              borderRadius: BorderRadius.circular(18),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 18,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header - Order Number & Status
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                order.restaurantName,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'คำสั่งซื้อ #${order.orderNumber}',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        _buildStatusBadge(order.status),
                      ],
                    ),

                    const Divider(height: 24, thickness: 1.2),

                    // Items Preview
                    ...order.items
                        .take(2)
                        .map(
                          (item) => Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary.withOpacity(0.08),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    '${item.quantity}x',
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    item.menuItemName,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    if (order.items.length > 2)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          'และอีก ${order.items.length - 2} รายการ',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ),

                    const SizedBox(height: 14),

                    // Total & Date
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.calendar_today,
                              size: 16,
                              color: AppColors.textSecondary.withOpacity(0.7),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              _formatDate(order.createdAt),
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [AppColors.primary, AppColors.secondary],
                            ),
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.primary.withOpacity(0.18),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Text(
                            '฿${order.calculateTotalAmount().toStringAsFixed(0)}',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),

                    // Queue Number (if preparing)
                    if (order.isPreparing && order.queueNumber != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.confirmation_number,
                              color: AppColors.primary,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'เลขคิว: ${order.queueNumber}',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (order.status == Order.statusCompleted)
                      FutureBuilder<Review?>(
                        future: _reviewService.getReviewByOrderId(order.id),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return const SizedBox.shrink();
                          }
                          if (snapshot.data == null) {
                            return Padding(
                              padding: const EdgeInsets.only(top: 12),
                              child: OutlinedButton.icon(
                                icon: const Icon(
                                  Icons.rate_review,
                                  color: AppColors.primary,
                                ),
                                label: const Text(
                                  'รีวิวอาหาร',
                                  style: TextStyle(
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                style: OutlinedButton.styleFrom(
                                  side: const BorderSide(
                                    color: AppColors.primary,
                                    width: 1.5,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 18,
                                    vertical: 12,
                                  ),
                                  backgroundColor: AppColors.primary
                                      .withOpacity(0.07),
                                ),
                                onPressed: () async {
                                  // ดึงชื่อจริงของลูกค้าจาก UserService ก่อน
                                  String customerName = '';
                                  try {
                                    final userService = UserService();
                                    final userModel = await userService
                                        .getUserById(user?.uid ?? '');
                                    customerName = userModel?.name ?? '';
                                  } catch (_) {
                                    customerName = '';
                                  }
                                  showModalBottomSheet(
                                    context: context,
                                    isScrollControlled: true,
                                    backgroundColor: Colors.transparent,
                                    builder: (context) => ReviewBottomSheet(
                                      orderId: order.id,
                                      restaurantId: order.restaurantId,
                                      customerId: user?.uid ?? '',
                                      customerName: customerName,
                                      onSubmit: (rating, comment) async {
                                        final review = Review(
                                          id: '',
                                          orderId: order.id,
                                          restaurantId: order.restaurantId,
                                          customerId: user?.uid ?? '',
                                          customerName: customerName,
                                          rating: rating,
                                          comment: comment,
                                          createdAt: DateTime.now(),
                                          updatedAt: null,
                                        );
                                        await _reviewService.createReview(
                                          review,
                                        );
                                        if (mounted) setState(() {});
                                      },
                                    ),
                                  );
                                },
                              ),
                            );
                          }
                          return const SizedBox.shrink();
                        },
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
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
    );
  }

  Widget _buildStatusBadge(String status) {
    Color bgColor;
    Color textColor;
    String label;
    IconData icon;

    switch (status) {
      case 'pending_confirmation':
        bgColor = Colors.orange.shade50;
        textColor = Colors.orange.shade700;
        label = 'รอยืนยัน';
        icon = Icons.access_time;
        break;
      case 'pending_payment':
        bgColor = Colors.blue.shade50;
        textColor = Colors.blue.shade700;
        label = 'รอชำระเงิน';
        icon = Icons.payment;
        break;
      case 'preparing':
        bgColor = Colors.purple.shade50;
        textColor = Colors.purple.shade700;
        label = 'กำลังเตรียม';
        icon = Icons.restaurant;
        break;
      case 'completed':
        bgColor = Colors.green.shade50;
        textColor = Colors.green.shade700;
        label = 'เสร็จสิ้น';
        icon = Icons.check_circle;
        break;
      case 'cancelled':
        bgColor = Colors.red.shade50;
        textColor = Colors.red.shade700;
        label = 'ยกเลิก';
        icon = Icons.cancel;
        break;
      default:
        bgColor = Colors.grey.shade50;
        textColor = Colors.grey.shade700;
        label = 'ไม่ทราบสถานะ';
        icon = Icons.help_outline;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: textColor.withOpacity(0.08),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: textColor),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    final months = [
      'ม.ค.',
      'ก.พ.',
      'มี.ค.',
      'เม.ย.',
      'พ.ค.',
      'มิ.ย.',
      'ก.ค.',
      'ส.ค.',
      'ก.ย.',
      'ต.ค.',
      'พ.ย.',
      'ธ.ค.',
    ];

    final day = date.day;
    final month = months[date.month - 1];
    final year = date.year + 543;
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');

    return '$day $month $year เวลา $hour:$minute น.';
  }
}
