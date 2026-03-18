import 'package:final_project_69/models/restaurant_model.dart';
import 'package:final_project_69/services/user_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../constants/colors.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:convert';

import 'dart:io' as io;

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _restaurantNameController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  String _selectedUserType = 'user';

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final UserService _userService = UserService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ตัวแปรเก็บ Base64 รูปโปรไฟล์และรูปร้านค้า
  String? _base64ProfileImage;
  String? _base64Restaurant;

  // Error message สำหรับรูปภาพใหญ่เกินไป
  String? _profileImageError;
  String? _restaurantImageError;

  // ฟังก์ชันเลือกรูปโปรไฟล์ (Base64, บีบอัด, ตรวจขนาด)
  Future<void> _pickProfileImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 500,
      imageQuality: 60,
    );
    if (pickedFile != null) {
      final bytes = await pickedFile.readAsBytes();
      final base64 = base64Encode(bytes);
      // Firestore limit: 1MB (1048576 bytes)
      if (base64.length > 1300000) {
        // เผื่อ overhead
        setState(() {
          _profileImageError = 'ขนาดรูปโปรไฟล์ใหญ่เกินไป (ต้องไม่เกิน 1MB)';
        });
        return;
      }
      setState(() {
        _base64ProfileImage = base64;
        _profileImageError = null;
      });
    }
  }

  // ฟังก์ชันเลือกรูปร้านค้า (Base64, บีบอัด, ตรวจขนาด)
  Future<void> _pickRestaurantImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 500,
      imageQuality: 60,
    );
    if (pickedFile != null) {
      final bytes = await pickedFile.readAsBytes();
      final base64 = base64Encode(bytes);
      if (base64.length > 1300000) {
        setState(() {
          _restaurantImageError = 'ขนาดรูปร้านค้าใหญ่เกินไป (ต้องไม่เกิน 1MB)';
        });
        return;
      }
      setState(() {
        _base64Restaurant = base64;
        _restaurantImageError = null;
      });
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    _restaurantNameController.dispose();
    super.dispose();
  }

  /// สร้างร้านค้าอัตโนมัติสำหรับบัญชีร้านค้า
  Future<void> _createRestaurant(
    String uid,
    String restaurantName,
    String ownerName,
    String phone,
    String? image,
  ) async {
    final now = DateTime.now();
    final restaurant = RestaurantModel(
      restaurantId: uid,
      ownerId: uid,
      restaurantName: restaurantName,
      description: '',
      restaurantImage: null,
      isOpen: true,
      rating: 0.0,
      reviewCount: 0,
      queueCount: 0,
      categories: const [],
      createdAt: now,
      updatedAt: now,
      isActive: false,
    );
    final data = restaurant.toFirestore();
    data['ownerName'] = ownerName;
    data['restaurantPhone'] = phone;
    data['restaurantImage'] = image;
    data['status'] = 'pending';
    await _firestore.collection('restaurants').doc(uid).set(data);
  }

  Future<void> _handleRegister() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_profileImageError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_profileImageError!),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    // ถ้าเป็นร้านค้า ต้องเลือกรูปร้านด้วย
    if (_selectedUserType == 'restaurant') {
      if (_base64Restaurant == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('กรุณาเลือกรูปร้านค้า'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
      if (_restaurantImageError != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_restaurantImageError!),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
    }
    setState(() {
      _isLoading = true;
    });
    try {
      final UserCredential userCredential = await _auth
          .createUserWithEmailAndPassword(
            email: _emailController.text.trim(),
            password: _passwordController.text,
          );

      final String status = 'active';

      await _userService.createUser(
        uid: userCredential.user!.uid,
        email: _emailController.text.trim(),
        name: _nameController.text.trim(),
        phone: _phoneController.text.trim(),
        userType: _selectedUserType,
        profileImageUrl: _base64ProfileImage, // ✅ ชื่อต้องตรงกับใน UserService
      );

      if (_selectedUserType == 'restaurant') {
        await _createRestaurant(
          userCredential.user!.uid,
          _restaurantNameController.text.trim(),
          _nameController.text.trim(),
          _phoneController.text.trim(),
          _base64Restaurant,
        );
      }

      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        if (_selectedUserType == 'restaurant') {
          // ร้านอาหาร - แจ้งเตือนรออนุมัติและกลับไปหน้า Login
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'สมัครสมาชิกสำเร็จ!\nร้านค้าของคุณอยู่ระหว่างรอการอนุมัติจากแอดมิน',
                textAlign: TextAlign.center,
              ),
              backgroundColor: Colors.orange,
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 4),
            ),
          );
          // กลับไปหน้า Login
          Navigator.pushReplacementNamed(context, '/login');
        } else {
          // ผู้ใช้ทั่วไป - ใช้งานได้ทันที
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'สมัครสมาชิกสำเร็จ! ยินดีต้อนรับ ${_nameController.text}',
              ),
              backgroundColor: Colors.green,
              behavior: SnackBarBehavior.floating,
            ),
          );
          // ไปหน้า Home
          Navigator.pushReplacementNamed(context, '/home');
        }
      }
    } on FirebaseAuthException catch (e) {
      // จัดการ Error จาก Firebase Auth
      String errorMessage = 'เกิดข้อผิดพลาด กรุณาลองใหม่อีกครั้ง';

      if (e.code == 'email-already-in-use') {
        errorMessage = 'อีเมลนี้ถูกใช้งานแล้ว กรุณาใช้อีเมลอื่น';
      } else if (e.code == 'invalid-email') {
        errorMessage = 'รูปแบบอีเมลไม่ถูกต้อง';
      }

      if (mounted) {
        setState(() {
          _isLoading = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      // จัดการ Error อื่นๆ
      if (mounted) {
        setState(() {
          _isLoading = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('เกิดข้อผิดพลาด: ${e.toString()}'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,

      // App Bar
      appBar: AppBar(
        title: const Text('สมัครสมาชิก'),
        centerTitle: true,
        elevation: 0,
      ),

      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeader(),
                const SizedBox(height: 32),
                _buildUserTypeSelector(),
                const SizedBox(height: 24),
                const SizedBox(height: 24),
                _buildNameField(),
                const SizedBox(height: 16),
                _buildEmailField(),
                const SizedBox(height: 16),
                _buildPhoneField(),
                const SizedBox(height: 16),
                _buildPasswordField(),
                const SizedBox(height: 16),
                _buildConfirmPasswordField(),
                if (_selectedUserType == 'restaurant') ...[
                  const SizedBox(height: 16),
                  _buildRestaurantNameField(),
                  const SizedBox(height: 24),
                  _buildRestaurantImageSelector(),
                ],
                const SizedBox(height: 24),
                _buildRegisterButton(),
                const SizedBox(height: 16),
                _buildLoginLink(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRestaurantNameField() {
    return TextFormField(
      controller: _restaurantNameController,
      keyboardType: TextInputType.text,
      textInputAction: TextInputAction.next,
      decoration: InputDecoration(
        labelText: 'ชื่อร้านค้า',
        hintText: 'เช่น ร้านอร่อยเด็ด',
        prefixIcon: Icon(Icons.store, color: AppColors.primary),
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
      validator: (value) {
        if (value == null || value.isEmpty) {
          return 'กรุณากรอกชื่อร้านค้า';
        }
        if (value.length < 2) {
          return 'ชื่อร้านค้าต้องมีอย่างน้อย 2 ตัวอักษร';
        }
        return null;
      },
    );
  }

  Widget _buildHeader() {
    return Column(
      children: [
        Icon(Icons.person_add_outlined, size: 64, color: AppColors.primary),
        const SizedBox(height: 16),
        Text(
          'สร้างบัญชีใหม่',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'กรอกข้อมูลเพื่อเริ่มใช้งาน',
          style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
        ),
      ],
    );
  }

  Widget _buildUserTypeSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'ประเภทบัญชี',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            // User Type - ผู้ใช้ทั่วไป
            Expanded(
              child: _buildUserTypeCard(
                type: 'user',
                icon: Icons.person,
                title: 'ผู้ใช้ทั่วไป',
                subtitle: 'สั่งอาหาร',
              ),
            ),
            const SizedBox(width: 12),
            // User Type - เจ้าของร้าน
            Expanded(
              child: _buildUserTypeCard(
                type: 'restaurant',
                icon: Icons.store,
                title: 'เจ้าของร้าน',
                subtitle: 'ขายอาหาร',
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildUserTypeCard({
    required String type,
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    final isSelected = _selectedUserType == type;

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedUserType = type;
        });
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary.withOpacity(0.1) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              size: 40,
              color: isSelected ? AppColors.primary : AppColors.textSecondary,
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: isSelected ? AppColors.primary : AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  // Widget สำหรับเลือกรูปร้านค้า (Base64)
  Widget _buildRestaurantImageSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'รูปร้านค้า',
          style: TextStyle(fontSize: 14, color: AppColors.textPrimary),
        ),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: _pickRestaurantImage,
          child: CircleAvatar(
            radius: 50,
            backgroundColor: Colors.grey.shade200,
            backgroundImage: _base64Restaurant != null
                ? MemoryImage(base64Decode(_base64Restaurant!))
                : null,
            child: _base64Restaurant == null
                ? Icon(Icons.add_a_photo, size: 40, color: AppColors.primary)
                : null,
          ),
        ),
        if (_restaurantImageError != null)
          Padding(
            padding: const EdgeInsets.only(top: 8.0),
            child: Text(
              _restaurantImageError!,
              style: const TextStyle(color: Colors.red, fontSize: 12),
            ),
          ),
      ],
    );
  }

  Widget _buildNameField() {
    return TextFormField(
      controller: _nameController,
      keyboardType: TextInputType.name,
      textInputAction: TextInputAction.next,
      decoration: InputDecoration(
        labelText: 'ชื่อ-นามสกุล',
        hintText: 'นายสมชาย ใจดี',
        prefixIcon: Icon(Icons.badge_outlined, color: AppColors.primary),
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
      validator: (value) {
        if (value == null || value.isEmpty) {
          return 'กรุณากรอกชื่อ-นามสกุล';
        }
        if (value.length < 3) {
          return 'ชื่อต้องมีอย่างน้อย 3 ตัวอักษร';
        }
        return null;
      },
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
      validator: (value) {
        if (value == null || value.isEmpty) {
          return 'กรุณากรอกอีเมล';
        }
        // ตรวจสอบรูปแบบอีเมล
        final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
        if (!emailRegex.hasMatch(value)) {
          return 'รูปแบบอีเมลไม่ถูกต้อง';
        }
        return null;
      },
    );
  }

  Widget _buildPhoneField() {
    return TextFormField(
      controller: _phoneController,
      keyboardType: TextInputType.phone,
      textInputAction: TextInputAction.next,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(10),
      ],
      decoration: InputDecoration(
        labelText: 'เบอร์โทรศัพท์',
        hintText: '0812345678',
        prefixIcon: Icon(Icons.phone_outlined, color: AppColors.primary),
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
      validator: (value) {
        if (value == null || value.isEmpty) {
          return 'กรุณากรอกเบอร์โทรศัพท์';
        }
        if (!value.startsWith('0') || value.length != 10) {
          return 'เบอร์โทรศัพท์ไม่ถูกต้อง (ต้องเป็น 10 หลัก)';
        }
        return null;
      },
    );
  }

  Widget _buildPasswordField() {
    return TextFormField(
      controller: _passwordController,
      obscureText: _obscurePassword,
      textInputAction: TextInputAction.next,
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

  Widget _buildConfirmPasswordField() {
    return TextFormField(
      controller: _confirmPasswordController,
      obscureText: _obscureConfirmPassword,
      textInputAction: TextInputAction.done,
      onFieldSubmitted: (_) => _handleRegister(),
      decoration: InputDecoration(
        labelText: 'ยืนยันรหัสผ่าน',
        hintText: '••••••',
        prefixIcon: Icon(Icons.lock_outline, color: AppColors.primary),
        suffixIcon: IconButton(
          icon: Icon(
            _obscureConfirmPassword ? Icons.visibility_off : Icons.visibility,
            color: AppColors.textSecondary,
          ),
          onPressed: () {
            setState(() {
              _obscureConfirmPassword = !_obscureConfirmPassword;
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
      validator: (value) {
        if (value == null || value.isEmpty) {
          return 'กรุณายืนยันรหัสผ่าน';
        }
        if (value != _passwordController.text) {
          return 'รหัสผ่านไม่ตรงกัน';
        }
        return null;
      },
    );
  }

  // ปิดการใช้งานชั่วคราว - Terms & Conditions Checkbox
  // /// Terms & Conditions Checkbox
  // Widget _buildTermsCheckbox() {
  //   return Row(
  //     crossAxisAlignment: CrossAxisAlignment.start,
  //     children: [
  //       Checkbox(
  //         value: _acceptTerms,
  //         onChanged: (value) {
  //           setState(() {
  //             _acceptTerms = value ?? false;
  //           });
  //         },
  //         activeColor: AppColors.primary,
  //       ),
  //       Expanded(
  //         child: GestureDetector(
  //           onTap: () {
  //             setState(() {
  //               _acceptTerms = !_acceptTerms;
  //             });
  //           },
  //           child: Padding(
  //             padding: const EdgeInsets.only(top: 12),
  //             child: RichText(
  //               text: TextSpan(
  //                 style: TextStyle(fontSize: 12, color: AppColors.textPrimary),
  //                 children: [
  //                   const TextSpan(text: 'ฉันยอมรับ '),
  //                   TextSpan(
  //                     text: 'เงื่อนไขการใช้งาน',
  //                     style: TextStyle(
  //                       color: AppColors.primary,
  //                       fontWeight: FontWeight.bold,
  //                       decoration: TextDecoration.underline,
  //                     ),
  //                   ),
  //                   const TextSpan(text: ' และ '),
  //                   TextSpan(
  //                     text: 'นโยบายความเป็นส่วนตัว',
  //                     style: TextStyle(
  //                       color: AppColors.primary,
  //                       fontWeight: FontWeight.bold,
  //                       decoration: TextDecoration.underline,
  //                     ),
  //                   ),
  //                 ],
  //               ),
  //             ),
  //           ),
  //         ),
  //       ),
  //     ],
  //   );
  // }
  Widget _buildRegisterButton() {
    return ElevatedButton(
      onPressed: _isLoading ? null : _handleRegister,
      style: ElevatedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: _isLoading
          ? const SizedBox(
              height: 20,
              width: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            )
          : const Text(
              'สมัครสมาชิก',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
    );
  }

  Widget _buildLoginLink() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          'มีบัญชีอยู่แล้ว? ',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        GestureDetector(
          onTap: () {
            Navigator.pop(context);
          },
          child: Text(
            'เข้าสู่ระบบ',
            style: TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }

  // ...ลบโค้ดเดิมเกี่ยวกับ _restaurantImageUrlController และช่องกรอก URL...
}
