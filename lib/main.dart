import 'package:final_project_69/firebase_options.dart';
import 'package:final_project_69/screens/user/test.dart';
import 'package:final_project_69/services/local_notification_service.dart';
import 'package:final_project_69/services/notification_service.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'config/theme.dart';
import 'screens/splash_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/user/home_screen.dart';
import 'screens/user/cart_screen.dart';
import 'screens/user/orders_screen.dart';
import 'screens/user/profile_screen.dart';
import 'screens/restaurant/restaurant_dashboard_screen.dart';

// ⚠️ ต้องเป็น top-level function เท่านั้น ห้ามอยู่ใน class
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  print('📩 Background message received: ${message.notification?.title}');
  print('📩 Background data: ${message.data}');

  // สำหรับ message ที่มี notification payload → Android แสดงเองอัตโนมัติ
  // ไม่ต้อง show เอง (plugin ที่สร้างใหม่โดยไม่ initialize จะ fail)
  // แต่ถ้าเป็น data-only message ให้แสดงเอง
  if (message.notification == null && message.data.isNotEmpty) {
    final FlutterLocalNotificationsPlugin plugin =
        FlutterLocalNotificationsPlugin();
    const InitializationSettings initSettings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    );
    await plugin.initialize(settings: initSettings);

    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
          'final_project_channel',
          'Final Project Notifications',
          importance: Importance.max,
          priority: Priority.high,
        );
    const NotificationDetails details = NotificationDetails(
      android: androidDetails,
    );
    await plugin.show(
      id: message.hashCode,
      title: message.data['title'] ?? 'แจ้งเตือนใหม่',
      body: message.data['body'] ?? '',
      notificationDetails: details,
    );
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // ✅ ลงทะเบียน background handler ก่อน runApp
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  LocalNotificationService.initialize();
  await NotificationService().initNotification();

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.white,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );

  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  runApp(const FoodOrderingApp());
}

class FoodOrderingApp extends StatefulWidget {
  const FoodOrderingApp({super.key});

  @override
  State<FoodOrderingApp> createState() => _FoodOrderingAppState();
}

class _FoodOrderingAppState extends State<FoodOrderingApp> {
  // เก็บ navigator key เพื่อ navigate จากนอก context
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  void _handleNotificationClick(RemoteMessage? message) {
    if (message == null) return;
    print("📲 Notification clicked: ${message.notification?.title}");

    if (message.data['type'] == 'order') {
      final userType = message.data['userType'] ?? 'customer';
      if (userType == 'restaurant') {
        _navigatorKey.currentState?.pushNamed('/restaurant-dashboard');
      } else {
        _navigatorKey.currentState?.pushNamed('/orders');
      }
    }
  }

  @override
  void initState() {
    super.initState();

    // --- กรณีที่ 1: แอปถูกปิดสนิท (Terminated) ---
    FirebaseMessaging.instance.getInitialMessage().then((message) {
      if (message != null) _handleNotificationClick(message);
    });

    // --- กรณีที่ 2: แอปอยู่เบื้องหลัง (Background) กดแจ้งเตือน ---
    FirebaseMessaging.onMessageOpenedApp.listen(_handleNotificationClick);

    // --- กรณีที่ 3: แอปเปิดอยู่ (Foreground) ---
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      print("📩 Foreground message: ${message.notification?.title}");
      if (message.notification != null) {
        LocalNotificationService.display(message);
      }
    });
  }

  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Application Food Ordering',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      navigatorKey: _navigatorKey,
      home: const SplashScreen(),
      routes: {
        '/splash': (context) => const SplashScreen(),
        '/login': (context) => const LoginScreen(),
        '/register': (context) => const RegisterScreen(),
        '/home': (context) => const HomeScreen(),
        '/test': (context) => const ThaiQRPage(),
        '/cart': (context) => const CartScreen(),
        '/orders': (context) => const OrdersScreen(),
        '/profile': (context) => const ProfileScreen(),
        '/restaurant-dashboard': (context) => const RestaurantDashboardScreen(),
      },
    );
  }
}
