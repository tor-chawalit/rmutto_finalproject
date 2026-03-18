import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:final_project_69/screens/admin/admin_dashboard.dart';
import 'package:final_project_69/screens/restaurant/restaurant_dashboard_screen.dart';
import 'package:final_project_69/services/notification_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import '../../constants/colors.dart';
import '../../services/user_service.dart';
import '../../models/user_model.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  bool _isLoading = false;
  bool _obscurePassword = true;

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final UserService _userService = UserService();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    // Validate Form
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final email = _emailController.text.trim();
      final password = _passwordController.text;

      // 1. ลงชื่อเข้าใช้
      final UserCredential userCredential = await _auth
          .signInWithEmailAndPassword(email: email, password: password);

      // 2. ดึงข้อมูล User จาก Firestore (ผ่าน Service ที่คุณมี)
      final userModel = await _userService.getUserById(
        userCredential.user!.uid,
      );

      if (userModel != null) {
        // --- เช็คสถานะการใช้งาน (Status Guard) ---
        if (userModel.status == 'pending') {
          await _auth.signOut();
          setState(() {
            _isLoading = false;
          });
          _showPendingDialog();
          return;
        }
        if (userModel.status == 'rejected') {
          await _auth.signOut();
          setState(() {
            _isLoading = false;
          });
          _showErrorMessage('บัญชีของคุณถูกปฏิเสธ กรุณาติดต่อแอดมิน');
          return;
        }
        if (userModel.status == 'suspended') {
          await _auth.signOut();
          setState(() {
            _isLoading = false;
          });
          _showErrorMessage('บัญชีของคุณถูกระงับการใช้งาน');
          return;
        }

        setState(() {
          _isLoading = false;
        });

        // --- แยกหน้าตาม Role และ userType (Routing Logic) ---
        if (userModel.role == 'admin') {
          // ไปหน้า Admin Dashboard
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => const AdminDashboardScreen(),
            ),
          );
        } else if (userModel.userType == 'restaurant') {
          // ไปหน้า Restaurant Dashboard
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => const RestaurantDashboardScreen(),
            ),
          );
        } else {
          // ไปหน้า Home สำหรับ user
          Navigator.pushReplacementNamed(context, '/home');
        }
        // บันทึก FCM token แบบ fire-and-forget เพื่อไม่ให้ block navigation
        NotificationService().saveTokenToDatabase();
      } else {
        setState(() {
          _isLoading = false;
        });
        _showErrorMessage('ไม่พบข้อมูลผู้ใช้ในระบบ');
      }
    } on FirebaseAuthException catch (e) {
      // จัดการ Error จาก Firebase Auth
      String errorMessage = 'เกิดข้อผิดพลาด กรุณาลองใหม่อีกครั้ง';

      if (e.code == 'user-not-found') {
        errorMessage = 'ไม่พบอีเมลนี้ในระบบ';
      } else if (e.code == 'wrong-password') {
        errorMessage = 'รหัสผ่านไม่ถูกต้อง';
      } else if (e.code == 'invalid-email') {
        errorMessage = 'รูปแบบอีเมลไม่ถูกต้อง';
      } else if (e.code == 'user-disabled') {
        errorMessage = 'บัญชีนี้ถูกระงับการใช้งาน';
      } else if (e.code == 'invalid-credential') {
        errorMessage = 'อีเมลหรือรหัสผ่านไม่ถูกต้อง';
      }

      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        _showErrorMessage(errorMessage);
      }
    } catch (e) {
      // จัดการ Error อื่นๆ
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        _showErrorMessage('เกิดข้อผิดพลาด: ${e.toString()}');
      }
    }
  }

  void _showPendingDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(
              Icons.hourglass_top_rounded,
              color: Colors.orange.shade600,
              size: 28,
            ),
            const SizedBox(width: 10),
            const Text(
              'อยู่ระหว่างการอนุมัติ',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.orange.shade200),
              ),
              child: Text(
                'ร้านค้าของคุณกำลังรอการอนุมัติจากแอดมิน',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.orange.shade900,
                  height: 1.6,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'หากมีข้อสงสัยกรุณาติดต่อแอดมิน',
              style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'รับทราบ',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showErrorMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.error,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Background สีขาว
      backgroundColor: AppColors.background,

      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildLogoSection(),

                  const SizedBox(height: 48),
                  _buildEmailField(),

                  const SizedBox(height: 16),
                  _buildPasswordField(),

                  const SizedBox(height: 24),
                  _buildLoginButton(),

                  const SizedBox(height: 16),
                  _buildDivider(),

                  const SizedBox(height: 16),
                  _buildRegisterLink(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLogoSection() {
    return Column(
      children: [
        // Logo Icon (ซ้อนกัน 3 ชั้น - เหมือน Splash)
        Stack(
          alignment: Alignment.center,
          children: [
            Icon(Icons.fastfood, size: 80, color: AppColors.primary),
            Positioned(
              top: 0,
              right: 0,
              child: Icon(
                Icons.local_pizza,
                size: 40,
                color: AppColors.secondary,
              ),
            ),
            Positioned(
              bottom: 0,
              left: 0,
              child: Icon(
                Icons.ramen_dining,
                size: 40,
                color: AppColors.accent,
              ),
            ),
          ],
        ),

        const SizedBox(height: 16),

        // App Title
        Text(
          'Food Ordering',
          style: TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.bold,
            color: AppColors.primary,
          ),
        ),

        const SizedBox(height: 8),

        Text(
          'สั่งอาหารออนไลน์ในมหาวิทยาลัย',
          style: TextStyle(fontSize: 16, color: AppColors.textSecondary),
        ),
      ],
    );
  }

  Widget _buildEmailField() {
    return TextFormField(
      controller: _emailController,
      keyboardType: TextInputType.emailAddress,
      textInputAction: TextInputAction.next,
      decoration: InputDecoration(
        labelText: 'อีเมล',
        hintText: 'example@university.ac.th',
        prefixIcon: Icon(Icons.email_outlined, color: AppColors.primary),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppColors.primary, width: 2),
        ),
      ),
      // Validation
      validator: (value) {
        if (value == null || value.isEmpty) {
          return 'กรุณากรอกอีเมล';
        }
        // ตรวจสอบรูปแบบอีเมล
        if (!value.contains('@')) {
          return 'รูปแบบอีเมลไม่ถูกต้อง';
        }
        return null;
      },
    );
  }

  Widget _buildPasswordField() {
    return TextFormField(
      controller: _passwordController,
      obscureText: _obscurePassword,
      textInputAction: TextInputAction.done,
      onFieldSubmitted: (_) => _handleLogin(), // กด Enter เพื่อ Login
      decoration: InputDecoration(
        labelText: 'รหัสผ่าน',
        hintText: '••••••',
        prefixIcon: Icon(Icons.lock_outline, color: AppColors.primary),
        suffixIcon: IconButton(
          icon: Icon(
            _obscurePassword ? Icons.visibility_off : Icons.visibility,
            color: AppColors.textSecondary,
          ),
          onPressed: () {
            setState(() {
              _obscurePassword = !_obscurePassword;
            });
          },
        ),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppColors.primary, width: 2),
        ),
      ),
      // Validation
      validator: (value) {
        if (value == null || value.isEmpty) {
          return 'กรุณากรอกรหัสผ่าน';
        }
        if (value.length < 6) {
          return 'รหัสผ่านต้องมีอย่างน้อย 6 ตัวอักษร';
        }
        return null;
      },
    );
  }

  Widget _buildLoginButton() {
    return ElevatedButton(
      onPressed: _isLoading ? null : _handleLogin,
      style: ElevatedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: _isLoading
          ? SizedBox(
              height: 20,
              width: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            )
          : const Text(
              'เข้าสู่ระบบ',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
    );
  }

  Widget _buildDivider() {
    return Row(
      children: [
        Expanded(child: Divider(color: AppColors.border)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            'หรือ',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
          ),
        ),
        Expanded(child: Divider(color: AppColors.border)),
      ],
    );
  }

  Widget _buildRegisterLink() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          'ยังไม่มีบัญชี? ',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        GestureDetector(
          onTap: () {
            // Navigate ไปหน้า Register
            Navigator.pushNamed(context, '/register');
          },
          child: Text(
            'สมัครสมาชิก',
            style: TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }
}
