import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

class LocalNotificationService {
  static final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  static void initialize() {
    const InitializationSettings initializationSettings =
        InitializationSettings(
          android: AndroidInitializationSettings("@mipmap/ic_launcher"),
        );

    // ✅ ใช้ 'settings:' ตามที่คุณแก้ไขแล้วหายแดง
    _notificationsPlugin.initialize(settings: initializationSettings);

    // 🚩 หัวใจสำคัญ: ต้องสร้าง Channel เพื่อให้ Android ยอมโชว์ Notification
    _notificationsPlugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(
          const AndroidNotificationChannel(
            "final_project_channel", // ID ต้องตรงกับใน display()
            "Final Project Notifications",
            importance: Importance.max,
            playSound: true,
            enableVibration: true,
          ),
        );
  }

  static void display(RemoteMessage message) async {
    try {
      final id = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      const NotificationDetails notificationDetails = NotificationDetails(
        android: AndroidNotificationDetails(
          "final_project_channel",
          "Final Project Notifications",
          importance: Importance.max,
          priority: Priority.high,
          playSound: true,
          enableVibration: true,
        ),
      );
      await _notificationsPlugin.show(
        id: id,
        title: message.notification?.title ?? "No Title",
        body: message.notification?.body ?? "No Body",
        notificationDetails: notificationDetails,
        payload: message.data['orderId'],
      );
    } catch (e) {
      debugPrint("Error displaying notification: $e");
    }
  }
}
