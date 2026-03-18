import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/restaurant_model.dart';

class RestaurantService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final String _collection = 'restaurants';

  /// Create a new restaurant
  Future<String> createRestaurant(RestaurantModel restaurant) async {
    try {
      final docRef = _firestore.collection(_collection).doc();
      final newRestaurant = RestaurantModel(
        restaurantId: docRef.id,
        ownerId: restaurant.ownerId,
        restaurantName: restaurant.restaurantName,
        description: restaurant.description,
        restaurantImage: restaurant.restaurantImage,
        isOpen: restaurant.isOpen,
        rating: restaurant.rating,
        reviewCount: restaurant.reviewCount,
        queueCount: restaurant.queueCount,
        categories: restaurant.categories,
        createdAt: restaurant.createdAt,
        updatedAt: restaurant.updatedAt,
        isActive: restaurant.isActive,
        fcmToken: restaurant.fcmToken,
      );
      await docRef.set(newRestaurant.toFirestore());
      return docRef.id;
    } catch (e) {
      throw Exception('Failed to create restaurant: $e');
    }
  }

  /// Get restaurant by ID
  Future<RestaurantModel?> getRestaurantById(String restaurantId) async {
    try {
      final doc = await _firestore
          .collection(_collection)
          .doc(restaurantId)
          .get();
      if (doc.exists) {
        return RestaurantModel.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      throw Exception('Failed to get restaurant: $e');
    }
  }

  /// Get restaurants by owner ID
  Future<List<RestaurantModel>> getRestaurantsByOwnerId(String ownerId) async {
    try {
      final querySnapshot = await _firestore
          .collection(_collection)
          .where('ownerId', isEqualTo: ownerId)
          .get();

      final restaurants = querySnapshot.docs
          .map((doc) => RestaurantModel.fromFirestore(doc))
          .toList();

      // Sort by createdAt on client side (no index needed)
      restaurants.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return restaurants;
    } catch (e) {
      throw Exception('Failed to get restaurants by owner: $e');
    }
  }

  /// Get all active restaurants (for customers)
  Future<List<RestaurantModel>> getActiveRestaurants() async {
    try {
      final querySnapshot = await _firestore
          .collection(_collection)
          .where('isActive', isEqualTo: true)
          .get();

      final restaurants = querySnapshot.docs
          .map((doc) => RestaurantModel.fromFirestore(doc))
          .toList();

      // Sort by rating on client side (no index needed)
      restaurants.sort((a, b) => b.rating.compareTo(a.rating));
      return restaurants;
    } catch (e) {
      throw Exception('Failed to get active restaurants: $e');
    }
  }

  /// Get open restaurants only
  Future<List<RestaurantModel>> getOpenRestaurants() async {
    try {
      final querySnapshot = await _firestore
          .collection(_collection)
          .where('isActive', isEqualTo: true)
          .where('isOpen', isEqualTo: true)
          .get();

      final restaurants = querySnapshot.docs
          .map((doc) => RestaurantModel.fromFirestore(doc))
          .toList();

      // Sort by rating on client side (no index needed)
      restaurants.sort((a, b) => b.rating.compareTo(a.rating));
      return restaurants;
    } catch (e) {
      throw Exception('Failed to get open restaurants: $e');
    }
  }

  /// Search restaurants by name
  Future<List<RestaurantModel>> searchRestaurants(String searchTerm) async {
    try {
      // Note: Firestore doesn't support full-text search natively
      // This is a basic implementation - consider using Algolia or similar for production
      final querySnapshot = await _firestore
          .collection(_collection)
          .where('isActive', isEqualTo: true)
          .get();

      final searchLower = searchTerm.toLowerCase();
      return querySnapshot.docs
          .map((doc) => RestaurantModel.fromFirestore(doc))
          .where(
            (restaurant) =>
                restaurant.restaurantName.toLowerCase().contains(searchLower) ||
                restaurant.description.toLowerCase().contains(searchLower),
          )
          .toList();
    } catch (e) {
      throw Exception('Failed to search restaurants: $e');
    }
  }

  /// Update restaurant
  Future<void> updateRestaurant(RestaurantModel restaurant) async {
    try {
      await _firestore
          .collection(_collection)
          .doc(restaurant.restaurantId)
          .update(restaurant.toFirestore());
    } catch (e) {
      throw Exception('Failed to update restaurant: $e');
    }
  }

  /// Delete restaurant (soft delete by setting isActive to false)
  Future<void> deleteRestaurant(String restaurantId) async {
    try {
      await _firestore.collection(_collection).doc(restaurantId).update({
        'isActive': false,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to delete restaurant: $e');
    }
  }

  /// Permanently delete restaurant (use with caution)
  Future<void> permanentlyDeleteRestaurant(String restaurantId) async {
    try {
      await _firestore.collection(_collection).doc(restaurantId).delete();
    } catch (e) {
      throw Exception('Failed to permanently delete restaurant: $e');
    }
  }

  /// Toggle restaurant open/close status
  Future<void> toggleRestaurantStatus(String restaurantId, bool isOpen) async {
    try {
      await _firestore.collection(_collection).doc(restaurantId).update({
        'isOpen': isOpen,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to toggle restaurant status: $e');
    }
  }

  /// Increment queue count
  Future<void> incrementQueueCount(String restaurantId) async {
    try {
      await _firestore.collection(_collection).doc(restaurantId).update({
        'queueCount': FieldValue.increment(1),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to increment queue count: $e');
    }
  }

  /// Decrement queue count
  Future<void> decrementQueueCount(String restaurantId) async {
    final docRef = _firestore.collection('restaurants').doc(restaurantId);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(docRef);
      if (!snapshot.exists) return;

      // ดึงค่าปัจจุบันมาเช็ค
      int currentCount = snapshot.data()?['queueCount'] ?? 0;

      // ถ้ามากกว่า 0 ถึงจะลดได้ ถ้าเป็น 0 อยู่แล้วให้คงที่ไว้
      int newCount = currentCount > 0 ? currentCount - 1 : 0;

      transaction.update(docRef, {'queueCount': newCount});
    });
  }

  /// Update restaurant rating and review count
  Future<void> updateRestaurantRating(
    String restaurantId,
    double newRating,
    int totalReviews,
  ) async {
    try {
      await _firestore.collection(_collection).doc(restaurantId).update({
        'rating': newRating,
        'totalReviews': totalReviews,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to update restaurant rating: $e');
    }
  }

  /// Update restaurant profile (name, description, image, etc.)
  Future<void> updateRestaurantProfile({
    required String restaurantId,
    String? name,
    String? description,
    String? coverImage,
    String? logoUrl,
    String? phoneNumber,
    String? location,
    int? preparationTime,
  }) async {
    try {
      final Map<String, dynamic> updates = {
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (name != null) updates['name'] = name;
      if (description != null) updates['description'] = description;
      if (coverImage != null) updates['coverImage'] = coverImage;
      if (logoUrl != null) updates['logoUrl'] = logoUrl;
      if (phoneNumber != null) updates['phoneNumber'] = phoneNumber;
      if (location != null) updates['location'] = location;
      if (preparationTime != null) updates['preparationTime'] = preparationTime;

      await _firestore
          .collection(_collection)
          .doc(restaurantId)
          .update(updates);
    } catch (e) {
      throw Exception('Failed to update restaurant profile: $e');
    }
  }

  /// Get restaurant statistics
  Future<Map<String, dynamic>> getRestaurantStats(String restaurantId) async {
    try {
      final restaurant = await getRestaurantById(restaurantId);
      if (restaurant == null) {
        throw Exception('Restaurant not found');
      }

      // Get total orders count (you'll need to implement this in OrderService)
      // For now, returning basic stats
      return {
        'rating': restaurant.rating,
        'totalReviews': restaurant.reviewCount,
        'queueCount': restaurant.queueCount,
        'isOpen': restaurant.isOpen,
        'isActive': restaurant.isActive,
      };
    } catch (e) {
      throw Exception('Failed to get restaurant stats: $e');
    }
  }

  /// Stream restaurant data (real-time updates)
  Stream<RestaurantModel?> streamRestaurant(String restaurantId) {
    return _firestore.collection(_collection).doc(restaurantId).snapshots().map(
      (doc) {
        if (doc.exists) {
          return RestaurantModel.fromFirestore(doc);
        }
        return null;
      },
    );
  }

  /// Stream active restaurants (real-time updates)
  Stream<List<RestaurantModel>> streamActiveRestaurants() {
    return _firestore
        .collection(_collection)
        .where('status', isEqualTo: 'active')
        .snapshots()
        .map((snapshot) {
          final restaurants = snapshot.docs
              .map((doc) => RestaurantModel.fromFirestore(doc))
              .toList();
          // Sort by rating on client side (no index needed)
          restaurants.sort((a, b) => b.rating.compareTo(a.rating));
          return restaurants;
        });
  }

  /// Stream restaurants by owner
  Stream<List<RestaurantModel>> streamRestaurantsByOwner(String ownerId) {
    return _firestore
        .collection(_collection)
        .where('ownerId', isEqualTo: ownerId)
        .snapshots()
        .map((snapshot) {
          final restaurants = snapshot.docs
              .map((doc) => RestaurantModel.fromFirestore(doc))
              .toList();
          // Sort by createdAt on client side (no index needed)
          restaurants.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return restaurants;
        });
  }

  /// อัปเดต FCM Token สำหรับร้านค้า
  Future<void> updateFCMToken(String restaurantId, String token) async {
    try {
      await _firestore.collection(_collection).doc(restaurantId).update({
        'fcmToken': token,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      print("✅ Restaurant FCM Token updated successfully");
    } catch (e) {
      print("❌ Error updating restaurant token: $e");
    }
  }
}
