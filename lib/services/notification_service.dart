import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'user_service.dart';
import 'package:http/http.dart' as http;
import 'package:googleapis_auth/auth_io.dart' as auth;

class NotificationService {
  // สร้าง Singleton (เพื่อให้เรียกใช้จากที่ไหนก็ได้โดยใช้ Instance เดียวกัน)
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FirebaseMessaging _fcm = FirebaseMessaging.instance;
  final UserService _userService = UserService();

  /// บันทึก token พร้อม retry สูงสุด 3 ครั้ง กรณี FCM Service ยังไม่พร้อม
  Future<void> saveTokenToDatabase({int retryCount = 3}) async {
    String? uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    for (int attempt = 1; attempt <= retryCount; attempt++) {
      try {
        // getToken() อาจ throw ถ้า Google Play Services ยังไม่พร้อม
        String? token = await _fcm.getToken();

        if (token == null) {
          print("⚠️ FCM token เป็น null (attempt $attempt)");
          if (attempt < retryCount) {
            await Future.delayed(Duration(seconds: attempt * 3));
          }
          continue;
        }

        // 1. บันทึก token ลง users collection
        await _userService.updateFCMToken(uid, token);
        print("✅ Token Saved for user");

        // 2. ถ้าเป็น restaurant owner ให้บันทึกลง restaurants collection ด้วย
        //    เพราะ order_confirmation_screen อ่าน fcmToken จาก restaurants collection
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .get();

        if (userDoc.exists) {
          final userType = userDoc.data()?['userType'];
          if (userType == 'restaurant') {
            final restaurantQuery = await FirebaseFirestore.instance
                .collection('restaurants')
                .where('ownerId', isEqualTo: uid)
                .limit(1)
                .get();

            if (restaurantQuery.docs.isNotEmpty) {
              final restaurantDocId = restaurantQuery.docs.first.id;
              await restaurantQuery.docs.first.reference.update({
                'fcmToken': token,
                'updatedAt': FieldValue.serverTimestamp(),
              });
              print("✅ Token Saved for restaurant (docId: $restaurantDocId)");
            } else {
              print(
                "⚠️ ไม่พบ restaurant document ที่ ownerId=$uid (ตรวจสอบ field name ใน Firestore)",
              );
            }
          }
        }

        return; // สำเร็จแล้วออกจาก loop
      } catch (e) {
        print("⚠️ Error saving token (attempt $attempt/$retryCount): $e");
        if (attempt < retryCount) {
          await Future.delayed(Duration(seconds: attempt * 3));
        } else {
          print("❌ หยุด retry แล้ว token จะถูกบันทึกตอน onTokenRefresh แทน");
        }
      }
    }
  }

  Future<void> initNotification() async {
    // ขออนุญาต
    NotificationSettings settings = await _fcm.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      print('User granted permission');

      // พยายาม save token ตอนนี้เลย (มี retry อยู่แล้ว)
      await saveTokenToDatabase();

      // ดัก token ที่ refresh ในอนาคต (เช่น หลัง uninstall-reinstall)
      // หรือกรณีที่ getToken() fail ตอนแรก แล้ว FCM พร้อมในภายหลัง
      _fcm.onTokenRefresh.listen((newToken) async {
        print("🔄 FCM Token refreshed");
        final uid = FirebaseAuth.instance.currentUser?.uid;
        if (uid == null) return;

        try {
          await _userService.updateFCMToken(uid, newToken);

          final userDoc = await FirebaseFirestore.instance
              .collection('users')
              .doc(uid)
              .get();

          if (userDoc.exists && userDoc.data()?['userType'] == 'restaurant') {
            final restaurantQuery = await FirebaseFirestore.instance
                .collection('restaurants')
                .where('ownerId', isEqualTo: uid)
                .limit(1)
                .get();

            if (restaurantQuery.docs.isNotEmpty) {
              await restaurantQuery.docs.first.reference.update({
                'fcmToken': newToken,
                'updatedAt': FieldValue.serverTimestamp(),
              });
              print("✅ Refreshed token saved for restaurant");
            }
          }
        } catch (e) {
          print("❌ Error saving refreshed token: $e");
        }
      });
    }
  }

  /// ส่งแจ้งเตือนไปหา user โดยดึง fcmToken จาก Firestore อัตโนมัติ
  Future<void> sendNotificationToUser({
    required String userId,
    required String title,
    required String body,
    String? orderId,
  }) async {
    try {
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .get();

      if (!userDoc.exists) return;

      final fcmToken = userDoc.data()?['fcmToken'];
      if (fcmToken == null || (fcmToken as String).isEmpty) {
        print("⚠️ ไม่พบ fcmToken สำหรับ user: $userId");
        return;
      }

      await sendPushNotification(
        targetToken: fcmToken,
        title: title,
        body: body,
        orderId: orderId,
        userType: 'customer', // ระบุว่าเป็นส่งหาลูกค้า
      );
    } catch (e) {
      print("❌ Error sendNotificationToUser: $e");
    }
  }

  /// ส่งแจ้งเตือนไปหา restaurant owner โดยดึง fcmToken จาก restaurants collection
  Future<void> sendNotificationToRestaurant({
    required String restaurantId,
    required String title,
    required String body,
    String? orderId,
  }) async {
    try {
      print("🔔 sendNotificationToRestaurant: restaurantId=$restaurantId");

      final restaurantDoc = await FirebaseFirestore.instance
          .collection('restaurants')
          .doc(restaurantId)
          .get();

      if (!restaurantDoc.exists) {
        print("❌ ไม่พบเอกสารร้านค้าใน Firestore: restaurants/$restaurantId");
        return;
      }

      final fcmToken = restaurantDoc.data()?['fcmToken'];
      print(
        "🔑 Restaurant fcmToken: ${fcmToken != null ? '${(fcmToken as String).substring(0, 20)}...' : 'NULL'}",
      );

      if (fcmToken == null || (fcmToken as String).isEmpty) {
        print(
          "⚠️ ไม่พบ fcmToken สำหรับร้าน: $restaurantId → ลองบันทึก token ใหม่",
        );
        return;
      }

      await sendPushNotification(
        targetToken: fcmToken,
        title: title,
        body: body,
        orderId: orderId,
        userType: 'restaurant', // ระบุว่าเป็นส่งหาร้านค้า
      );
    } catch (e) {
      print("❌ Error sendNotificationToRestaurant: $e");
    }
  }

  Future<void> sendPushNotification({
    required String targetToken,
    required String title,
    required String body,
    String? orderId,
    String userType = 'customer', // 'customer' หรือ 'restaurant'
  }) async {
    // 1. นำข้อมูลจากไฟล์ JSON ของคุณมาใส่ตรงนี้
    final serviceAccountCredentials = auth.ServiceAccountCredentials.fromJson({
      "type": "service_account",
      "private_key":
          "-----BEGIN PRIVATE KEY-----\nMIIEvQIBADANBgkqhkiG9w0BAQEFAASCBKcwggSjAgEAAoIBAQDKEg3O/O7I+dkd\ndCRwpYLMK/8RK+UZAepNckzJout+IL87jW+uAl1lzA5taaJi0RndOHy/3PbzdzGN\n32WqZINmiet+mHdXG4JOYQ8TmYe+nmXK8W4OHOtzvZQCJd0bW6PonhA0l44hfpXO\nHSwWVFKKUaHc2PR8yAScTjZ0eulrjwLYJHtnbECy7oyXl112nzKF5a0BQf6glEBc\nV95hdRigQE0S2lxZUc4MYGsqaoX1rVz/BGWm9esyFly7pTG0V7ciZD1771LQ7Y7O\n4+hGrJ/LiFQqUxhMiAe6pLipdxEb88HRshqCqiS8MxmgFty9lDdXS+gERuO/Eg8N\n/lcrClKPAgMBAAECggEAMzl3aajhyW3Y1agbErlKWoKussYrWfcL090tTRIxW3Rm\nteyJSpXL4mHjqGXWZfF2+ob2zNZxfc+R7tKaXaMEUmqVGa8B1cGh+0eMgF3ztOVH\njbY9PXOkVl9RFWhO0EAfYXksR4DB5YjG5gysH+75S5odC7St6bH0xUDoegesg3i2\nNyYbvmwbZhUeQ/oD9JSyBov/pbBb1fT4sc/fYtqtsExEOBNs+rpKJs/eWgzJ7yUn\nrrEb756NEh3VQbxzjH7C2f4HzbCAVJnf/UCPak+Xua73UAqs25qqWtyNX5djXUpW\nwG9IbkoXIiI0VbmrcHIh75nmIv4WOl+J+xuzO3fSWQKBgQD3oSMn3RXFMsKT9PJz\nyLhIC0JBjSchVmcmsWp8HYUCeQijNU+cyTgftoz11CIgpBQ99lriS3Wr9DQvxFba\nsNlGAFp6DwD/d0/g6xzLZF/tYFHw694zBOdXOhdMpog7zjJE1YJW8yYxc0wMpIj9\nu+aGQ1DZgPN02NzJLwX6pA522QKBgQDQ5qwZlgkhl9EdDav+jqZhePdR0Ui0zhbW\n40MaF9X5naUrHqyb602OyojeKLk02arUOYkXHL9URcwuWBZ0RsXxWUA+32C1GqqX\nOofTKS58mxP6pYFqx8kIAKxcIU7dHwJOYjPNnSzh0KbpHHfTZtStvv55TszkeMKt\nYy2McIBDpwKBgQCqM3oLaz0MZmAw+9otVNe8xOhMT+2GT3HkuWrcVhnW4kPakcjf\nlbpaqclnKeAvGTfEgvBiu8TsZJP+BPBBre4Y3CNT474m2OXxTQhkj+ATMvH/Ks91\nt7geTxI2n/vhR09r2miUxNkKghnSUsDJzX2b6ObIKIatWGUgbo6ogFxkuQKBgHQ+\nJ74FEweyZxZ3qSF5V3Qdz+GjR4X0uBjTVV+Lq/G+m04nP31zrjCq2wZkOssB5GE7\suE9ienm/Ps84SHK0BLAy1MxEas1L3//fd0uqUOFN9Tdi+pTSbY+SarqjevVeX8M\nfi8IKxVs+bP1t2fXbLlR8mCmTLVFzW6WJZ5ka7s5AoGAdDoEzA26Ho00y9IhWIOc\nyPG7qvh5JrGOt5LeQoyRrJCekx2+fWrLIo2aLdTV0UtbURLEWPnSP4Q5YdRSpDy2\nmTl297Fdv6owYGoG0kPJJV18k/gR59RjKWYxYBvdnTeuw6B0A1JR/9NIWRMhRi69\nELn17FiABUxDZo66EIyF3Cw=\n-----END PRIVATE KEY-----\n",
      "client_email":
          "firebase-adminsdk-fbsvc@food-ordering-ff9b6.iam.gserviceaccount.com",
      "client_id": "103388264255216434127",
      "project_id": "food-ordering-ff9b6",
    });

    final scopes = ['https://www.googleapis.com/auth/firebase.messaging'];

    try {
      // 2. ขอ Access Token อัตโนมัติ (OAuth2)
      final client = await auth.clientViaServiceAccount(
        serviceAccountCredentials,
        scopes,
      );

      // 3. ยิง API V1 (URL จะใช้ project_id ของคุณ)
      final url = Uri.parse(
        'https://fcm.googleapis.com/v1/projects/food-ordering-ff9b6/messages:send',
      );

      final response = await client.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'message': {
            'token': targetToken,
            'notification': {'title': title, 'body': body},
            'data': {
              'type': 'order',
              'orderId': orderId ?? '',
              'userType': userType, // บอกว่าต้อง route ไปหน้าไหน
              'click_action': 'FLUTTER_NOTIFICATION_CLICK',
            },
            'android': {
              'priority': 'high',
              'notification': {
                'channel_id':
                    'final_project_channel', // ต้องตรงกับที่สร้างไว้ใน LocalNotificationService
                'click_action': 'FLUTTER_NOTIFICATION_CLICK',
              },
            },
          },
        }),
      );

      if (response.statusCode == 200) {
        print("✅ แจ้งเตือนส่งสำเร็จ!");
      } else {
        print("❌ แจ้งเตือนส่งไม่สำเร็จ: ${response.body}");
      }

      client.close();
    } catch (e) {
      print("❌ เกิดข้อผิดพลาดในการส่ง: $e");
    }
  }
}
