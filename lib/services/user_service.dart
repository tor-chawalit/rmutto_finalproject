import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/user_model.dart';

class UserService {
  Future<void> updateUserStatus(String userId, String status) async {
    try {
      await _usersCollection.doc(userId).update({
        'status': status,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      print('✅ Update status to $status success');
    } catch (e) {
      print('❌ Error updating status: $e');
      throw e;
    }
  }

  // 2. ฟังก์ชันแก้ไขข้อมูลโปรไฟล์ (Admin แก้ไขชื่อ/เบอร์)
  Future<void> updateUserProfile(
    String userId,
    Map<String, dynamic> data,
  ) async {
    try {
      await _usersCollection.doc(userId).update({
        ...data,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      print('✅ Update profile success');
    } catch (e) {
      print('❌ Error updating profile: $e');
      throw e;
    }
  }

  // 3. ฟังก์ชันลบบัญชีผู้ใช้และข้อมูลร้านค้า
  Future<void> deleteUserAccount(String userId) async {
    try {
      // ลบจากคอลเลกชัน users
      await _usersCollection.doc(userId).delete();
      // ลบจากคอลเลกชัน restaurants (ถ้ามี)
      await _firestore.collection('restaurants').doc(userId).delete();
      print('✅ Delete user $userId success');
    } catch (e) {
      print('❌ Error deleting user: $e');
      throw e;
    }
  }

  /// ดึง UserModel (เจ้าของร้าน) จาก restaurantId
  /// 1. หา ownerId จาก restaurants collection
  /// 2. เอา ownerId ไปดึง user จาก users collection
  Future<UserModel?> getOwnerByRestaurantId(String restaurantId) async {
    try {
      // 1. หา ownerId จาก restaurants collection
      final restaurantDoc = await _firestore
          .collection('restaurants')
          .doc(restaurantId)
          .get();
      if (!restaurantDoc.exists) {
        print('❌ ไม่พบร้าน restaurantId: $restaurantId');
        return null;
      }
      final ownerId = restaurantDoc['ownerId'];
      if (ownerId == null || (ownerId is String && ownerId.isEmpty)) {
        print('❌ ร้านไม่มี ownerId');
        return null;
      }
      // 2. ดึง user จาก users collection
      final userDoc = await _usersCollection.doc(ownerId).get();
      if (!userDoc.exists) {
        print('❌ ไม่พบ user ownerId: $ownerId');
        return null;
      }
      return UserModel.fromFirestore(userDoc);
    } catch (e) {
      print('❌ Error getOwnerByRestaurantId: $e');
      return null;
    }
  }

  /// ค้นหาผู้ใช้ (ร้านค้า) โดยใช้ค่าในฟิลด์ restaurants
  ///
  /// restaurantId: ค่าที่เก็บในฟิลด์ restaurants ของ user (อาจเป็น string หรือ array)
  ///
  /// ถ้า restaurants เป็น array ให้เปลี่ยน isEqualTo เป็น arrayContains
  Future<UserModel?> getUserByRestaurantField(String restaurantId) async {
    try {
      final querySnapshot = await _usersCollection
          .where(
            'restaurants',
            isEqualTo: restaurantId,
          ) // ถ้า restaurants เป็น array ให้ใช้ arrayContains
          .limit(1)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        return UserModel.fromFirestore(querySnapshot.docs.first);
      }
      return null;
    } catch (e) {
      print('❌ Error searching restaurant field: $e');
      return null;
    }
  }
  // ═══════════════════════════════════════════════════════════
  // INSTANCES
  // ═══════════════════════════════════════════════════════════

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Collection Reference
  CollectionReference get _usersCollection => _firestore.collection('users');

  // ═══════════════════════════════════════════════════════════
  // CREATE - สร้างผู้ใช้ใหม่
  // ═══════════════════════════════════════════════════════════
  Future<void> createUser({
    required String uid,
    required String email,
    required String name,
    required String phone,
    String? profileImageUrl,
    required String userType,
  }) async {
    try {
      final user = UserModel(
        userId: uid,
        email: email,
        name: name,
        phone: phone,
        profileImageUrl: profileImageUrl,
        userType: userType,
        role: 'user', // กำหนดเป็น user โดยเริ่มต้น
        status: userType == 'restaurant' ? 'pending' : 'active',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        isActive: true,
      );
      await _usersCollection.doc(uid).set(user.toFirestore());
      print('✅ User created successfully: $uid');
    } catch (e) {
      print('❌ Error creating user: $e');
      throw e;
    }
  }

  // ═══════════════════════════════════════════════════════════
  // READ - อ่านข้อมูลผู้ใช้
  // ═══════════════════════════════════════════════════════════

  /// ดึงข้อมูลผู้ใช้ปัจจุบันที่ล็อกอินอยู่
  ///
  /// Returns: UserModel? (null ถ้าไม่ได้ login หรือไม่มีข้อมูล)
  ///
  /// Example:
  /// ```dart
  /// final user = await userService.getCurrentUser();
  /// if (user != null) {
  ///   print('ชื่อ: ${user.name}');
  /// }
  /// ```
  Future<UserModel?> getCurrentUser() async {
    try {
      final currentUser = _auth.currentUser;

      if (currentUser == null) {
        print('⚠️ No user logged in');
        return null;
      }

      final doc = await _usersCollection.doc(currentUser.uid).get();

      if (!doc.exists) {
        print('⚠️ User document not found: ${currentUser.uid}');
        return null;
      }

      return UserModel.fromFirestore(doc);
    } on FirebaseException catch (e) {
      print('❌ Firebase Error getting current user: ${e.code}');
      return null;
    } catch (e) {
      print('❌ Error getting current user: $e');
      return null;
    }
  }

  /// ดึงข้อมูลผู้ใช้จาก User ID
  ///
  /// ใช้สำหรับดูข้อมูลผู้ใช้คนอื่น (เช่น ในรีวิว, ออเดอร์)
  ///
  /// Example:
  /// ```dart
  /// final reviewer = await userService.getUserById('abc123');
  /// Text('รีวิวโดย: ${reviewer?.name}');
  /// ```
  Future<UserModel?> getUserById(String userId) async {
    try {
      final doc = await _usersCollection.doc(userId).get();

      if (!doc.exists) {
        print('⚠️ User not found: $userId');
        return null;
      }

      return UserModel.fromFirestore(doc);
    } on FirebaseException catch (e) {
      print('❌ Firebase Error getting user: ${e.code}');
      return null;
    } catch (e) {
      print('❌ Error getting user: $e');
      return null;
    }
  }

  /// ดูข้อมูลผู้ใช้ปัจจุบันแบบ Real-time (Stream)
  ///
  /// ใช้กับ StreamBuilder สำหรับอัพเดทหน้าจออัตโนมัติ
  ///
  /// Example:
  /// ```dart
  /// StreamBuilder<UserModel?>(
  ///   stream: userService.watchCurrentUser(),
  ///   builder: (context, snapshot) {
  ///     final user = snapshot.data;
  ///     return Text(user?.name ?? 'กำลังโหลด...');
  ///   },
  /// )
  /// ```
  Stream<UserModel?> watchCurrentUser() {
    final currentUser = _auth.currentUser;

    if (currentUser == null) {
      return Stream.value(null);
    }

    return _usersCollection.doc(currentUser.uid).snapshots().map((doc) {
      if (!doc.exists) return null;
      return UserModel.fromFirestore(doc);
    });
  }

  /// ดึงรายชื่อผู้ใช้ทั้งหมด (สำหรับ Admin)
  ///
  /// Example:
  /// ```dart
  /// final users = await userService.getAllUsers();
  /// ```
  Future<List<UserModel>> getAllUsers() async {
    try {
      final querySnapshot = await _usersCollection
          .where('isActive', isEqualTo: true)
          .get();

      return querySnapshot.docs
          .map((doc) => UserModel.fromFirestore(doc))
          .toList();
    } catch (e) {
      print('❌ Error getting all users: $e');
      return [];
    }
  }

  /// ดึงผู้ใช้ตามประเภท (user หรือ restaurant)
  ///
  /// Example:
  /// ```dart
  /// final restaurants = await userService.getUsersByType('restaurant');
  /// ```
  Future<List<UserModel>> getUsersByType(String userType) async {
    try {
      final querySnapshot = await _usersCollection
          .where('userType', isEqualTo: userType)
          .where('isActive', isEqualTo: true)
          .get();

      return querySnapshot.docs
          .map((doc) => UserModel.fromFirestore(doc))
          .toList();
    } catch (e) {
      print('❌ Error getting users by type: $e');
      return [];
    }
  }

  // ═══════════════════════════════════════════════════════════
  // UPDATE - แก้ไขข้อมูลผู้ใช้
  // ═══════════════════════════════════════════════════════════

  /// อัพเดทข้อมูลผู้ใช้ปัจจุบัน
  ///
  /// Parameters ที่ส่งมาเป็น null จะไม่ถูกอัพเดท
  ///
  /// Example:
  /// ```dart
  /// // อัพเดทเฉพาะชื่อ
  /// await userService.updateUser(name: 'ชื่อใหม่');
  ///
  /// // อัพเดทหลายฟิลด์
  /// await userService.updateUser(
  ///   name: 'ชื่อใหม่',
  ///   phone: '0898765432',
  /// );
  /// ```
  Future<void> updateUser({
    String? name,
    String? phone,
    String? profileImageUrl,
  }) async {
    try {
      final currentUser = _auth.currentUser;

      if (currentUser == null) {
        throw Exception('ไม่พบผู้ใช้ที่ล็อกอินอยู่');
      }

      final updates = <String, dynamic>{
        'updatedAt': FieldValue.serverTimestamp(),
      };

      // เพิ่มเฉพาะฟิลด์ที่ไม่ใช่ null
      if (name != null) updates['name'] = name;
      if (phone != null) updates['phone'] = phone;
      if (profileImageUrl != null) updates['profileImageUrl'] = profileImageUrl;

      // ถ้าไม่มีอะไรอัพเดท
      if (updates.length == 1) {
        print('⚠️ No fields to update');
        return;
      }

      await _usersCollection.doc(currentUser.uid).update(updates);

      print('✅ User updated successfully');
    } on FirebaseException catch (e) {
      print('❌ Firebase Error updating user: ${e.code}');
      throw Exception('ไม่สามารถอัพเดทข้อมูลได้: ${e.message}');
    } catch (e) {
      print('❌ Error updating user: $e');
      rethrow;
    }
  }

  /// อัพเดทข้อมูลผู้ใช้ด้วย User ID (สำหรับ Admin)
  Future<void> updateUserById(
    String userId, {
    String? name,
    String? phone,
    String? profileImageUrl,
    bool? isActive,
  }) async {
    try {
      final updates = <String, dynamic>{
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (name != null) updates['name'] = name;
      if (phone != null) updates['phone'] = phone;
      if (profileImageUrl != null) updates['profileImageUrl'] = profileImageUrl;
      if (isActive != null) updates['isActive'] = isActive;

      if (updates.length == 1) {
        print('⚠️ No fields to update');
        return;
      }

      await _usersCollection.doc(userId).update(updates);

      print('✅ User updated successfully: $userId');
    } catch (e) {
      print('❌ Error updating user: $e');
      rethrow;
    }
  }

  /// อนุมัติร้านค้า (Admin)
  Future<void> approveRestaurant(String userId) async {
    try {
      // 1. อัปเดตสถานะในคอลเลกชัน users
      await _firestore.collection('users').doc(userId).update({
        'status': 'active',
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // 2. อัปเดตสถานะในคอลเลกชัน restaurants (ถ้ามี)
      await _firestore.collection('restaurants').doc(userId).update({
        'status': 'active',
        'isActive': true,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      print('✅ Approved restaurant: $userId');
    } catch (e) {
      print('❌ Error approving restaurant: $e');
      throw Exception('ไม่สามารถอนุมัติร้านค้าได้');
    }
  }

  // ═══════════════════════════════════════════════════════════
  // DELETE - ลบ/ปิดการใช้งาน
  // ═══════════════════════════════════════════════════════════

  /// ปิดการใช้งานผู้ใช้ (Soft Delete)
  ///
  /// ไม่ลบข้อมูลจริง แต่ตั้ง isActive = false
  /// ข้อมูลยังอยู่ สามารถกู้คืนได้
  ///
  /// Example:
  /// ```dart
  /// await userService.deactivateUser(userId);
  /// ```
  Future<void> deactivateUser(String userId) async {
    try {
      await _usersCollection.doc(userId).update({
        'isActive': false,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      print('✅ User deactivated: $userId');
    } catch (e) {
      print('❌ Error deactivating user: $e');
      throw Exception('ไม่สามารถปิดการใช้งานได้');
    }
  }

  /// เปิดการใช้งานผู้ใช้อีกครั้ง
  ///
  /// Example:
  /// ```dart
  /// await userService.activateUser(userId);
  /// ```
  Future<void> activateUser(String userId) async {
    try {
      await _usersCollection.doc(userId).update({
        'isActive': true,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      print('✅ User activated: $userId');
    } catch (e) {
      print('❌ Error activating user: $e');
      throw Exception('ไม่สามารถเปิดการใช้งานได้');
    }
  }

  Future<void> deleteUserPermanently(String userId) async {
    try {
      await _usersCollection.doc(userId).delete();
      print('✅ User deleted permanently: $userId');
    } catch (e) {
      print('❌ Error deleting user: $e');
      throw Exception('ไม่สามารถลบผู้ใช้ได้');
    }
  }

  // ═══════════════════════════════════════════════════════════
  // HELPER METHODS - เมธอดช่วยเหลือ
  // ═══════════════════════════════════════════════════════════

  /// เช็คว่ามีผู้ใช้ล็อกอินอยู่หรือไม่
  bool isUserLoggedIn() {
    return _auth.currentUser != null;
  }

  /// ดึง User ID ของผู้ใช้ปัจจุบัน
  String? getCurrentUserId() {
    return _auth.currentUser?.uid;
  }

  /// เช็คว่าผู้ใช้ปัจจุบันเป็นลูกค้าหรือไม่
  Future<bool> isCurrentUserCustomer() async {
    final user = await getCurrentUser();
    return user?.isCustomer ?? false;
  }

  /// เช็คว่าผู้ใช้ปัจจุบันเป็นร้านอาหารหรือไม่
  Future<bool> isCurrentUserRestaurant() async {
    final user = await getCurrentUser();
    return user?.isRestaurant ?? false;
  }

  /// เช็คว่าผู้ใช้มีการใช้งานอยู่หรือไม่
  Future<bool> isUserActive(String userId) async {
    final user = await getUserById(userId);
    return user?.isActive ?? false;
  }

  /// นับจำนวนผู้ใช้ทั้งหมด
  Future<int> getTotalUsersCount() async {
    try {
      final snapshot = await _usersCollection.count().get();
      return snapshot.count ?? 0;
    } catch (e) {
      print('❌ Error counting users: $e');
      return 0;
    }
  }

  /// นับจำนวนผู้ใช้ตามประเภท
  Future<int> getUsersCountByType(String userType) async {
    try {
      final snapshot = await _usersCollection
          .where('userType', isEqualTo: userType)
          .count()
          .get();
      return snapshot.count ?? 0;
    } catch (e) {
      print('❌ Error counting users by type: $e');
      return 0;
    }
  }

  // ใน user_service.dart
  Future<void> updateFCMToken(String userId, String? token) async {
    try {
      await _usersCollection.doc(userId).update({
        'fcmToken': token, // ถ้าส่ง null มา ฟิลด์นี้จะกลายเป็น null หรือลบออก
        'updatedAt': FieldValue.serverTimestamp(),
      });
      print('✅ FCM Token updated: $token');
    } catch (e) {
      print('❌ Error updating FCM Token: $e');
    }
  }
}
