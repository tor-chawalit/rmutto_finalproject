import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'dart:async';
import '../constants/colors.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  // SingleTickerProviderStateMixin ใช้สำหรับทำ Animation
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();

    // สร้าง Animation Controller
    // ระยะเวลา 1.5 วินาที
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    // สร้าง Fade Animation
    // เริ่มจาก 0.0 (โปร่งใส) → 1.0 (ทึบ)
    // ใช้ Curve easeIn (ค่อยๆ เข้า)
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeIn),
    );

    // สร้าง Scale Animation
    // เริ่มจาก 0.5 (เล็ก) → 1.0 (ขนาดปกติ)
    // ใช้ Curve easeOutBack (กระดอนเล็กน้อย)
    _scaleAnimation = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOutBack),
    );

    // เริ่มการ Animate
    _animationController.forward();

    // ตั้งเวลา 3 วินาที แล้วไปหน้า Login
    Timer(const Duration(seconds: 3), () {
      if (mounted) {
        // Navigate ไปหน้า Login
        Navigator.pushReplacementNamed(context, '/login');
      }
    });
  }

  @override
  void dispose() {
    // ทำลาย Animation Controller เมื่อไม่ใช้งานแล้ว
    // เพื่อป้องกัน Memory Leak
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // พื้นหลังไล่สีส้ม-เหลือง
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.primaryGradient),
        child: Center(
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: ScaleTransition(
              scale: _scaleAnimation,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // โลโก้แบบไอคอนซ้อนกัน 3 ชั้น (เบอร์เกอร์ + พิซซ่า + ก้วยเตี๋ยว)
                  // แสดงความหลากหลายของอาหารในโรงอาหาร
                  Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle, // เปลี่ยนเป็นวงกลม
                      // เงาใต้โลโก้
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.2),
                          blurRadius: 20,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: const [
                        // ไอคอนหลัก - เบอร์เกอร์ตรงกลาง (สีแดง)
                        Icon(
                          Icons.fastfood,
                          size: 50,
                          color: AppColors.primary,
                        ),
                        // ไอคอนรอง - พิซซ่าบนขวา (สีส้มแดง)
                        Positioned(
                          top: 15,
                          right: 15,
                          child: Icon(
                            Icons.local_pizza,
                            size: 25,
                            color: AppColors.secondary,
                          ),
                        ),
                        // ไอคอนรอง - ก้วยเตี๋ยวล่างซ้าย (สีเหลืองทอง)
                        Positioned(
                          bottom: 15,
                          left: 15,
                          child: Icon(
                            Icons.ramen_dining,
                            size: 25,
                            color: AppColors.accent,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 30),
                  const Text(
                    'Food Ordering',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      fontFamily: 'Prompt',
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'แอปพลิเคชันสั่งอาหารออนไลน์',
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.white,
                      fontFamily: 'Prompt',
                      fontWeight: FontWeight.w300,
                    ),
                  ),
                  const SizedBox(height: 50),
                  const SizedBox(
                    width: 40,
                    height: 40,
                    child: CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      strokeWidth: 3,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
