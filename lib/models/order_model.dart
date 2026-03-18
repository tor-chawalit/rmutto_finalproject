import 'package:cloud_firestore/cloud_firestore.dart';
import 'order_item_model.dart';

class Order {
  final String id;
  final String orderNumber;
  final String customerId;
  final String customerName;
  final String restaurantId;
  final String restaurantName;
  final List<OrderItem> items;
  final String
  status; // pending_confirmation, pending_payment, preparing, completed, cancelled
  final String paymentMethod; // promptpay
  final String? paymentSlipUrl;
  final int? queueNumber;
  final String? specialInstructions;
  final String? cancelReason;
  final bool isModified; // true ถ้าร้านแก้ไขออเดอร์ (ยกเลิกบางเมนู)
  final double? originalAmount; // ราคาเดิมก่อนแก้ไข (ถ้ามีการแก้ไข)
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? confirmedAt;
  final DateTime? paidAt;
  final DateTime? completedAt;

  Order({
    required this.id,
    required this.orderNumber,
    required this.customerId,
    required this.customerName,
    required this.restaurantId,
    required this.restaurantName,
    required this.items,
    this.status = 'pending_confirmation',
    this.paymentMethod = 'promptpay',
    this.paymentSlipUrl,
    this.queueNumber,
    this.specialInstructions,
    this.cancelReason,
    this.isModified = false,
    this.originalAmount,
    required this.createdAt,
    required this.updatedAt,
    this.confirmedAt,
    this.paidAt,
    this.completedAt,
  });

  // Status constants
  static const String statusPendingConfirmation = 'pending_confirmation';
  static const String statusPendingPayment = 'pending_payment';
  static const String statusPreparing = 'preparing';
  static const String statusCompleted = 'completed';
  static const String statusCancelled = 'cancelled';

  /// Calculate total amount from all available items only
  double calculateTotalAmount() {
    return items.fold(0.0, (sum, item) => sum + item.calculateSubtotal());
  }

  /// Get available items count (excluding cancelled items)
  int get availableItemsCount {
    return items.where((item) => item.isAvailable).length;
  }

  /// Get cancelled items count
  int get cancelledItemsCount {
    return items.where((item) => !item.isAvailable).length;
  }

  /// Check if order has any cancelled items
  bool get hasCancelledItems => cancelledItemsCount > 0;

  /// Get total item count
  int get totalItems {
    return items.fold(0, (sum, item) => sum + item.quantity);
  }

  /// Check if order is pending confirmation
  bool get isPendingConfirmation => status == statusPendingConfirmation;

  /// Check if order is pending payment
  bool get isPendingPayment => status == statusPendingPayment;

  /// Check if order is being prepared
  bool get isPreparing => status == statusPreparing;

  /// Check if order is completed
  bool get isCompleted => status == statusCompleted;

  /// Check if order is cancelled
  bool get isCancelled => status == statusCancelled;

  /// Check if order is active (not completed or cancelled)
  bool get isActive => !isCompleted && !isCancelled;

  /// Check if order can be confirmed
  bool canConfirm() {
    return isPendingConfirmation && items.isNotEmpty;
  }

  /// Check if order can be cancelled
  bool canCancel() {
    // Can cancel before payment is confirmed
    return isPendingConfirmation || isPendingPayment;
  }

  /// Check if order has payment slip
  bool get hasPaymentSlip =>
      paymentSlipUrl != null && paymentSlipUrl!.isNotEmpty;

  /// Check if order has queue number
  bool get hasQueueNumber => queueNumber != null;

  /// Get status text in Thai
  String getStatusText() {
    switch (status) {
      case statusPendingConfirmation:
        return 'รอยืนยันคำสั่งซื้อ';
      case statusPendingPayment:
        return 'รอชำระเงิน';
      case statusPreparing:
        return 'กำลังเตรียม';
      case statusCompleted:
        return 'สำเร็จ';
      case statusCancelled:
        return 'ยกเลิก';
      default:
        return 'ไม่ทราบสถานะ';
    }
  }

  /// Get status color based on status
  String getStatusColor() {
    switch (status) {
      case statusPendingConfirmation:
        return 'orange';
      case statusPendingPayment:
        return 'blue';
      case statusPreparing:
        return 'purple';
      case statusCompleted:
        return 'green';
      case statusCancelled:
        return 'red';
      default:
        return 'grey';
    }
  }

  // Firestore serialization
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'orderNumber': orderNumber,
      'customerId': customerId,
      'customerName': customerName,
      'restaurantId': restaurantId,
      'restaurantName': restaurantName,
      'items': items.map((item) => item.toMap()).toList(),
      'totalAmount': calculateTotalAmount(),
      'status': status,
      'paymentMethod': paymentMethod,
      'paymentSlipUrl': paymentSlipUrl,
      'queueNumber': queueNumber,
      'specialInstructions': specialInstructions,
      'cancelReason': cancelReason,
      'isModified': isModified,
      'originalAmount': originalAmount,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'confirmedAt': confirmedAt != null
          ? Timestamp.fromDate(confirmedAt!)
          : null,
      'paidAt': paidAt != null ? Timestamp.fromDate(paidAt!) : null,
      'completedAt': completedAt != null
          ? Timestamp.fromDate(completedAt!)
          : null,
    };
  }

  factory Order.fromMap(Map<String, dynamic> map) {
    return Order(
      id: map['id'] ?? '',
      orderNumber: map['orderNumber'] ?? '',
      customerId: map['customerId'] ?? '',
      customerName: map['customerName'] ?? '',
      restaurantId: map['restaurantId'] ?? '',
      restaurantName: map['restaurantName'] ?? '',
      items:
          (map['items'] as List<dynamic>?)
              ?.map((item) => OrderItem.fromMap(item as Map<String, dynamic>))
              .toList() ??
          [],
      status: map['status'] ?? statusPendingConfirmation,
      paymentMethod: map['paymentMethod'] ?? 'promptpay',
      paymentSlipUrl: map['paymentSlipUrl'],
      queueNumber: map['queueNumber'],
      specialInstructions: map['specialInstructions'],
      cancelReason: map['cancelReason'],
      isModified: map['isModified'] ?? false,
      originalAmount: map['originalAmount']?.toDouble(),
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (map['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      confirmedAt: (map['confirmedAt'] as Timestamp?)?.toDate(),
      paidAt: (map['paidAt'] as Timestamp?)?.toDate(),
      completedAt: (map['completedAt'] as Timestamp?)?.toDate(),
    );
  }

  factory Order.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Order.fromMap(data);
  }

  Map<String, dynamic> toFirestore() {
    return toMap();
  }

  // CopyWith method for immutability
  Order copyWith({
    String? id,
    String? orderNumber,
    String? customerId,
    String? customerName,
    String? restaurantId,
    String? restaurantName,
    List<OrderItem>? items,
    String? status,
    String? paymentMethod,
    String? paymentSlipUrl,
    int? queueNumber,
    String? specialInstructions,
    String? cancelReason,
    bool? isModified,
    double? originalAmount,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? confirmedAt,
    DateTime? paidAt,
    DateTime? completedAt,
  }) {
    return Order(
      id: id ?? this.id,
      orderNumber: orderNumber ?? this.orderNumber,
      customerId: customerId ?? this.customerId,
      customerName: customerName ?? this.customerName,
      restaurantId: restaurantId ?? this.restaurantId,
      restaurantName: restaurantName ?? this.restaurantName,
      items: items ?? this.items,
      status: status ?? this.status,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      paymentSlipUrl: paymentSlipUrl ?? this.paymentSlipUrl,
      queueNumber: queueNumber ?? this.queueNumber,
      specialInstructions: specialInstructions ?? this.specialInstructions,
      cancelReason: cancelReason ?? this.cancelReason,
      isModified: isModified ?? this.isModified,
      originalAmount: originalAmount ?? this.originalAmount,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      confirmedAt: confirmedAt ?? this.confirmedAt,
      paidAt: paidAt ?? this.paidAt,
      completedAt: completedAt ?? this.completedAt,
    );
  }

  // Equality operators
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is Order &&
        other.id == id &&
        other.orderNumber == orderNumber &&
        other.customerId == customerId &&
        other.restaurantId == restaurantId &&
        other.status == status;
  }

  @override
  int get hashCode {
    return id.hashCode ^
        orderNumber.hashCode ^
        customerId.hashCode ^
        restaurantId.hashCode ^
        status.hashCode;
  }

  @override
  String toString() {
    return 'Order(orderNumber: $orderNumber, status: $status, totalAmount: ${calculateTotalAmount()}, items: ${items.length})';
  }
}
