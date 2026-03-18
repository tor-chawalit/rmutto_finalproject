import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/menu_item_model.dart';
import '../models/modifier_group_model.dart';

class MenuItemService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final String _collection = 'menuItems';

  /// Create a new menu item
  Future<String> createMenuItem(MenuItemModel menuItem) async {
    try {
      final docRef = _firestore.collection(_collection).doc();
      final newMenuItem = MenuItemModel(
        menuItemId: docRef.id,
        restaurantId: menuItem.restaurantId,
        name: menuItem.name,
        description: menuItem.description,
        price: menuItem.price,
        imageUrl: menuItem.imageUrl,
        category: menuItem.category,
        available: menuItem.available,
        isFeatured: menuItem.isFeatured,
        orderCount: menuItem.orderCount,
        modifierGroups: menuItem.modifierGroups,
        allowSpecialInstructions: menuItem.allowSpecialInstructions,
        maxInstructionsLength: menuItem.maxInstructionsLength,
        createdAt: menuItem.createdAt,
        updatedAt: menuItem.updatedAt,
      );
      await docRef.set(newMenuItem.toFirestore());
      return docRef.id;
    } catch (e) {
      throw Exception('Failed to create menu item: $e');
    }
  }

  /// Get menu item by ID
  Future<MenuItemModel?> getMenuItemById(String menuItemId) async {
    try {
      final doc = await _firestore
          .collection(_collection)
          .doc(menuItemId)
          .get();
      if (doc.exists) {
        return MenuItemModel.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      throw Exception('Failed to get menu item: $e');
    }
  }

  /// Get all menu items for a restaurant
  Future<List<MenuItemModel>> getMenuItemsByRestaurant(
    String restaurantId,
  ) async {
    try {
      final querySnapshot = await _firestore
          .collection(_collection)
          .where('restaurantId', isEqualTo: restaurantId)
          .get();

      final menuItems = querySnapshot.docs
          .map((doc) => MenuItemModel.fromFirestore(doc))
          .toList();

      // Client-side sorting
      menuItems.sort((a, b) {
        final categoryCompare = a.category.compareTo(b.category);
        if (categoryCompare != 0) return categoryCompare;
        return a.name.compareTo(b.name);
      });

      return menuItems;
    } catch (e) {
      throw Exception('Failed to get menu items: $e');
    }
  }

  /// Get available menu items for a restaurant
  Future<List<MenuItemModel>> getAvailableMenuItems(String restaurantId) async {
    try {
      final querySnapshot = await _firestore
          .collection(_collection)
          .where('restaurantId', isEqualTo: restaurantId)
          .where('available', isEqualTo: true)
          .get();

      final menuItems = querySnapshot.docs
          .map((doc) => MenuItemModel.fromFirestore(doc))
          .toList();

      // Client-side sorting to avoid composite index
      menuItems.sort((a, b) {
        final categoryCompare = a.category.compareTo(b.category);
        if (categoryCompare != 0) return categoryCompare;
        return a.name.compareTo(b.name);
      });

      return menuItems;
    } catch (e) {
      throw Exception('Failed to get available menu items: $e');
    }
  }

  /// Get menu items by category
  Future<List<MenuItemModel>> getMenuItemsByCategory(
    String restaurantId,
    String category,
  ) async {
    try {
      final querySnapshot = await _firestore
          .collection(_collection)
          .where('restaurantId', isEqualTo: restaurantId)
          .where('category', isEqualTo: category)
          .where('available', isEqualTo: true)
          .get();

      final menuItems = querySnapshot.docs
          .map((doc) => MenuItemModel.fromFirestore(doc))
          .toList();

      // Client-side sorting
      menuItems.sort((a, b) => a.name.compareTo(b.name));

      return menuItems;
    } catch (e) {
      throw Exception('Failed to get menu items by category: $e');
    }
  }

  /// Get featured menu items
  Future<List<MenuItemModel>> getFeaturedMenuItems(String restaurantId) async {
    try {
      final querySnapshot = await _firestore
          .collection(_collection)
          .where('restaurantId', isEqualTo: restaurantId)
          .where('isFeatured', isEqualTo: true)
          .where('available', isEqualTo: true)
          .get();

      final menuItems = querySnapshot.docs
          .map((doc) => MenuItemModel.fromFirestore(doc))
          .toList();

      // Client-side sorting
      menuItems.sort((a, b) => b.orderCount.compareTo(a.orderCount));

      return menuItems;
    } catch (e) {
      throw Exception('Failed to get featured menu items: $e');
    }
  }

  /// Get best seller menu items
  Future<List<MenuItemModel>> getBestSellerMenuItems(
    String restaurantId,
  ) async {
    try {
      final querySnapshot = await _firestore
          .collection(_collection)
          .where('restaurantId', isEqualTo: restaurantId)
          .where('available', isEqualTo: true)
          .get();

      final menuItems = querySnapshot.docs
          .map((doc) => MenuItemModel.fromFirestore(doc))
          .toList();

      // Client-side sorting and limiting
      menuItems.sort((a, b) => b.orderCount.compareTo(a.orderCount));

      return menuItems.take(10).toList();
    } catch (e) {
      throw Exception('Failed to get best seller menu items: $e');
    }
  }

  /// Update menu item
  Future<void> updateMenuItem(MenuItemModel menuItem) async {
    try {
      await _firestore
          .collection(_collection)
          .doc(menuItem.menuItemId)
          .update(menuItem.toFirestore());
    } catch (e) {
      throw Exception('Failed to update menu item: $e');
    }
  }

  /// Delete menu item
  Future<void> deleteMenuItem(String menuItemId) async {
    try {
      await _firestore.collection(_collection).doc(menuItemId).delete();
    } catch (e) {
      throw Exception('Failed to delete menu item: $e');
    }
  }

  /// Toggle menu item availability
  Future<void> toggleAvailability(String menuItemId, bool isAvailable) async {
    try {
      await _firestore.collection(_collection).doc(menuItemId).update({
        'available': isAvailable,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to toggle availability: $e');
    }
  }

  /// Toggle featured status
  Future<void> toggleFeatured(String menuItemId, bool isFeatured) async {
    try {
      await _firestore.collection(_collection).doc(menuItemId).update({
        'isFeatured': isFeatured,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to toggle featured status: $e');
    }
  }

  /// Increment order count (when order is completed)
  Future<void> incrementOrderCount(String menuItemId, int quantity) async {
    try {
      await _firestore.collection(_collection).doc(menuItemId).update({
        'orderCount': FieldValue.increment(quantity),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to increment order count: $e');
    }
  }

  /// Update menu item price
  Future<void> updatePrice(String menuItemId, double newPrice) async {
    try {
      await _firestore.collection(_collection).doc(menuItemId).update({
        'price': newPrice,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to update price: $e');
    }
  }

  /// Update menu item details
  Future<void> updateMenuItemDetails({
    required String menuItemId,
    String? name,
    String? description,
    double? price,
    String? category,
    String? imageUrl,
  }) async {
    try {
      final Map<String, dynamic> updates = {
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (name != null) updates['name'] = name;
      if (description != null) updates['description'] = description;
      if (price != null) updates['price'] = price;
      if (category != null) updates['category'] = category;
      if (imageUrl != null) updates['imageUrl'] = imageUrl;

      await _firestore.collection(_collection).doc(menuItemId).update(updates);
    } catch (e) {
      throw Exception('Failed to update menu item details: $e');
    }
  }

  /// Add modifier group to menu item
  Future<void> addModifierGroup(
    String menuItemId,
    ModifierGroup modifierGroup,
  ) async {
    try {
      final menuItem = await getMenuItemById(menuItemId);
      if (menuItem == null) {
        throw Exception('Menu item not found');
      }

      final updatedGroups = [...menuItem.modifierGroups, modifierGroup];
      await _firestore.collection(_collection).doc(menuItemId).update({
        'modifierGroups': updatedGroups.map((g) => g.toMap()).toList(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to add modifier group: $e');
    }
  }

  /// Remove modifier group from menu item
  Future<void> removeModifierGroup(
    String menuItemId,
    String modifierGroupId,
  ) async {
    try {
      final menuItem = await getMenuItemById(menuItemId);
      if (menuItem == null) {
        throw Exception('Menu item not found');
      }

      final updatedGroups = menuItem.modifierGroups
          .where((g) => g.id != modifierGroupId)
          .toList();

      await _firestore.collection(_collection).doc(menuItemId).update({
        'modifierGroups': updatedGroups.map((g) => g.toMap()).toList(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to remove modifier group: $e');
    }
  }

  /// Update modifier group in menu item
  Future<void> updateModifierGroup(
    String menuItemId,
    ModifierGroup updatedGroup,
  ) async {
    try {
      final menuItem = await getMenuItemById(menuItemId);
      if (menuItem == null) {
        throw Exception('Menu item not found');
      }

      final updatedGroups = menuItem.modifierGroups.map((g) {
        return g.id == updatedGroup.id ? updatedGroup : g;
      }).toList();

      await _firestore.collection(_collection).doc(menuItemId).update({
        'modifierGroups': updatedGroups.map((g) => g.toMap()).toList(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to update modifier group: $e');
    }
  }

  /// Search menu items
  Future<List<MenuItemModel>> searchMenuItems(
    String restaurantId,
    String searchTerm,
  ) async {
    try {
      final querySnapshot = await _firestore
          .collection(_collection)
          .where('restaurantId', isEqualTo: restaurantId)
          .where('available', isEqualTo: true)
          .get();

      final searchLower = searchTerm.toLowerCase();
      return querySnapshot.docs
          .map((doc) => MenuItemModel.fromFirestore(doc))
          .where(
            (item) =>
                item.name.toLowerCase().contains(searchLower) ||
                item.description.toLowerCase().contains(searchLower),
          )
          .toList();
    } catch (e) {
      throw Exception('Failed to search menu items: $e');
    }
  }

  /// Stream menu items by restaurant (real-time)
  Stream<List<MenuItemModel>> streamMenuItemsByRestaurant(String restaurantId) {
    return _firestore
        .collection(_collection)
        .where('restaurantId', isEqualTo: restaurantId)
        .snapshots()
        .map((snapshot) {
          final menuItems = snapshot.docs
              .map((doc) => MenuItemModel.fromFirestore(doc))
              .toList();

          // Client-side sorting
          menuItems.sort((a, b) {
            final categoryCompare = a.category.compareTo(b.category);
            if (categoryCompare != 0) return categoryCompare;
            return a.name.compareTo(b.name);
          });

          return menuItems;
        });
  }

  /// Stream available menu items (real-time)
  Stream<List<MenuItemModel>> streamAvailableMenuItems(String restaurantId) {
    return _firestore
        .collection(_collection)
        .where('restaurantId', isEqualTo: restaurantId)
        .where('available', isEqualTo: true)
        .snapshots()
        .map((snapshot) {
          final menuItems = snapshot.docs
              .map((doc) => MenuItemModel.fromFirestore(doc))
              .toList();

          // Client-side sorting to avoid composite index
          menuItems.sort((a, b) {
            final categoryCompare = a.category.compareTo(b.category);
            if (categoryCompare != 0) return categoryCompare;
            return a.name.compareTo(b.name);
          });

          return menuItems;
        });
  }

  /// Stream single menu item (real-time)
  Stream<MenuItemModel?> streamMenuItem(String menuItemId) {
    return _firestore.collection(_collection).doc(menuItemId).snapshots().map((
      doc,
    ) {
      if (doc.exists) {
        return MenuItemModel.fromFirestore(doc);
      }
      return null;
    });
  }
}
