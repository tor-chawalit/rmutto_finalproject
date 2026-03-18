import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'add_menu_screen.dart';

/// Edit Menu Screen - หน้าแก้ไขเมนู
/// เป็น wrapper ที่โหลดข้อมูลเมนูแล้วส่งไปยัง AddMenuScreen
class EditMenuScreen extends StatelessWidget {
  final String menuItemId;

  const EditMenuScreen({super.key, required this.menuItemId});

  Future<Map<String, dynamic>?> _loadMenuData() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('menuItems')
          .doc(menuItemId)
          .get();

      if (doc.exists) {
        return doc.data();
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>?>(
      future: _loadMenuData(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            appBar: AppBar(title: const Text('กำลังโหลด...')),
            body: const Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError || snapshot.data == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('เกิดข้อผิดพลาด')),
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 64, color: Colors.red),
                  const SizedBox(height: 16),
                  const Text('ไม่สามารถโหลดข้อมูลเมนูได้'),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('กลับ'),
                  ),
                ],
              ),
            ),
          );
        }

        final menuData = snapshot.data!;
        final restaurantId = menuData['restaurantId'] as String;

        return AddMenuScreen(
          restaurantId: restaurantId,
          menuId: menuItemId,
          menuData: menuData,
        );
      },
    );
  }
}
