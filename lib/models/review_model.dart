import 'package:cloud_firestore/cloud_firestore.dart';

class Review {
  final String id;
  final String orderId;
  final String restaurantId;
  final String customerId;
  final String customerName;
  final double rating; // 1.0 - 5.0
  final String comment;
  final DateTime createdAt;
  final DateTime? updatedAt;

  Review({
    required this.id,
    required this.orderId,
    required this.restaurantId,
    required this.customerId,
    required this.customerName,
    required this.rating,
    required this.comment,
    required this.createdAt,
    this.updatedAt,
  });

  /// Check if review has comment
  bool get hasComment => comment.isNotEmpty;

  /// Check if review is positive (rating >= 4.0)
  bool get isPositive => rating >= 4.0;

  /// Check if review is negative (rating < 3.0)
  bool get isNegative => rating < 3.0;

  /// Check if review is neutral (rating == 3.0)
  bool get isNeutral => rating == 3.0;

  /// Get rating text in Thai
  String getRatingText() {
    if (rating >= 4.5) {
      return 'ดีมาก';
    } else if (rating >= 4.0) {
      return 'ดี';
    } else if (rating >= 3.0) {
      return 'ปานกลาง';
    } else if (rating >= 2.0) {
      return 'พอใช้';
    } else {
      return 'ต้องปรับปรุง';
    }
  }

  /// Get star count (for display)
  int get starCount => rating.round();

  /// Check if review has been edited
  bool get isEdited => updatedAt != null;

  // Firestore serialization
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'orderId': orderId,
      'restaurantId': restaurantId,
      'customerId': customerId,
      'customerName': customerName,
      'rating': rating,
      'comment': comment,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
    };
  }

  /// Factory method to create a Review from Firestore document
  factory Review.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return Review(
      id: doc.id,
      orderId: data['orderId'] ?? '',
      restaurantId: data['restaurantId'] ?? '',
      customerId: data['customerId'] ?? '',
      customerName: data['customerName'] ?? 'ลูกค้าทั่วไป',
      rating: (data['rating'] ?? 0.0).toDouble(),
      comment: data['comment'] ?? '',
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: data['updatedAt'] != null
          ? (data['updatedAt'] as Timestamp).toDate()
          : null,
    );
  }
  // เพิ่มส่วนนี้เข้าไปใน class Review (ต่อจาก toFirestore ก็ได้ครับ)
  Review copyWith({
    String? id,
    String? orderId,
    String? restaurantId,
    String? customerId,
    String? customerName,
    double? rating,
    String? comment,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Review(
      id: id ?? this.id,
      orderId: orderId ?? this.orderId,
      restaurantId: restaurantId ?? this.restaurantId,
      customerId: customerId ?? this.customerId,
      customerName: customerName ?? this.customerName,
      rating: rating ?? this.rating,
      comment: comment ?? this.comment,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Convert Review object to Map for Firestore
  Map<String, dynamic> toFirestore() {
    return {
      'orderId': orderId,
      'restaurantId': restaurantId,
      'customerId': customerId,
      'customerName': customerName,
      'rating': rating,
      'comment': comment,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
    };
  }

  // Equality operators
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is Review &&
        other.id == id &&
        other.orderId == orderId &&
        other.restaurantId == restaurantId &&
        other.customerId == customerId &&
        other.rating == rating;
  }

  @override
  int get hashCode {
    return id.hashCode ^
        orderId.hashCode ^
        restaurantId.hashCode ^
        customerId.hashCode ^
        rating.hashCode;
  }

  @override
  String toString() {
    return 'Review(id: $id, restaurantId: $restaurantId, rating: $rating, customerName: $customerName)';
  }
}
