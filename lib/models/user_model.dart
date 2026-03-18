import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String userId;
  final String email;
  final String name;
  final String phone;
  final String? profileImageUrl;
  final String userType; // 'user' | 'restaurant'
  final String status; // 'active' | 'pending' | 'rejected' | 'suspended'
  final String role; // 'user' | 'admin'
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isActive;
  final String? fcmToken;

  UserModel({
    required this.userId,
    required this.email,
    required this.name,
    required this.phone,
    this.profileImageUrl,
    required this.userType,
    this.status = 'active', // Default = active
    this.role = 'user', // Default = user
    required this.createdAt,
    required this.updatedAt,
    required this.isActive,
    this.fcmToken,
  });

  // ✅ สร้าง UserModel จาก Firestore Document
  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    return UserModel(
      userId: doc.id,
      email: data['email'] ?? '',
      name: data['name'] ?? '',
      phone: data['phone'] ?? '',
      profileImageUrl: data['profileImageUrl'],
      userType: data['userType'] ?? 'user',
      status: data['status'] ?? 'active',
      role: data['role'] ?? 'user',
      createdAt: data['createdAt'] != null
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
      updatedAt: data['updatedAt'] != null
          ? (data['updatedAt'] as Timestamp).toDate()
          : DateTime.now(),
      isActive: data['isActive'] ?? true,
      fcmToken: data['fcmToken'],
    );
  }

  // ✅ แปลง UserModel เป็น Map สำหรับบันทึกลง Firestore
  Map<String, dynamic> toFirestore() {
    return {
      'email': email,
      'name': name,
      'phone': phone,
      'profileImageUrl': profileImageUrl,
      'userType': userType,
      'status': status,
      'role': role,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'isActive': isActive,
      'fcmToken': fcmToken,
    };
  }

  // ✅ Helper Methods
  bool get isCustomer => userType == 'user';
  bool get isRestaurant => userType == 'restaurant';

  // ✅ CopyWith (สำหรับอัพเดทบางฟิลด์)
  UserModel copyWith({
    String? name,
    String? phone,
    String? profileImageUrl,
    String? status,
    bool? isActive,
  }) {
    return UserModel(
      userId: userId,
      email: email,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      profileImageUrl: profileImageUrl ?? this.profileImageUrl,
      userType: userType,
      status: status ?? this.status,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
      isActive: isActive ?? this.isActive,
    );
  }

  @override
  String toString() {
    return 'UserModel(userId: $userId, email: $email, name: $name, userType: $userType, status: $status)';
  }
}
