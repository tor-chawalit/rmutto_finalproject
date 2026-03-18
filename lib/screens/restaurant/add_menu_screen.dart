import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:convert';
import 'dart:typed_data';
import '../../constants/colors.dart';
import '../../models/modifier_group_model.dart';
import '../../models/modifier_model.dart';

class AddMenuScreen extends StatefulWidget {
  final String restaurantId;
  final String? menuId; // ถ้ามี = แก้ไข, ถ้าไม่มี = เพิ่มใหม่
  final Map<String, dynamic>? menuData;

  const AddMenuScreen({
    super.key,
    required this.restaurantId,
    this.menuId,
    this.menuData,
  });

  @override
  State<AddMenuScreen> createState() => _AddMenuScreenState();
}

class _AddMenuScreenState extends State<AddMenuScreen> {
  final _formKey = GlobalKey<FormState>();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Form controllers
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _priceController = TextEditingController();
  // final _imageUrlController = TextEditingController();
  String? _menuImage;

  // State
  bool _available = true;
  bool _isLoading = false;
  final ImagePicker _picker = ImagePicker();

  // New state for isFeatured
  bool _isFeatured = false;

  // Modifier Groups
  final List<ModifierGroup> _modifierGroups = [];

  @override
  void initState() {
    super.initState();
    if (widget.menuData != null) {
      _loadExistingData();
    }
  }

  void _loadExistingData() {
    final data = widget.menuData!;
    _nameController.text = data['name'] ?? '';
    _descriptionController.text = data['description'] ?? '';
    _priceController.text = (data['price'] ?? 0).toString();
    // _imageUrlController.text = data['imageUrl'] ?? '';
    _menuImage = data['menuImage'];
    _available = data['available'] ?? true;

    // Load isFeatured if present
    _isFeatured = data['isFeatured'] ?? false;

    // Load modifier groups
    if (data['modifierGroups'] != null) {
      final groups = (data['modifierGroups'] as List<dynamic>)
          .map((g) => ModifierGroup.fromMap(g as Map<String, dynamic>))
          .toList();
      _modifierGroups.addAll(groups);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    // _imageUrlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.menuId != null;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(isEdit ? 'แก้ไขเมนู' : 'เพิ่มเมนูใหม่'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // Image Upload Section
                  _buildImageSection(),
                  const SizedBox(height: 24),

                  // Name Field
                  _buildTextField(
                    controller: _nameController,
                    label: 'ชื่อเมนู',
                    hint: 'เช่น ข้าวผัดกุ้ง',
                    icon: Icons.restaurant,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'กรุณากรอกชื่อเมนู';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // Description Field
                  _buildTextField(
                    controller: _descriptionController,
                    label: 'คำอธิบาย',
                    hint: 'เช่น ข้าวผัดกุ้งสดใหม่ ปรุงรสจัดจ้าน',
                    icon: Icons.description,
                    maxLines: 3,
                  ),
                  const SizedBox(height: 16),

                  // Price Field
                  _buildTextField(
                    controller: _priceController,
                    label: 'ราคา (บาท)',
                    hint: 'เช่น 45',
                    icon: Icons.attach_money,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'กรุณากรอกราคา';
                      }
                      final price = double.tryParse(value);
                      if (price == null || price <= 0) {
                        return 'กรุณากรอกราคาที่ถูกต้อง';
                      }
                      return null;
                    },
                    prefixText: '฿ ',
                  ),
                  const SizedBox(height: 16),

                  // Availability Switch
                  _buildAvailabilitySwitch(),
                  const SizedBox(height: 16),

                  // isFeatured Switch
                  _buildIsFeaturedSwitch(),
                  const SizedBox(height: 24),

                  // Modifier Groups Section
                  _buildModifierGroupsSection(),
                  const SizedBox(height: 32),

                  // Save Button
                  _buildSaveButton(isEdit),
                  const SizedBox(height: 16),
                ],
              ),
            ),
    );
  }

  Widget _buildImageSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'รูปภาพเมนู',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        GestureDetector(
          onTap: _showImagePickerOptions,
          child: Stack(
            children: [
              Container(
                width: double.infinity,
                height: 200,
                decoration: BoxDecoration(
                  color: Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade300, width: 2),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: _menuImage != null && _menuImage!.isNotEmpty
                      ? Image.memory(
                          base64Decode(_menuImage!),
                          fit: BoxFit.cover,
                        )
                      : Center(
                          child: Icon(
                            Icons.image,
                            size: 60,
                            color: Colors.grey.shade400,
                          ),
                        ),
                ),
              ),
              Positioned(
                bottom: 12,
                right: 12,
                child: CircleAvatar(
                  backgroundColor: AppColors.primary,
                  child: const Icon(Icons.camera_alt, color: Colors.white),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'แตะเพื่อเลือกรูปภาพหรือถ่ายรูป',
          style: TextStyle(fontSize: 12, color: Colors.grey),
        ),
      ],
    );
  }

  void _showImagePickerOptions() {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('เลือกจากแกลเลอรี'),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('ถ่ายรูป'),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.camera);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    final pickedFile = await _picker.pickImage(
      source: source,
      maxWidth: 600,
      imageQuality: 70,
    );
    if (pickedFile != null) {
      final bytes = await pickedFile.readAsBytes();
      setState(() {
        _menuImage = base64Encode(bytes);
      });
    }
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType? keyboardType,
    int maxLines = 1,
    String? Function(String?)? validator,
    String? prefixText,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon, color: AppColors.primary),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppColors.primary, width: 2),
        ),
        filled: true,
        fillColor: Colors.white,
        prefixText: prefixText,
      ),
      validator: validator,
    );
  }

  Widget _buildAvailabilitySwitch() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300),
      ),
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Icon(
            _available ? Icons.check_circle : Icons.cancel,
            color: _available ? Colors.green : Colors.red,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'สถานะการขาย',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                Text(
                  _available ? 'เปิดขาย' : 'ปิดขาย',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: _available,
            onChanged: (value) {
              setState(() {
                _available = value;
              });
            },
            activeColor: Colors.green,
          ),
        ],
      ),
    );
  }

  Widget _buildIsFeaturedSwitch() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300),
      ),
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Icon(
            _isFeatured ? Icons.star : Icons.star_border,
            color: _isFeatured ? Colors.amber : Colors.grey,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'แนะนำเมนู (Featured)',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                Text(
                  _isFeatured
                      ? 'เมนูนี้จะแสดงในส่วนเมนูแนะนำ'
                      : 'ปิดการแนะนำเมนูนี้',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: _isFeatured,
            onChanged: (value) {
              setState(() {
                _isFeatured = value;
              });
            },
            activeColor: Colors.amber,
          ),
        ],
      ),
    );
  }

  Widget _buildModifierGroupsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'ตัวเลือกเสริม (Modifiers)',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            TextButton.icon(
              onPressed: _addModifierGroup,
              icon: const Icon(Icons.add),
              label: const Text('เพิ่ม'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (_modifierGroups.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline, color: Colors.grey.shade600),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'ยังไม่มีตัวเลือกเสริม (เช่น ระดับความหวาน, ท็อปปิ้ง)',
                    style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
                  ),
                ),
              ],
            ),
          )
        else
          ...List.generate(_modifierGroups.length, (index) {
            final group = _modifierGroups[index];
            return _buildModifierGroupCard(group, index);
          }),
      ],
    );
  }

  Widget _buildModifierGroupCard(ModifierGroup group, int index) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor: AppColors.primary.withOpacity(0.1),
          child: Icon(Icons.tune, color: AppColors.primary),
        ),
        title: Row(
          children: [
            Text(
              group.name,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            if (group.minSelection > 0)
              const Text(
                ' *',
                style: TextStyle(
                  color: Colors.red,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
          ],
        ),
        subtitle: Text(
          '${group.modifiers.length} ตัวเลือก • ${group.isRequired ? 'จำเป็น' : 'ไม่จำเป็น'}',
          style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: Icon(Icons.edit, color: AppColors.primary),
              onPressed: () => _editModifierGroup(index),
            ),
            IconButton(
              icon: const Icon(Icons.delete, color: Colors.red),
              onPressed: () => _removeModifierGroup(index),
            ),
          ],
        ),
        children: [
          ...List.generate(group.modifiers.length, (modIdx) {
            final modifier = group.modifiers[modIdx];
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: TextFormField(
                      initialValue: modifier.name,
                      decoration: const InputDecoration(
                        labelText: 'ชื่อตัวเลือก',
                        isDense: true,
                      ),
                      onChanged: (val) {
                        setState(() {
                          group.modifiers[modIdx] = modifier.copyWith(
                            name: val,
                          );
                        });
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 1,
                    child: TextFormField(
                      initialValue: modifier.price.toString(),
                      decoration: const InputDecoration(
                        labelText: 'ราคา',
                        isDense: true,
                        prefixText: '฿ ',
                      ),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      onChanged: (val) {
                        final price = double.tryParse(val) ?? 0;
                        setState(() {
                          group.modifiers[modIdx] = modifier.copyWith(
                            price: price,
                          );
                        });
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Switch(
                    value: modifier.available ?? true,
                    onChanged: (val) {
                      setState(() {
                        group.modifiers[modIdx] = modifier.copyWith(
                          available: val,
                        );
                      });
                    },
                    activeColor: Colors.green,
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete, color: Colors.red),
                    onPressed: () {
                      setState(() {
                        group.modifiers.removeAt(modIdx);
                      });
                    },
                  ),
                ],
              ),
            );
          }),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                icon: const Icon(Icons.add),
                label: const Text('เพิ่มตัวเลือกย่อย'),
                onPressed: () {
                  _showAddOptionDialog((name, price) {
                    setState(() {
                      group.modifiers.add(
                        Modifier(
                          id: DateTime.now().millisecondsSinceEpoch.toString(),
                          name: name,
                          price: price,
                        ),
                      );
                    });
                  });
                },
              ),
            ),
          ),
        ],
        // ไม่มี onTap ใน ExpansionTile
      ),
    );
  }

  void _addModifierGroup() {
    _showModifierGroupDialog(null);
  }

  void _editModifierGroup(int index) {
    _showModifierGroupDialog(index);
  }

  void _removeModifierGroup(int index) {
    setState(() {
      _modifierGroups.removeAt(index);
    });
  }

  void _showModifierGroupDialog(int? editIndex) {
    final isEdit = editIndex != null;
    final existingGroup = isEdit ? _modifierGroups[editIndex] : null;

    final nameController = TextEditingController(
      text: existingGroup?.name ?? '',
    );
    int minSelection = existingGroup?.minSelection ?? 0;
    int maxSelection = existingGroup?.maxSelection ?? 1;
    final List<Modifier> modifiers = List.from(existingGroup?.modifiers ?? []);

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(isEdit ? 'แก้ไขกลุ่มตัวเลือก' : 'เพิ่มกลุ่มตัวเลือก'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'ชื่อกลุ่ม',
                    hintText: 'เช่น วัตถุดิบเสริม (สำหรับอาหารจานหลัก)',
                  ),
                ),
                const SizedBox(height: 16),
                SwitchListTile(
                  title: const Text('จำเป็นต้องเลือก'),
                  value: minSelection > 0,
                  onChanged: (value) {
                    setDialogState(() {
                      minSelection = value ? 1 : 0;
                    });
                  },
                ),
                const SizedBox(height: 16),
                const Text(
                  'ตัวเลือก:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                ...List.generate(modifiers.length, (index) {
                  final modifier = modifiers[index];
                  return ListTile(
                    dense: true,
                    title: Text(modifier.name),
                    subtitle: Text('+฿${modifier.price.toStringAsFixed(0)}'),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete, size: 20),
                      onPressed: () {
                        setDialogState(() {
                          modifiers.removeAt(index);
                        });
                      },
                    ),
                  );
                }),
                TextButton.icon(
                  onPressed: () {
                    _showAddOptionDialog((name, price) {
                      setDialogState(() {
                        modifiers.add(
                          Modifier(
                            id: DateTime.now().millisecondsSinceEpoch
                                .toString(),
                            name: name,
                            price: price,
                          ),
                        );
                      });
                    });
                  },
                  icon: const Icon(Icons.add),
                  label: const Text('เพิ่มตัวเลือก'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('ยกเลิก'),
            ),
            ElevatedButton(
              onPressed: () {
                if (nameController.text.isEmpty) {
                  _showErrorSnackBar('กรุณากรอกชื่อกลุ่ม');
                  return;
                }
                if (modifiers.isEmpty) {
                  _showErrorSnackBar('กรุณาเพิ่มตัวเลือกอย่างน้อย 1 รายการ');
                  return;
                }

                final newGroup = ModifierGroup(
                  id:
                      existingGroup?.id ??
                      DateTime.now().millisecondsSinceEpoch.toString(),
                  name: nameController.text,
                  minSelection: minSelection,
                  maxSelection: maxSelection,
                  modifiers: modifiers,
                );

                setState(() {
                  if (isEdit) {
                    _modifierGroups[editIndex] = newGroup;
                  } else {
                    _modifierGroups.add(newGroup);
                  }
                });

                Navigator.pop(context);
              },
              child: const Text('บันทึก'),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddOptionDialog(Function(String name, double price) onAdd) {
    final nameController = TextEditingController();
    final priceController = TextEditingController(text: '0');

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('เพิ่มตัวเลือก'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'ชื่อตัวเลือก',
                hintText: 'เช่น หวานน้อย',
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: priceController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'ราคาเพิ่ม (บาท)',
                hintText: '0 = ไม่มีค่าใช้จ่ายเพิ่ม',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('ยกเลิก'),
          ),
          ElevatedButton(
            onPressed: () {
              if (nameController.text.isEmpty) {
                _showErrorSnackBar('กรุณากรอกชื่อตัวเลือก');
                return;
              }

              final price = double.tryParse(priceController.text) ?? 0;
              onAdd(nameController.text, price);
              Navigator.pop(context);
            },
            child: const Text('เพิ่ม'),
          ),
        ],
      ),
    );
  }

  Widget _buildSaveButton(bool isEdit) {
    return ElevatedButton(
      onPressed: _isLoading ? null : _saveMenu,
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: Text(
        isEdit ? 'บันทึกการแก้ไข' : 'เพิ่มเมนู',
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
      ),
    );
  }

  Future<void> _saveMenu() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      // Prepare menu data
      final menuData = {
        'restaurantId': widget.restaurantId,
        'name': _nameController.text.trim(),
        'description': _descriptionController.text.trim(),
        'price': double.parse(_priceController.text),
        'available': _available,
        'menuImage': _menuImage,
        'modifierGroups': _modifierGroups.map((g) => g.toMap()).toList(),
        'allowSpecialInstructions': true,
        'maxInstructionsLength': 200,
        'isFeatured': _isFeatured,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (widget.menuId == null) {
        // Create new menu
        menuData['orderCount'] = 0;
        menuData['createdAt'] = FieldValue.serverTimestamp();
        await _firestore.collection('menuItems').add(menuData);
      } else {
        // Update existing menu
        await _firestore
            .collection('menuItems')
            .doc(widget.menuId)
            .update(menuData);
      }

      if (!mounted) return;

      _showSuccessSnackBar(
        widget.menuId == null ? 'เพิ่มเมนูสำเร็จ' : 'แก้ไขเมนูสำเร็จ',
      );

      Navigator.pop(context, true);
    } catch (e) {
      _showErrorSnackBar('เกิดข้อผิดพลาด: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
