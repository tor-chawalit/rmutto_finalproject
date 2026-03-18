import 'package:cloud_firestore/cloud_firestore.dart';

class RestaurantModel {
  final String restaurantId;
  final String ownerId;
  final String restaurantName;
  final String description;
  final String? restaurantImage;
  final bool isOpen;
  final double rating;
  final int reviewCount;
  final int queueCount;
  final List<String> categories;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isActive;
  final String? fcmToken;
  RestaurantModel({
    required this.restaurantId,
    required this.ownerId,
    required this.restaurantName,
    required this.description,
    this.restaurantImage,
    this.isOpen = true,
    this.rating = 0.0,
    this.reviewCount = 0,
    this.queueCount = 0,
    this.categories = const [],
    required this.createdAt,
    required this.updatedAt,
    this.isActive = true,
    this.fcmToken,
  });
  Map<String, dynamic> toJson() {
    return {
      'restaurantId': restaurantId,
      'ownerId': ownerId,
      'restaurantName': restaurantName,
      'description': description,
      'restaurantImage': restaurantImage,
      'isOpen': isOpen,
      'rating': rating,
      'reviewCount': reviewCount,
      'queueCount': queueCount,
      'categories': categories,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'isActive': isActive,
      'fcmToken': fcmToken,
    };
  }

  factory RestaurantModel.fromJson(Map<String, dynamic> json) {
    return RestaurantModel(
      restaurantId: json['restaurantId'] ?? '',
      ownerId: json['ownerId'] ?? '',
      restaurantName: json['restaurantName'] ?? 'ไม่พบชื่อร้าน',
      description: json['description'] ?? '',
      // ✅ จุดสำคัญ: ดึงค่ารูปภาพมาเก็บไว้
      restaurantImage: json['restaurantImage'],
      isOpen: json['isOpen'] ?? true,
      rating: (json['rating'] as num?)?.toDouble() ?? 0.0,
      reviewCount: json['reviewCount'] ?? 0,
      queueCount: json['queueCount'] ?? 0,
      categories: json['categories'] != null
          ? List<String>.from(json['categories'])
          : [],
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'])
          : DateTime.now(),
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'])
          : DateTime.now(),
      isActive: json['isActive'] ?? true,
      fcmToken: json['fcmToken'],
    );
  }

  // ✅ สร้าง RestaurantModel จาก Firestore Document
  factory RestaurantModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    return RestaurantModel(
      restaurantId: doc.id,
      ownerId: data['ownerId'] ?? '',
      restaurantName: data['restaurantName'] ?? '',
      description: data['description'] ?? '',
      restaurantImage: data['restaurantImage'],
      isOpen: data['isOpen'] ?? true,
      rating: (data['rating'] ?? 0.0).toDouble(),
      reviewCount: data['reviewCount'] ?? 0,
      queueCount: data['queueCount'] ?? 0,
      categories: List<String>.from(data['categories'] ?? []),
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
      isActive: data['isActive'] ?? true,
      fcmToken: data['fcmToken'],
    );
  }

  // ✅ แปลง RestaurantModel เป็น Map สำหรับบันทึกลง Firestore
  Map<String, dynamic> toFirestore() {
    return {
      'ownerId': ownerId,
      'restaurantName': restaurantName,
      'description': description,
      'restaurantImage': restaurantImage,
      'isOpen': isOpen,
      'rating': rating,
      'reviewCount': reviewCount,
      'queueCount': queueCount,
      'categories': categories,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'isActive': isActive,
      'fcmToken': fcmToken,
    };
  }

  // ✅ Helper Methods
  bool get hasReviews => reviewCount > 0;
  bool get isPopular => reviewCount >= 100 && rating >= 4.0;
  String get ratingText => rating.toStringAsFixed(1);

  // ✅ CopyWith (สำหรับอัพเดทบางฟิลด์)
  RestaurantModel copyWith({
    String? restaurantName,
    String? description,
    String? restaurantImage,
    bool? isOpen,
    double? rating,
    int? reviewCount,
    int? queueCount,
    List<String>? categories,
    bool? isActive,
  }) {
    return RestaurantModel(
      restaurantId: restaurantId,
      ownerId: ownerId,
      restaurantName: restaurantName ?? this.restaurantName,
      description: description ?? this.description,
      restaurantImage: restaurantImage ?? this.restaurantImage,
      isOpen: isOpen ?? this.isOpen,
      rating: rating ?? this.rating,
      reviewCount: reviewCount ?? this.reviewCount,
      queueCount: queueCount ?? this.queueCount,
      categories: categories ?? this.categories,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
      isActive: isActive ?? this.isActive,
    );
  }

  @override
  String toString() {
    return 'RestaurantModel(id: $restaurantId, name: $restaurantName, owner: $ownerId, isOpen: $isOpen, rating: $rating)';
  }
}
