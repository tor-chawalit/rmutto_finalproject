import 'package:final_project_69/models/order_model.dart';
import 'package:flutter/material.dart';
import '../../constants/colors.dart';
import '../../models/review_model.dart';
import '../../services/review_service.dart';
import '../../models/order_item_model.dart';
import '../../services/order_service.dart';

class ReviewListScreen extends StatelessWidget {
  final String restaurantId;
  const ReviewListScreen({super.key, required this.restaurantId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('รีวิวทั้งหมด'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<List<Review>>(
        stream: ReviewService().streamReviewsByRestaurant(restaurantId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return Center(
              child: Text(
                'ยังไม่มีรีวิวสำหรับร้านนี้',
                style: TextStyle(fontSize: 18, color: AppColors.textSecondary),
              ),
            );
          }
          final reviews = snapshot.data!;
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: reviews.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final review = reviews[index];
              return FutureBuilder<Order?>(
                future: OrderService().getOrderById(review.orderId),
                builder: (context, orderSnapshot) {
                  String menuName = '';
                  if (orderSnapshot.hasData && orderSnapshot.data != null) {
                    final order = orderSnapshot.data!;
                    // หา OrderItem ที่ตรงกับรีวิว (ถ้ารีวิว 1 เมนูต่อ 1 ออเดอร์)
                    if (order.items.isNotEmpty) {
                      // ถ้ามีหลายเมนูในออเดอร์ อาจต้องใช้ review.menuItemId ถ้ามี
                      menuName = order.items.first.menuItemName;
                    }
                  }
                  return Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.04),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: AppColors.primary.withOpacity(
                                0.1,
                              ),
                              child: const Icon(
                                Icons.person,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    review.customerName,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  if (menuName.isNotEmpty)
                                    Text(
                                      menuName,
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            Row(
                              children: List.generate(
                                review.starCount,
                                (i) => Icon(
                                  Icons.star,
                                  color: Colors.amber.shade700,
                                  size: 18,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        if (review.comment.isNotEmpty)
                          Text(
                            review.comment,
                            style: TextStyle(
                              fontSize: 15,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        const SizedBox(height: 6),
                        Text(
                          _formatDate(review.createdAt),
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[500],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  String _formatDate(DateTime date) {
    const months = [
      '',
      'ม.ค.',
      'ก.พ.',
      'มี.ค.',
      'เม.ย.',
      'พ.ค.',
      'มิ.ย.',
      'ก.ค.',
      'ส.ค.',
      'ก.ย.',
      'ต.ค.',
      'พ.ย.',
      'ธ.ค.',
    ];
    return '${date.day} ${months[date.month]} ${date.year + 543}';
  }
}
