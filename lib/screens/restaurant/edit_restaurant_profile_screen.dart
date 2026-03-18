import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:convert';
import 'dart:typed_data';
import '../../constants/colors.dart'; // ตรวจสอบ Path สีของคุณด้วยครับ

class EditRestaurantProfileScreen extends StatefulWidget {
  final String restaurantId;
  const EditRestaurantProfileScreen({Key? key, required this.restaurantId})
    : super(key: key);

  @override
  State<EditRestaurantProfileScreen> createState() =>
      _EditRestaurantProfileScreenState();
}

class _EditRestaurantProfileScreenState
    extends State<EditRestaurantProfileScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _descController = TextEditingController();

  String? _base64Image;
  String? _selectedCategory;
  bool _isLoading = true;

  final List<Map<String, dynamic>> _categories = [
    {'id': 'main_dish', 'name': 'อาหารจานหลัก', 'icon': Icons.restaurant},
    {'id': 'snack', 'name': 'ของว่าง', 'icon': Icons.cake},
    {'id': 'drink', 'name': 'เครื่องดื่ม', 'icon': Icons.local_cafe},
  ];

  @override
  void initState() {
    super.initState();
    _loadRestaurantProfile();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _loadRestaurantProfile() async {
    try {
      final doc = await _firestore
          .collection('restaurants')
          .doc(widget.restaurantId)
          .get();
      if (doc.exists) {
        final data = doc.data()!;
        setState(() {
          _nameController.text = data['restaurantName'] ?? '';
          _phoneController.text = data['restaurantPhone'] ?? '';
          _descController.text = data['description'] ?? '';
          _base64Image = data['restaurantImage'];
          final cats = data['categories'];
          _selectedCategory = (cats != null && (cats as List).isNotEmpty)
              ? cats.first as String
              : null;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading profile: $e');
      setState(() => _isLoading = false);
    }
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 500, // จำกัดขนาดเพื่อไม่ให้ Base64 ยาวเกินไป
      imageQuality: 70,
    );

    if (pickedFile != null) {
      final bytes = await pickedFile.readAsBytes();
      setState(() {
        _base64Image = base64Encode(bytes);
      });
    }
  }

  Future<void> _updateProfile() async {
    if (_nameController.text.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('กรุณากรอกชื่อร้าน')));
      return;
    }

    setState(() => _isLoading = true);

    try {
      // 1. อัปเดตข้อมูลในคอลเลกชัน restaurants
      await _firestore
          .collection('restaurants')
          .doc(widget.restaurantId)
          .update({
            'restaurantName': _nameController.text.trim(),
            'restaurantPhone': _phoneController.text.trim(),
            'description': _descController.text.trim(),
            'restaurantImage': _base64Image,
            'categories': _selectedCategory != null ? [_selectedCategory] : [],
            'updatedAt': FieldValue.serverTimestamp(),
          });

      // 2. อัปเดตข้อมูลพื้นฐานในคอลเลกชัน users เพื่อให้ข้อมูลตรงกัน
      await _firestore.collection('users').doc(widget.restaurantId).update({
        'name': _nameController.text.trim(),
        'phone': _phoneController.text.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('อัปเดตโปรไฟล์สำเร็จ'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('เกิดข้อผิดพลาด: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('แก้ไขโปรไฟล์ร้านค้า'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  // ส่วนรูปภาพ
                  GestureDetector(
                    onTap: _pickImage,
                    child: Stack(
                      children: [
                        Container(
                          width: 140,
                          height: 140,
                          decoration: BoxDecoration(
                            color: Colors.grey[200],
                            borderRadius: BorderRadius.circular(70),
                            border: Border.all(
                              color: AppColors.primary,
                              width: 2,
                            ),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(70),
                            child:
                                _base64Image != null && _base64Image!.isNotEmpty
                                ? Image.memory(
                                    base64Decode(_base64Image!),
                                    fit: BoxFit.cover,
                                  )
                                : const Icon(
                                    Icons.restaurant,
                                    size: 60,
                                    color: Colors.grey,
                                  ),
                          ),
                        ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: CircleAvatar(
                            backgroundColor: AppColors.primary,
                            radius: 20,
                            child: const Icon(
                              Icons.camera_alt,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),
                  // ฟอร์มกรอกข้อมูล
                  TextField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'ชื่อร้านค้า',
                      prefixIcon: Icon(Icons.store),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'เบอร์โทรศัพท์',
                      prefixIcon: Icon(Icons.phone),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _descController,
                    minLines: 3,
                    maxLines: 5,
                    decoration: const InputDecoration(
                      labelText: 'รายละเอียดร้านค้า',
                      prefixIcon: Icon(Icons.description),
                      border: OutlineInputBorder(),
                      alignLabelWithHint: true,
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Category Selector
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'ประเภทร้านค้า',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey.shade700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: _categories.map((cat) {
                      final isSelected = _selectedCategory == cat['id'];
                      return Expanded(
                        child: GestureDetector(
                          onTap: () =>
                              setState(() => _selectedCategory = cat['id']),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            margin: const EdgeInsets.only(right: 8),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.primary
                                  : Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isSelected
                                    ? AppColors.primary
                                    : Colors.grey.shade300,
                              ),
                            ),
                            child: Column(
                              children: [
                                Icon(
                                  cat['icon'] as IconData,
                                  color: isSelected
                                      ? Colors.white
                                      : Colors.grey.shade600,
                                  size: 24,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  cat['name'],
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: isSelected
                                        ? Colors.white
                                        : Colors.grey.shade700,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 32),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _updateProfile,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text(
                        'บันทึกการเปลี่ยนแปลง',
                        style: TextStyle(fontSize: 16),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
