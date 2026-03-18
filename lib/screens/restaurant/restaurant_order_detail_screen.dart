import 'package:final_project_69/services/user_service.dart';
import 'package:flutter/material.dart';
import '../../models/order_model.dart';
import '../../models/order_item_model.dart';
import '../../services/order_service.dart';
import '../../constants/colors.dart';

class RestaurantOrderDetailScreen extends StatefulWidget {
  final String orderId;

  const RestaurantOrderDetailScreen({super.key, required this.orderId});

  @override
  State<RestaurantOrderDetailScreen> createState() =>
      _RestaurantOrderDetailScreenState();
}

class _RestaurantOrderDetailScreenState
    extends State<RestaurantOrderDetailScreen> {
  final OrderService _orderService = OrderService();

  // Track modified items
  List<OrderItem> _modifiedItems = [];
  Map<String, bool> _itemAvailability = {};
  Map<String, int> _modifiedQuantities = {};
  Map<String, TextEditingController> _cancelReasonControllers = {};

  bool _isLoading = false;
  String? _error;

  @override
  void dispose() {
    // Dispose all controllers
    for (var controller in _cancelReasonControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _initializeItems(Order order) {
    if (_modifiedItems.isEmpty) {
      _modifiedItems = List.from(order.items);

      // Initialize availability and quantity maps
      for (int i = 0; i < order.items.length; i++) {
        final item = order.items[i];
        final key = i.toString();
        _itemAvailability[key] = item.isAvailable;
        _modifiedQuantities[key] = item.quantity;

        if (!_cancelReasonControllers.containsKey(key)) {
          _cancelReasonControllers[key] = TextEditingController(
            text: item.cancelReason ?? '',
          );
        }
      }
    }
  }

  String _getItemKey(int index) {
    return index.toString();
  }

  void _toggleItemAvailability(int index, bool isAvailable) {
    setState(() {
      final key = _getItemKey(index);
      _itemAvailability[key] = isAvailable;

      // If item is available again, clear cancel reason
      if (isAvailable) {
        _cancelReasonControllers[key]?.clear();
      }
    });
  }

  double _calculateFinalAmount() {
    double total = 0.0;
    for (int i = 0; i < _modifiedItems.length; i++) {
      final item = _modifiedItems[i];
      final key = _getItemKey(i);
      final isAvailable = _itemAvailability[key] ?? true;
      final qty = _modifiedQuantities[key] ?? item.quantity;

      if (isAvailable) {
        total += (item.basePrice + item.modifierPrice) * qty;
      }
    }
    return total;
  }

  bool _hasModifications() {
    for (int i = 0; i < _modifiedItems.length; i++) {
      final key = _getItemKey(i);
      final isAvailable = _itemAvailability[key] ?? true;
      if (!isAvailable) return true;
      final qty = _modifiedQuantities[key] ?? _modifiedItems[i].quantity;
      if (qty < _modifiedItems[i].quantity) return true;
    }
    return false;
  }

  Future<void> _confirmOrder(Order order) async {
    // Validate cancel/modification reasons
    for (int i = 0; i < _modifiedItems.length; i++) {
      final key = _getItemKey(i);
      final isAvailable = _itemAvailability[key] ?? true;
      final qty = _modifiedQuantities[key] ?? _modifiedItems[i].quantity;
      final needsReason = !isAvailable || qty < _modifiedItems[i].quantity;

      if (needsReason) {
        final reason = _cancelReasonControllers[key]?.text.trim() ?? '';
        if (reason.isEmpty) {
          setState(() {
            _error = 'กรุณาระบุเหตุผลสำหรับรายการที่เปลี่ยนแปลง';
          });
          return;
        }
      }
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final hasModifications = _hasModifications();

      if (hasModifications) {
        // Build modified items with updated availability and quantity
        final modifiedItems = <OrderItem>[];
        for (int i = 0; i < _modifiedItems.length; i++) {
          final item = _modifiedItems[i];
          final key = _getItemKey(i);
          final isAvailable = _itemAvailability[key] ?? true;
          final qty = _modifiedQuantities[key] ?? item.quantity;
          final reason = _cancelReasonControllers[key]?.text.trim();
          final needsReason = !isAvailable || qty < item.quantity;

          modifiedItems.add(
            item.copyWith(
              isAvailable: isAvailable,
              quantity: isAvailable ? qty : item.quantity,
              cancelReason: needsReason ? reason : null,
            ),
          );
        }

        await _orderService.confirmOrderWithModifications(
          widget.orderId,
          modifiedItems,
        );
      } else {
        await _orderService.confirmOrder(widget.orderId);
      }

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('ยืนยันออเดอร์สำเร็จ'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _cancelOrder() async {
    // Show confirmation dialog
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('ยกเลิกออเดอร์'),
        content: const Text('คุณต้องการยกเลิกออเดอร์ทั้งหมดใช่หรือไม่?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('ยกเลิก'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('ยืนยันการยกเลิก'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    // Ask for cancel reason
    final reasonController = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('เหตุผลในการยกเลิก'),
        content: TextField(
          controller: reasonController,
          decoration: const InputDecoration(
            hintText: 'เช่น ร้านปิดทำการ, วัตถุดิบหมด',
            border: OutlineInputBorder(),
          ),
          maxLines: 3,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('ยกเลิก'),
          ),
          ElevatedButton(
            onPressed: () {
              final text = reasonController.text.trim();
              if (text.isNotEmpty) {
                Navigator.pop(context, text);
              }
            },
            child: const Text('ยืนยัน'),
          ),
        ],
      ),
    );

    if (reason == null || reason.isEmpty) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      await _orderService.cancelOrderByRestaurant(widget.orderId, reason);

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('ยกเลิกออเดอร์สำเร็จ'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('รายละเอียดออเดอร์'),
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
      ),
      body: StreamBuilder<Order?>(
        stream: _orderService.streamOrder(widget.orderId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('เกิดข้อผิดพลาด: ${snapshot.error}'));
          }

          final order = snapshot.data;
          if (order == null) {
            return const Center(child: Text('ไม่พบข้อมูลออเดอร์'));
          }

          // Initialize items on first load
          _initializeItems(order);

          // If order is not pending confirmation OR already modified (awaiting customer), show read-only
          if (!order.isPendingConfirmation || order.isModified) {
            return _buildReadOnlyView(order);
          }

          return _buildEditableView(order);
        },
      ),
    );
  }

  Widget _buildReadOnlyView(Order order) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Show "waiting for customer" banner when restaurant already sent modification
          if (order.isModified && order.isPendingConfirmation)
            Container(
              padding: const EdgeInsets.all(12),
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.blue.shade300),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.hourglass_empty,
                    color: Colors.blue.shade700,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'กำลังรอลูกค้ายืนยันการแก้ไข',
                      style: TextStyle(fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
          _buildOrderInfo(order),
          const SizedBox(height: 16),
          _buildCustomerInfo(order),
          const SizedBox(height: 16),
          _buildItemsList(order, isEditable: false),
          const SizedBox(height: 16),
          _buildSummary(order),
        ],
      ),
    );
  }

  Widget _buildEditableView(Order order) {
    final finalAmount = _calculateFinalAmount();
    final originalAmount = order.calculateTotalAmount();
    final hasModifications = _hasModifications();

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_error != null)
                  Container(
                    padding: const EdgeInsets.all(12),
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.red),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.error, color: Colors.red),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _error!,
                            style: const TextStyle(color: Colors.red),
                          ),
                        ),
                      ],
                    ),
                  ),

                _buildOrderInfo(order),
                const SizedBox(height: 16),
                _buildCustomerInfo(order),
                const SizedBox(height: 16),
                _buildItemsList(order, isEditable: true),
                const SizedBox(height: 16),

                // Price summary
                Container(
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
                      if (hasModifications) ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'ราคาเดิม',
                              style: TextStyle(
                                fontSize: 14,
                                color: AppColors.textSecondary,
                                decoration: TextDecoration.lineThrough,
                              ),
                            ),
                            Text(
                              '฿${originalAmount.toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontSize: 14,
                                color: AppColors.textSecondary,
                                decoration: TextDecoration.lineThrough,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                      ],
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            hasModifications ? 'ราคาหลังแก้ไข' : 'ยอดรวม',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            '฿${finalAmount.toStringAsFixed(2)}',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: hasModifications
                                  ? Colors.orange
                                  : AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        // Bottom action buttons
        Container(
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
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (hasModifications)
                Container(
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info, color: Colors.orange.shade700, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'ออเดอร์นี้มีการแก้ไข ลูกค้าจะเห็นรายการที่ยกเลิก',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.orange.shade900,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _isLoading ? null : _cancelOrder,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                        side: const BorderSide(color: Colors.red),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: const Text('ยกเลิกทั้งหมด'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : () => _confirmOrder(order),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: hasModifications
                            ? Colors.orange
                            : AppColors.primary,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: _isLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.white,
                                ),
                              ),
                            )
                          : Text(
                              hasModifications
                                  ? 'ยืนยัน (มีการแก้ไข)'
                                  : 'ยืนยันออเดอร์',
                            ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildOrderInfo(Order order) {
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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'ออเดอร์ #${order.orderNumber}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              _buildStatusBadge(order.status),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'เวลาสั่ง: ${_formatDateTime(order.createdAt)}',
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCustomerInfo(Order order) {
    return FutureBuilder<String>(
      future: _getCustomerName(order.customerId),
      builder: (context, snapshot) {
        final customerName = snapshot.data ?? order.customerName;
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
              const Text(
                'ข้อมูลลูกค้า',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(
                    Icons.person,
                    size: 20,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: 8),
                  Text(customerName, style: const TextStyle(fontSize: 14)),
                ],
              ),
              if (order.specialInstructions != null &&
                  order.specialInstructions!.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.06),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AppColors.primary.withOpacity(0.25),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.chat_bubble_outline,
                        size: 18,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'หมายเหตุถึงร้าน',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              order.specialInstructions!,
                              style: TextStyle(
                                fontSize: 14,
                                color: AppColors.textPrimary,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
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

  Widget _buildItemsList(Order order, {required bool isEditable}) {
    return Container(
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
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'รายการอาหาร',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
          const Divider(height: 1),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _modifiedItems.length,
            separatorBuilder: (context, index) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final item = _modifiedItems[index];
              final key = _getItemKey(index);
              final isAvailable = _itemAvailability[key] ?? true;

              return _buildOrderItem(item, key, isAvailable, isEditable);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildOrderItem(
    OrderItem item,
    String key,
    bool isAvailable,
    bool isEditable,
  ) {
    final currentQty = _modifiedQuantities[key] ?? item.quantity;
    final qtyReduced = isAvailable && currentQty < item.quantity;
    final showReasonField = isEditable && (!isAvailable || qtyReduced);

    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isEditable)
                Checkbox(
                  value: isAvailable,
                  onChanged: (value) {
                    if (value != null) {
                      final index = _modifiedItems.indexOf(item);
                      if (index != -1) {
                        _toggleItemAvailability(index, value);
                        if (value) {
                          // restore original quantity when re-enabling
                          setState(() {
                            _modifiedQuantities[key] = item.quantity;
                          });
                        }
                      }
                    }
                  },
                  activeColor: AppColors.primary,
                ),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.menuItemName,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: isAvailable
                                  ? AppColors.textPrimary
                                  : AppColors.textSecondary,
                              decoration: isAvailable
                                  ? null
                                  : TextDecoration.lineThrough,
                            ),
                          ),
                        ),
                        // Quantity display / control
                        if (isEditable && isAvailable)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              InkWell(
                                onTap: currentQty > 1
                                    ? () => setState(() {
                                        _modifiedQuantities[key] =
                                            currentQty - 1;
                                      })
                                    : null,
                                child: Icon(
                                  Icons.remove_circle_outline,
                                  size: 22,
                                  color: currentQty > 1
                                      ? Colors.orange
                                      : Colors.grey.shade300,
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                ),
                                child: Text(
                                  '$currentQty',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              InkWell(
                                onTap: currentQty < item.quantity
                                    ? () => setState(() {
                                        _modifiedQuantities[key] =
                                            currentQty + 1;
                                      })
                                    : null,
                                child: Icon(
                                  Icons.add_circle_outline,
                                  size: 22,
                                  color: currentQty < item.quantity
                                      ? AppColors.primary
                                      : Colors.grey.shade300,
                                ),
                              ),
                              if (qtyReduced)
                                Text(
                                  ' /เดิม ${item.quantity}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Colors.orange,
                                  ),
                                ),
                            ],
                          )
                        else
                          Text(
                            'x${isEditable ? currentQty : item.quantity}',
                            style: TextStyle(
                              fontSize: 14,
                              color: isAvailable
                                  ? AppColors.textSecondary
                                  : AppColors.textSecondary.withOpacity(0.5),
                            ),
                          ),
                      ],
                    ),

                    // Modifiers — แสดงต่อจากชื่อเมนูทันที
                    if (item.selectedModifiers.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      ...item.selectedModifiers.map(
                        (modifier) => Padding(
                          padding: const EdgeInsets.only(left: 4, top: 3),
                          child: Row(
                            children: [
                              Icon(
                                Icons.add,
                                size: 14,
                                color: isAvailable
                                    ? AppColors.textSecondary
                                    : AppColors.textSecondary.withOpacity(0.4),
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  '${modifier.name}  (+฿${modifier.price.toStringAsFixed(0)})',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: isAvailable
                                        ? AppColors.textSecondary
                                        : AppColors.textSecondary.withOpacity(
                                            0.4,
                                          ),
                                    decoration: isAvailable
                                        ? null
                                        : TextDecoration.lineThrough,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),

          // หมายเหตุเมนู (per-item note) — อยู่ท้ายสุด
          if (item.hasSpecialInstructions) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: Colors.amber.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.amber.shade300),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.edit_note, size: 18, color: Colors.amber.shade800),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'หมายเหตุเมนู',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.amber.shade800,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          item.specialInstructions!,
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.amber.shade900,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Reason input: shown when item cancelled or quantity reduced
          if (showReasonField) ...[
            const SizedBox(height: 12),
            TextField(
              controller: _cancelReasonControllers[key],
              decoration: InputDecoration(
                labelText: isAvailable
                    ? 'เหตุผลที่ทำได้แค่บางส่วน'
                    : 'เหตุผลที่ไม่สามารถทำได้',
                hintText: 'เช่น วัตถุดิบหมด, สั่งได้แค่ส่วนหนึ่ง',
                border: const OutlineInputBorder(),
                isDense: true,
              ),
              maxLines: 2,
            ),
          ],

          // Show cancel reason in read-only mode
          if (!isEditable &&
              item.cancelReason != null &&
              item.cancelReason!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    size: 16,
                    color: Colors.orange.shade700,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'หมายเหตุ: ${item.cancelReason}',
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
        ],
      ),
    );
  }

  Widget _buildSummary(Order order) {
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
          const Text(
            'สรุปยอด',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),

          if (order.isModified && order.originalAmount != null) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'ราคาเดิม',
                  style: TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                    decoration: TextDecoration.lineThrough,
                  ),
                ),
                Text(
                  '฿${order.originalAmount!.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                    decoration: TextDecoration.lineThrough,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                order.isModified ? 'ราคาหลังแก้ไข' : 'ยอดรวม',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                '฿${order.calculateTotalAmount().toStringAsFixed(2)}',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: order.isModified ? Colors.orange : AppColors.primary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    Color color;
    String text;

    switch (status) {
      case Order.statusPendingConfirmation:
        color = Colors.orange;
        text = 'รอยืนยัน';
        break;
      case Order.statusPendingPayment:
        color = Colors.blue;
        text = 'รอชำระเงิน';
        break;
      case Order.statusPreparing:
        color = Colors.purple;
        text = 'กำลังทำ';
        break;
      case Order.statusCompleted:
        color = Colors.green;
        text = 'เสร็จสิ้น';
        break;
      case Order.statusCancelled:
        color = Colors.red;
        text = 'ยกเลิก';
        break;
      default:
        color = Colors.grey;
        text = status;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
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
      return '${dateTime.day}/${dateTime.month}/${dateTime.year} ${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
    }
  }
}
