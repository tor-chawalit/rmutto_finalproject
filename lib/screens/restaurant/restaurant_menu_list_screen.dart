import 'dart:convert';

import 'package:flutter/material.dart';
import '../../models/menu_item_model.dart';
import '../../services/menu_item_service.dart';
import '../../constants/colors.dart';
import 'add_menu_screen.dart';
import 'edit_menu_screen.dart';

class RestaurantMenuListScreen extends StatefulWidget {
  final String restaurantId;

  const RestaurantMenuListScreen({super.key, required this.restaurantId});

  @override
  State<RestaurantMenuListScreen> createState() =>
      _RestaurantMenuListScreenState();
}

class _RestaurantMenuListScreenState extends State<RestaurantMenuListScreen> {
  final MenuItemService _menuService = MenuItemService();
  List<MenuItemModel> _allMenuItems = [];
  List<MenuItemModel> _filteredMenuItems = [];
  bool _isLoading = true;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadMenuItems();
  }

  Future<void> _loadMenuItems() async {
    setState(() => _isLoading = true);
    try {
      final menuItems = await _menuService.getMenuItemsByRestaurant(
        widget.restaurantId,
      );
      setState(() {
        _allMenuItems = menuItems;
        _filteredBySearch(_searchQuery);
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('เกิดข้อผิดพลาด: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _filteredBySearch(String query) {
    _searchQuery = query;
    final q = query.trim().toLowerCase();
    setState(() {
      _filteredMenuItems = q.isEmpty
          ? List.from(_allMenuItems)
          : _allMenuItems
                .where(
                  (item) =>
                      item.name.toLowerCase().contains(q) ||
                      item.category.toLowerCase().contains(q),
                )
                .toList();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _toggleAvailability(MenuItemModel menuItem) async {
    try {
      final updatedItem = menuItem.copyWith(available: !menuItem.available);
      await _menuService.updateMenuItem(updatedItem);
      _loadMenuItems();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              updatedItem.available
                  ? 'เปิดขายเมนู "${menuItem.name}" แล้ว'
                  : 'ปิดขายเมนู "${menuItem.name}" แล้ว',
            ),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('เกิดข้อผิดพลาด: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _deleteMenuItem(MenuItemModel menuItem) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('ยืนยันการลบ'),
        content: Text('ต้องการลบเมนู "${menuItem.name}" หรือไม่?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('ยกเลิก'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('ลบ'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await _menuService.deleteMenuItem(menuItem.menuItemId);
        _loadMenuItems();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('ลบเมนู "${menuItem.name}" แล้ว'),
              backgroundColor: AppColors.success,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('เกิดข้อผิดพลาด: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  Future<void> _navigateToAddMenu() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddMenuScreen(restaurantId: widget.restaurantId),
      ),
    );
    if (result == true) {
      _loadMenuItems();
    }
  }

  Future<void> _navigateToEditMenu(MenuItemModel menuItem) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => EditMenuScreen(menuItemId: menuItem.menuItemId),
      ),
    );
    if (result == true) {
      _loadMenuItems();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('จัดการเมนู'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _searchController,
              onChanged: _filteredBySearch,
              decoration: InputDecoration(
                hintText: 'ค้นหาเมนู...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          _filteredBySearch('');
                        },
                      )
                    : null,
                filled: true,
                fillColor: Colors.grey[100],
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
              ),
            ),
          ),

          // Menu List
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredMenuItems.isEmpty
                ? _buildEmptyState()
                : RefreshIndicator(
                    onRefresh: _loadMenuItems,
                    child: ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _filteredMenuItems.length,
                      itemBuilder: (context, index) {
                        final menuItem = _filteredMenuItems[index];
                        return _buildMenuCard(menuItem);
                      },
                    ),
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _navigateToAddMenu,
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.add),
        label: const Text('เพิ่มเมนู'),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.restaurant_menu, size: 80, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            _searchQuery.isEmpty ? 'ยังไม่มีเมนูในร้าน' : 'ไม่พบเมนูที่ค้นหา',
            style: TextStyle(fontSize: 18, color: Colors.grey[600]),
          ),
          const SizedBox(height: 8),
          Text(
            'กดปุ่ม "เพิ่มเมนู" เพื่อเพิ่มเมนูใหม่',
            style: TextStyle(fontSize: 14, color: Colors.grey[500]),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuImage(MenuItemModel menuItem) {
    if (menuItem.menuImage != null && menuItem.menuImage!.isNotEmpty) {
      try {
        return Image.memory(
          base64Decode(menuItem.menuImage!),
          width: 100,
          height: 100,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            return Container(
              width: 100,
              height: 100,
              color: Colors.grey[300],
              child: const Icon(Icons.broken_image, size: 40),
            );
          },
        );
      } catch (_) {
        return Container(
          width: 100,
          height: 100,
          color: Colors.grey[300],
          child: const Icon(Icons.broken_image, size: 40),
        );
      }
    } else if (menuItem.imageUrl != null && menuItem.imageUrl!.isNotEmpty) {
      return Image.network(
        menuItem.imageUrl!,
        width: 100,
        height: 100,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return Container(
            width: 100,
            height: 100,
            color: Colors.grey[300],
            child: const Icon(Icons.broken_image, size: 40),
          );
        },
      );
    } else {
      return Container(
        width: 100,
        height: 100,
        color: Colors.grey[300],
        child: const Icon(Icons.restaurant, size: 40, color: Colors.grey),
      );
    }
  }

  Widget _buildMenuCard(MenuItemModel menuItem) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Image and Info Row
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Menu Image
              ClipRRect(
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(12),
                  bottomLeft: Radius.circular(12),
                ),
                child: _buildMenuImage(menuItem),
              ),
              // Info
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              menuItem.name,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          // Availability Toggle
                          Switch(
                            value: menuItem.available,
                            onChanged: (_) => _toggleAvailability(menuItem),
                            activeColor: AppColors.success,
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        menuItem.description,
                        style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Text(
                            '฿${menuItem.price.toStringAsFixed(0)}',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                          ),

                          const Spacer(),
                          if (menuItem.isFeatured)
                            const Icon(
                              Icons.star,
                              size: 18,
                              color: Colors.amber,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          // Action Buttons
          const Divider(height: 1),
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: () => _navigateToEditMenu(menuItem),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.edit, size: 18, color: AppColors.primary),
                        SizedBox(width: 4),
                        Text(
                          'แก้ไข',
                          style: TextStyle(color: AppColors.primary),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Container(width: 1, height: 40, color: Colors.grey[300]),
              Expanded(
                child: InkWell(
                  onTap: () => _deleteMenuItem(menuItem),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.delete, size: 18, color: Colors.red),
                        SizedBox(width: 4),
                        Text('ลบ', style: TextStyle(color: Colors.red)),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
