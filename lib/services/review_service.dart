import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/review_model.dart';
import 'restaurant_service.dart';

class ReviewService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final String _collection = 'reviews';
  final RestaurantService _restaurantService = RestaurantService();

  /// Create a new review
  Future<String> createReview(Review review) async {
    try {
      final docRef = _firestore.collection(_collection).doc();
      final newReview = review.copyWith(id: docRef.id);
      await docRef.set(newReview.toFirestore());

      // Update restaurant rating
      await _updateRestaurantRating(review.restaurantId);

      return docRef.id;
    } catch (e) {
      throw Exception('Failed to create review: $e');
    }
  }

  /// Get review by ID
  Future<Review?> getReviewById(String reviewId) async {
    try {
      final doc = await _firestore.collection(_collection).doc(reviewId).get();
      if (doc.exists) {
        return Review.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      throw Exception('Failed to get review: $e');
    }
  }

  /// Get review by order ID
  Future<Review?> getReviewByOrderId(String orderId) async {
    try {
      final querySnapshot = await _firestore
          .collection(_collection)
          .where('orderId', isEqualTo: orderId)
          .limit(1)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        return Review.fromFirestore(querySnapshot.docs.first);
      }
      return null;
    } catch (e) {
      throw Exception('Failed to get review by order: $e');
    }
  }

  /// Get reviews by restaurant ID
  Future<List<Review>> getReviewsByRestaurant(String restaurantId) async {
    try {
      final querySnapshot = await _firestore
          .collection(_collection)
          .where('restaurantId', isEqualTo: restaurantId)
          .orderBy('createdAt', descending: true)
          .get();

      return querySnapshot.docs
          .map((doc) => Review.fromFirestore(doc))
          .toList();
    } catch (e) {
      throw Exception('Failed to get reviews by restaurant: $e');
    }
  }

  /// Get reviews by customer ID
  Future<List<Review>> getReviewsByCustomer(String customerId) async {
    try {
      final querySnapshot = await _firestore
          .collection(_collection)
          .where('customerId', isEqualTo: customerId)
          .orderBy('createdAt', descending: true)
          .get();

      return querySnapshot.docs
          .map((doc) => Review.fromFirestore(doc))
          .toList();
    } catch (e) {
      throw Exception('Failed to get reviews by customer: $e');
    }
  }

  /// Get reviews by rating (for restaurant)
  Future<List<Review>> getReviewsByRating(
    String restaurantId,
    double minRating,
  ) async {
    try {
      final querySnapshot = await _firestore
          .collection(_collection)
          .where('restaurantId', isEqualTo: restaurantId)
          .where('rating', isGreaterThanOrEqualTo: minRating)
          .orderBy('rating', descending: true)
          .orderBy('createdAt', descending: true)
          .get();

      return querySnapshot.docs
          .map((doc) => Review.fromFirestore(doc))
          .toList();
    } catch (e) {
      throw Exception('Failed to get reviews by rating: $e');
    }
  }

  /// Get positive reviews (rating >= 4.0)
  Future<List<Review>> getPositiveReviews(String restaurantId) async {
    return getReviewsByRating(restaurantId, 4.0);
  }

  /// Get recent reviews with limit
  Future<List<Review>> getRecentReviews(
    String restaurantId, {
    int limit = 10,
  }) async {
    try {
      final querySnapshot = await _firestore
          .collection(_collection)
          .where('restaurantId', isEqualTo: restaurantId)
          .orderBy('createdAt', descending: true)
          .limit(limit)
          .get();

      return querySnapshot.docs
          .map((doc) => Review.fromFirestore(doc))
          .toList();
    } catch (e) {
      throw Exception('Failed to get recent reviews: $e');
    }
  }

  /// Update review
  Future<void> updateReview(Review review) async {
    try {
      await _firestore.collection(_collection).doc(review.id).update({
        ...review.toFirestore(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // Update restaurant rating
      await _updateRestaurantRating(review.restaurantId);
    } catch (e) {
      throw Exception('Failed to update review: $e');
    }
  }

  /// Update review comment
  Future<void> updateReviewComment(String reviewId, String newComment) async {
    try {
      await _firestore.collection(_collection).doc(reviewId).update({
        'comment': newComment,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to update review comment: $e');
    }
  }

  /// Update review rating
  Future<void> updateReviewRating(String reviewId, double newRating) async {
    try {
      final review = await getReviewById(reviewId);
      if (review == null) {
        throw Exception('Review not found');
      }

      await _firestore.collection(_collection).doc(reviewId).update({
        'rating': newRating,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // Update restaurant rating
      await _updateRestaurantRating(review.restaurantId);
    } catch (e) {
      throw Exception('Failed to update review rating: $e');
    }
  }

  /// Delete review
  Future<void> deleteReview(String reviewId) async {
    try {
      final review = await getReviewById(reviewId);
      if (review == null) {
        throw Exception('Review not found');
      }

      await _firestore.collection(_collection).doc(reviewId).delete();

      // Update restaurant rating
      await _updateRestaurantRating(review.restaurantId);
    } catch (e) {
      throw Exception('Failed to delete review: $e');
    }
  }

  /// Calculate average rating for restaurant
  Future<Map<String, dynamic>> calculateRestaurantRating(
    String restaurantId,
  ) async {
    try {
      final reviews = await getReviewsByRestaurant(restaurantId);

      if (reviews.isEmpty) {
        return {
          'averageRating': 0.0,
          'reviewCount': 0,
          'ratingDistribution': {'5': 0, '4': 0, '3': 0, '2': 0, '1': 0},
        };
      }

      final totalRating = reviews.fold(
        0.0,
        (sum, review) => sum + review.rating,
      );
      final averageRating = totalRating / reviews.length;

      // Calculate rating distribution
      final distribution = <String, int>{
        '5': reviews.where((r) => r.rating >= 4.5).length,
        '4': reviews.where((r) => r.rating >= 3.5 && r.rating < 4.5).length,
        '3': reviews.where((r) => r.rating >= 2.5 && r.rating < 3.5).length,
        '2': reviews.where((r) => r.rating >= 1.5 && r.rating < 2.5).length,
        '1': reviews.where((r) => r.rating < 1.5).length,
      };

      return {
        'averageRating': double.parse(averageRating.toStringAsFixed(1)),
        'reviewCount': reviews.length,
        'ratingDistribution': distribution,
      };
    } catch (e) {
      throw Exception('Failed to calculate restaurant rating: $e');
    }
  }

  /// Update restaurant rating and review count
  Future<void> _updateRestaurantRating(String restaurantId) async {
    try {
      // ดึงรีวิวทั้งหมดของร้านนี้มาคำนวณใหม่
      final querySnapshot = await _firestore
          .collection(_collection)
          .where('restaurantId', isEqualTo: restaurantId)
          .get();

      if (querySnapshot.docs.isEmpty) return;

      double totalRating = 0;
      for (var doc in querySnapshot.docs) {
        // ใช้ num เพื่อความปลอดภัยของข้อมูล
        final r = (doc.data()['rating'] as num? ?? 0).toDouble();
        totalRating += r;
      }

      double averageRating = totalRating / querySnapshot.docs.length;

      // อัปเดตกลับไปที่ collection restaurants
      await _firestore.collection('restaurants').doc(restaurantId).update({
        'rating': double.parse(
          averageRating.toStringAsFixed(1),
        ), // เก็บเลขทศนิยม 1 ตำแหน่ง
        'reviewCount': querySnapshot.docs.length,
      });
    } catch (e) {
      print('Error updating rating: $e');
    }
  }

  /// Check if customer can review order
  Future<bool> canReviewOrder(String orderId, String customerId) async {
    try {
      // Check if review already exists
      final existingReview = await getReviewByOrderId(orderId);
      if (existingReview != null) {
        return false; // Already reviewed
      }

      // Check if order belongs to customer and is completed
      // You would need to add this check with OrderService
      return true;
    } catch (e) {
      throw Exception('Failed to check review eligibility: $e');
    }
  }

  /// Get restaurant review statistics
  Future<Map<String, dynamic>> getRestaurantReviewStats(
    String restaurantId,
  ) async {
    try {
      final reviews = await getReviewsByRestaurant(restaurantId);
      final stats = await calculateRestaurantRating(restaurantId);

      final positiveCount = reviews.where((r) => r.isPositive).length;
      final neutralCount = reviews.where((r) => r.isNeutral).length;
      final negativeCount = reviews.where((r) => r.isNegative).length;
      final withCommentsCount = reviews.where((r) => r.hasComment).length;

      return {
        ...stats,
        'positiveCount': positiveCount,
        'neutralCount': neutralCount,
        'negativeCount': negativeCount,
        'withCommentsCount': withCommentsCount,
      };
    } catch (e) {
      throw Exception('Failed to get review statistics: $e');
    }
  }

  /// Stream reviews by restaurant (real-time)
  Stream<List<Review>> streamReviewsByRestaurant(String restaurantId) {
    return _firestore
        .collection(_collection)
        .where('restaurantId', isEqualTo: restaurantId)
        .snapshots()
        .map((snapshot) {
          final reviews = snapshot.docs
              .map((doc) => Review.fromFirestore(doc))
              .toList();
          // Sort ในแอป (descending)
          reviews.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return reviews;
        });
  }

  /// Stream reviews by customer (real-time)
  Stream<List<Review>> streamReviewsByCustomer(String customerId) {
    return _firestore
        .collection(_collection)
        .where('customerId', isEqualTo: customerId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map((doc) => Review.fromFirestore(doc)).toList(),
        );
  }

  /// Stream single review (real-time)
  Stream<Review?> streamReview(String reviewId) {
    return _firestore.collection(_collection).doc(reviewId).snapshots().map((
      doc,
    ) {
      if (doc.exists) {
        return Review.fromFirestore(doc);
      }
      return null;
    });
  }
}
