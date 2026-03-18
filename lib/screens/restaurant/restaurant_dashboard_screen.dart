import 'package:final_project_69/screens/restaurant/edit_restaurant_profile_screen.dart';
import 'package:final_project_69/screens/restaurant/restaurant_reviews_screen.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import '../../services/notification_service.dart';
import '../../constants/colors.dart';
import '../../models/order_model.dart';
import '../../services/order_service.dart';
import 'restaurant_orders_screen.dart';
import 'restaurant_menu_list_screen.dart';
import 'restaurant_reviews_screen.dart';

class RestaurantDashboardScreen extends StatefulWidget {
  const RestaurantDashboardScreen({super.key});

  @override
  State<RestaurantDashboardScreen> createState() =>
      _RestaurantDashboardScreenState();
}

class _RestaurantDashboardScreenState extends State<RestaurantDashboardScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final OrderService _orderService = OrderService();

  String? _restaurantId;
  String? _restaurantName;
  bool? _isOpen;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadRestaurantData();
    _setupNotifications();
  }

  void _setupNotifications() {
    // ขอ permission (สำหรับเครื่องใหม่ที่ยังไม่ได้ grant)
    FirebaseMessaging.instance.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
  }

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> _loadRestaurantData() async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        if (mounted) {
          Navigator.pushReplacementNamed(context, '/login');
        }
        return;
      }

      // ดึงข้อมูล user จาก Firestore
      final userDoc = await _firestore.collection('users').doc(user.uid).get();

      if (!userDoc.exists) {
        throw Exception('ไม่พบข้อมูลผู้ใช้');
      }

      final userData = userDoc.data()!;
      final userType = userData['userType'];

      if (userType != 'restaurant') {
        // ถ้าไม่ใช่ร้านค้า ให้กลับไปหน้า home
        if (mounted) {
          Navigator.pushReplacementNamed(context, '/home');
        }
        return;
      }

      // ดึงร้านค้าจาก ownerId
      final restaurantQuery = await _firestore
          .collection('restaurants')
          .where('ownerId', isEqualTo: user.uid)
          .limit(1)
          .get();

      if (restaurantQuery.docs.isEmpty) {
        // ยังไม่มีร้าน - แสดงหน้าขอให้สร้างร้าน
        setState(() {
          _restaurantId = null;
          _restaurantName = null;
          _isLoading = false;
        });
        return;
      }

      final restaurantDoc = restaurantQuery.docs.first;
      final restaurantData = restaurantDoc.data();

      setState(() {
        _restaurantId = restaurantDoc.id;
        _restaurantName = restaurantData['restaurantName'];
        _isOpen = restaurantData['isOpen'] ?? true;
        _isLoading = false;
      });

      // บันทึก FCM token ทุกครั้งที่ restaurant dashboard โหลด
      await NotificationService().saveTokenToDatabase();
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('เกิดข้อผิดพลาด: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // เพิ่มฟังก์ชันนี้เข้าไปใน Class _RestaurantDashboardScreenState
  Future<void> _toggleOpenStatus(bool value) async {
    if (_restaurantId == null) return;

    // 1. อัปเดต UI ทันทีเพื่อให้ปุ่มเลื่อนทันทีที่กด
    setState(() {
      _isOpen = value;
    });

    try {
      // 2. อัปเดตข้อมูลไปยัง Firestore
      await _firestore.collection('restaurants').doc(_restaurantId).update({
        'isOpen': value,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // 3. แสดง SnackBar แจ้งเตือน
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(value ? 'เปิดร้านแล้ว' : 'ปิดร้านแล้ว'),
            backgroundColor: value ? Colors.green : Colors.orange,
            duration: const Duration(seconds: 1),
          ),
        );
      }
    } catch (e) {
      // กรณีเกิด Error ให้คืนค่าเดิมที่หน้าจอ
      setState(() {
        _isOpen = !value;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('เกิดข้อผิดพลาด กรุณาลองใหม่')),
        );
      }
    }
  }

  Future<void> _handleLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('ออกจากระบบ'),
        content: const Text('คุณต้องการออกจากระบบใช่หรือไม่?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('ยกเลิก'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('ออกจากระบบ'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _auth.signOut();
      if (mounted) {
        Navigator.pushReplacementNamed(context, '/login');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (_restaurantId == null || _restaurantName == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: const Text('แดชบอร์ดร้านค้า'),
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          actions: [
            IconButton(
              icon: const Icon(Icons.logout),
              onPressed: _handleLogout,
              tooltip: 'ออกจากระบบ',
            ),
          ],
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade50,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.store_outlined,
                    size: 80,
                    color: Colors.orange.shade700,
                  ),
                ),
                const SizedBox(height: 32),
                const Text(
                  'ยังไม่มีร้านค้า',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Text(
                  'บัญชีของคุณยังไม่มีร้านค้า\nกรุณาติดต่อแอดมินเพื่อสร้างร้านค้า',
                  style: TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                    height: 1.5,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _handleLogout,
                    icon: const Icon(Icons.logout),
                    label: const Text('ออกจากระบบ'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      side: const BorderSide(color: Colors.red),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'แดชบอร์ดร้านค้า',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            Text(
              _restaurantName!,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.normal,
              ),
            ),
          ],
        ),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: _handleLogout,
            tooltip: 'ออกจากระบบ',
          ),
        ],
      ),
      body: StreamBuilder<List<Order>>(
        stream: _orderService.streamOrdersByRestaurant(_restaurantId!),
        builder: (context, snapshot) {
          final orders = snapshot.data ?? [];
          final pendingCount = orders
              .where((o) => o.isPendingConfirmation)
              .length;
          final preparingCount = orders.where((o) => o.isPreparing).length;

          final completedTodayOrders = orders.where((o) {
            if (!o.isCompleted) return false;
            final now = DateTime.now();
            final completed = o.completedAt;
            if (completed == null) return false;
            return completed.year == now.year &&
                completed.month == now.month &&
                completed.day == now.day;
          });

          final completedToday = completedTodayOrders.length;

          final todayRevenue = completedTodayOrders.fold(
            0.0,
            (sum, order) => sum + order.calculateTotalAmount(),
          );

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Open/Close Toggle Card
                if (_isOpen != null)
                  Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: (_isOpen! ? Colors.green : Colors.red)
                                  .withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              _isOpen!
                                  ? Icons.store
                                  : Icons.store_mall_directory_outlined,
                              color: _isOpen! ? Colors.green : Colors.red,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _isOpen! ? 'ร้านเปิดอยู่' : 'ร้านปิดอยู่',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: _isOpen! ? Colors.green : Colors.red,
                                  ),
                                ),
                                Text(
                                  _isOpen!
                                      ? 'ลูกค้าสามารถสั่งอาหารได้'
                                      : 'ลูกค้าไม่สามารถสั่งอาหารได้',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Switch(
                            value: _isOpen!,
                            onChanged: (val) => _toggleOpenStatus(val),
                            activeColor: Colors.green,
                            inactiveThumbColor: Colors.red,
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 16),

                // Summary Cards
                const Text(
                  'สรุปยอด',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _buildSummaryCard(
                        title: 'รอยืนยัน',
                        value: pendingCount.toString(),
                        icon: Icons.schedule,
                        color: Colors.orange,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildSummaryCard(
                        title: 'กำลังเตรียม',
                        value: preparingCount.toString(),
                        icon: Icons.restaurant,
                        color: Colors.purple,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _buildSummaryCard(
                        title: 'เสร็จวันนี้',
                        value: completedToday.toString(),
                        icon: Icons.check_circle,
                        color: Colors.green,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildSummaryCard(
                        title: 'รายได้วันนี้',
                        value: '฿${todayRevenue.toStringAsFixed(0)}',
                        icon: Icons.attach_money,
                        color: AppColors.primary,
                        isSmallValue: false,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 32),

                // Quick Actions
                const Text(
                  'เมนูด่วน',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                _buildQuickActionCard(
                  title: 'จัดการคำสั่งซื้อ',
                  subtitle: 'ดูและจัดการคำสั่งซื้อทั้งหมด',
                  icon: Icons.receipt_long,
                  color: AppColors.primary,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => RestaurantOrdersScreen(
                          restaurantId: _restaurantId!,
                          restaurantName: _restaurantName!,
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 12),
                _buildQuickActionCard(
                  title: 'จัดการเมนู',
                  subtitle: 'เพิ่ม แก้ไข หรือลบเมนูอาหาร',
                  icon: Icons.restaurant_menu,
                  color: Colors.orange,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => RestaurantMenuListScreen(
                          restaurantId: _restaurantId!,
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 12),
                _buildQuickActionCard(
                  title: 'ดูรีวิวร้าน',
                  subtitle: 'ดูรีวิวจากลูกค้าทั้งหมด',
                  icon: Icons.reviews,
                  color: Colors.amber,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => RestaurantReviewsScreen(
                          restaurantId: _restaurantId!,
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 12),
                _buildQuickActionCard(
                  title: 'แก้ไขโปรไฟล์ร้าน',
                  subtitle: 'แก้ไขข้อมูลร้าน',
                  icon: Icons.settings,
                  color: Colors.grey.shade700,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => EditRestaurantProfileScreen(
                          restaurantId: _restaurantId!,
                        ),
                      ),
                    );
                  },
                ),

                const SizedBox(height: 32),

                // Recent Orders
                if (pendingCount > 0) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'คำสั่งซื้อที่รอยืนยัน',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.orange,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          pendingCount.toString(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ...orders
                      .where((o) => o.isPendingConfirmation)
                      .take(3)
                      .map((order) => _buildOrderPreviewCard(order)),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => RestaurantOrdersScreen(
                              restaurantId: _restaurantId!,
                              restaurantName: _restaurantName!,
                            ),
                          ),
                        );
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      child: const Text('ดูทั้งหมด'),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildSummaryCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    bool isSmallValue = true,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              fontSize: isSmallValue ? 24 : 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios,
                size: 16,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOrderPreviewCard(Order order) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => RestaurantOrdersScreen(
                restaurantId: _restaurantId!,
                restaurantName: _restaurantName!,
              ),
            ),
          );
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.schedule,
                  color: Colors.orange,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.orderNumber,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${order.customerName} • ${order.totalItems} รายการ',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '฿${order.calculateTotalAmount().toStringAsFixed(0)}',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
