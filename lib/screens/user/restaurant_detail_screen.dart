import 'package:flutter/material.dart';
import '../../constants/colors.dart';
import '../../models/restaurant_model.dart';
import '../../models/menu_item_model.dart';
import '../../models/modifier_model.dart';
import '../../models/modifier_group_model.dart';
import '../../models/order_item_model.dart';
import '../../services/menu_item_service.dart';
import '../../services/restaurant_service.dart';
import '../../services/cart_service.dart';
import '../../models/review_model.dart';
import '../../services/review_service.dart';
import 'cart_screen.dart';
import 'dart:convert';
import 'review_list_screen.dart';

class RestaurantDetailScreen extends StatefulWidget {
  final String restaurantId;

  const RestaurantDetailScreen({super.key, required this.restaurantId});

  @override
  State<RestaurantDetailScreen> createState() => _RestaurantDetailScreenState();
}

class _RestaurantDetailScreenState extends State<RestaurantDetailScreen> {
  // แสดงรีวิวล่าสุดใต้เมนูอาหาร
  Widget _buildReviewSection() {
    return StreamBuilder<List<Review>>(
      stream: ReviewService().streamReviewsByRestaurant(widget.restaurantId),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const SliverToBoxAdapter(child: SizedBox.shrink());
        }
        final review = snapshot.data!.first;
        return SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'รีวิวจากลูกค้า',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => ReviewListScreen(
                              restaurantId: widget.restaurantId,
                            ),
                          ),
                        );
                      },
                      child: const Text('ดูทั้งหมด'),
                    ),
                    // ...existing code...
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade200),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.02),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.account_circle,
                            size: 32,
                            color: Colors.grey[400],
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  review.customerName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                  ),
                                ),
                                Row(
                                  children: [
                                    ...List.generate(
                                      review.starCount,
                                      (i) => const Icon(
                                        Icons.star,
                                        color: Colors.amber,
                                        size: 18,
                                      ),
                                    ),
                                    ...List.generate(
                                      5 - review.starCount,
                                      (i) => const Icon(
                                        Icons.star_border,
                                        color: Colors.amber,
                                        size: 18,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      review.getRatingText(),
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey[600],
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          Text(
                            _formatDate(review.createdAt),
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[500],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (review.comment.isNotEmpty)
                        Text(
                          review.comment,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: Colors.grey[800]),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _formatDate(DateTime date) {
    // แสดงวันที่แบบย่อ เช่น 28 ก.พ. 2026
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

  final MenuItemService _menuItemService = MenuItemService();
  final RestaurantService _restaurantService = RestaurantService();
  final CartService _cartService = CartService();

  String _selectedCategory = 'all';
  RestaurantModel? _currentRestaurant; // Current restaurant for cart
  final Map<String, List<Modifier>> _selectedModifiers = {};
  int _itemQuantity = 1;
  String _specialInstructions = '';
  final TextEditingController _instructionsController = TextEditingController();

  final List<Map<String, String>> _menuCategories = [
    {'id': 'all', 'name': 'ทั้งหมด'},
    {'id': 'recommended', 'name': 'แนะนำ'},
    {'id': 'bestseller', 'name': 'เมนูขายดี'},
  ];

  @override
  void dispose() {
    _instructionsController.dispose();
    super.dispose();
  }

  int get _cartItemCount {
    return _cartService.totalQuantity;
  }

  double get _cartTotalAmount {
    return _cartService.totalAmount;
  }

  List<MenuItemModel> _filterMenuItems(List<MenuItemModel> items) {
    if (_selectedCategory == 'all') {
      return items;
    } else if (_selectedCategory == 'recommended') {
      return items.where((item) => item.isFeatured).toList();
    } else if (_selectedCategory == 'bestseller') {
      // Sort by orderCount and take top items
      final sortedItems = [...items];
      sortedItems.sort((a, b) => b.orderCount.compareTo(a.orderCount));
      return sortedItems.take(10).toList();
    }
    return items;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: StreamBuilder<RestaurantModel?>(
        stream: _restaurantService.streamRestaurant(widget.restaurantId),
        builder: (context, restaurantSnapshot) {
          if (restaurantSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (restaurantSnapshot.hasError) {
            return Center(
              child: Text('เกิดข้อผิดพลาด: ${restaurantSnapshot.error}'),
            );
          }

          final restaurant = restaurantSnapshot.data;
          if (restaurant == null) {
            return const Center(child: Text('ไม่พบข้อมูลร้าน'));
          }

          // Update current restaurant for cart
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && _currentRestaurant == null) {
              setState(() {
                _currentRestaurant = restaurant;
              });
            }
          });

          return StreamBuilder<List<MenuItemModel>>(
            stream: _menuItemService.streamAvailableMenuItems(
              widget.restaurantId,
            ),
            builder: (context, menuSnapshot) {
              if (menuSnapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (menuSnapshot.hasError) {
                return Center(
                  child: Text('เกิดข้อผิดพลาด: ${menuSnapshot.error}'),
                );
              }

              final allMenuItems = menuSnapshot.data ?? [];
              final filteredMenuItems = _filterMenuItems(allMenuItems);

              // คำนวณเหรียญทอง-เงิน-ทองแดง จาก top 3 ที่มียอดขาย > 0
              final sortedByOrders = [...allMenuItems]
                ..sort((a, b) => b.orderCount.compareTo(a.orderCount));
              final top3 = sortedByOrders
                  .where((i) => i.orderCount > 0)
                  .take(3)
                  .toList();
              final medalMap = <String, int>{
                for (var i = 0; i < top3.length; i++) top3[i].menuItemId: i + 1,
              };

              return CustomScrollView(
                slivers: [
                  _buildSliverAppBar(restaurant),
                  SliverToBoxAdapter(child: _buildRestaurantInfo(restaurant)),
                  SliverToBoxAdapter(child: _buildCategoryTabs()),
                  SliverPadding(
                    padding: const EdgeInsets.all(16),
                    sliver: filteredMenuItems.isEmpty
                        ? SliverToBoxAdapter(
                            child: Center(child: Text('ไม่มีเมนู...')),
                          )
                        : SliverGrid(
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 2,
                                  childAspectRatio: 0.75,
                                  crossAxisSpacing: 12,
                                  mainAxisSpacing: 12,
                                ),
                            delegate: SliverChildBuilderDelegate((
                              context,
                              index,
                            ) {
                              final item = filteredMenuItems[index];
                              return _buildMenuItem(
                                item,
                                medalRank: medalMap[item.menuItemId],
                              );
                            }, childCount: filteredMenuItems.length),
                          ),
                  ),
                  _buildReviewSection(),
                  const SliverToBoxAdapter(child: SizedBox(height: 120)),
                ],
              );
            },
          );
        },
      ),
      floatingActionButton: _buildViewCartButton(),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }

  Widget _buildSliverAppBar(RestaurantModel restaurant) {
    return SliverAppBar(
      expandedHeight: 200,
      pinned: true,
      backgroundColor: AppColors.primary,
      leading: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 8),
          ],
        ),
        child: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.primary),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      flexibleSpace: FlexibleSpaceBar(
        background: Stack(
          fit: StackFit.expand,
          children: [
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppColors.primary.withOpacity(0.8),
                    AppColors.secondary.withOpacity(0.9),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child:
                  restaurant.restaurantImage != null &&
                      restaurant.restaurantImage!.isNotEmpty
                  ? Image.memory(
                      base64Decode(restaurant.restaurantImage!),
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Center(
                          child: Icon(
                            Icons.restaurant,
                            size: 80,
                            color: Colors.white.withOpacity(0.5),
                          ),
                        );
                      },
                    )
                  : Center(
                      child: Icon(
                        Icons.restaurant,
                        size: 80,
                        color: Colors.white.withOpacity(0.5),
                      ),
                    ),
            ),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.transparent, Colors.black.withOpacity(0.7)],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRestaurantInfo(RestaurantModel restaurant) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
      ),
      transform: Matrix4.translationValues(0, -20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  restaurant.restaurantName,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  gradient: restaurant.isOpen
                      ? LinearGradient(
                          colors: [
                            Colors.green.shade400,
                            Colors.green.shade600,
                          ],
                        )
                      : LinearGradient(
                          colors: [Colors.grey.shade400, Colors.grey.shade600],
                        ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: (restaurant.isOpen ? Colors.green : Colors.grey)
                          .withOpacity(0.3),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Text(
                  restaurant.isOpen ? 'เปิดอยู่' : 'ปิดแล้ว',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            restaurant.description,
            style: TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _buildStatChip(
                icon: Icons.star_rounded,
                iconColor: Colors.amber.shade700,
                backgroundColor: Colors.amber.withOpacity(0.15),
                label: restaurant.ratingText,
                sublabel: '(${restaurant.reviewCount} รีวิว)',
              ),
              const SizedBox(width: 12),
              _buildStatChip(
                icon: Icons.people_rounded,
                iconColor: AppColors.secondary,
                backgroundColor: AppColors.secondary.withOpacity(0.1),
                label: '${restaurant.queueCount} คน',
                sublabel: 'คิวปัจจุบัน',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatChip({
    required IconData icon,
    required Color iconColor,
    required Color backgroundColor,
    required String label,
    required String sublabel,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(icon, size: 20, color: iconColor),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: iconColor,
              ),
              textAlign: TextAlign.center,
            ),
            Text(
              sublabel,
              style: TextStyle(
                fontSize: 10,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryTabs() {
    return Container(
      color: Colors.white,
      height: 60, // ลองเพิ่มจาก 50 เป็น 55 หรือ 60 เพื่อให้มีพื้นที่หายใจ
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: _menuCategories.map((category) {
            final isSelected = _selectedCategory == category['id'];
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: _buildCategoryChip(
                label: category['name']!,
                isSelected: isSelected,
                onTap: () {
                  setState(() {
                    _selectedCategory = category['id']!;
                  });
                },
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildCategoryChip({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          gradient: isSelected
              ? LinearGradient(
                  colors: [AppColors.primary, AppColors.secondary],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : null,
          color: isSelected ? null : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? Colors.transparent : Colors.grey.shade300,
            width: 1.5,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.primary.withOpacity(0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
            color: isSelected ? Colors.white : AppColors.textPrimary,
          ),
        ),
      ),
    );
  }

  Widget _buildMenuItem(MenuItemModel item, {int? medalRank}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 15,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () {
            // Always show dialog for menu details
            _showMenuCustomizationDialog(item);
          },
          child: SizedBox(
            height: 280,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  children: [
                    Container(
                      height: 120,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            AppColors.primary.withOpacity(0.2),
                            AppColors.secondary.withOpacity(0.3),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(20),
                          topRight: Radius.circular(20),
                        ),
                      ),
                      child:
                          (item.menuImage != null && item.menuImage!.isNotEmpty)
                          ? ClipRRect(
                              borderRadius: const BorderRadius.only(
                                topLeft: Radius.circular(20),
                                topRight: Radius.circular(20),
                              ),
                              child: Image.memory(
                                base64Decode(item.menuImage!),
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) {
                                  return Center(
                                    child: Icon(
                                      Icons.restaurant_menu,
                                      size: 50,
                                      color: AppColors.primary.withOpacity(0.3),
                                    ),
                                  );
                                },
                              ),
                            )
                          : (item.imageUrl != null && item.imageUrl!.isNotEmpty)
                          ? ClipRRect(
                              borderRadius: const BorderRadius.only(
                                topLeft: Radius.circular(20),
                                topRight: Radius.circular(20),
                              ),
                              child: Image.network(
                                item.imageUrl!,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) {
                                  return Center(
                                    child: Icon(
                                      Icons.restaurant_menu,
                                      size: 50,
                                      color: AppColors.primary.withOpacity(0.3),
                                    ),
                                  );
                                },
                              ),
                            )
                          : Center(
                              child: Icon(
                                Icons.restaurant_menu,
                                size: 50,
                                color: AppColors.primary.withOpacity(0.3),
                              ),
                            ),
                    ),
                    if (item.isFeatured || medalRank != null)
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            if (medalRank != null)
                              Container(
                                margin: const EdgeInsets.only(bottom: 4),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: medalRank == 1
                                      ? const Color(0xFFB8860B)
                                      : medalRank == 2
                                      ? const Color(0xFF708090)
                                      : const Color(0xFF8B4513),
                                  borderRadius: BorderRadius.circular(8),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.25),
                                      blurRadius: 4,
                                    ),
                                  ],
                                ),
                                child: Text(
                                  medalRank == 1
                                      ? '🥇 ขายดี 1'
                                      : medalRank == 2
                                      ? '🥈 ขายดี 2'
                                      : '🥉 ขายดี 3',
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            if (item.isFeatured)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.accent,
                                  borderRadius: BorderRadius.circular(8),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.2),
                                      blurRadius: 4,
                                    ),
                                  ],
                                ),
                                child: const Text(
                                  '⭐ แนะนำ',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ), // ปรับ padding ให้กระชับขึ้น,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          item.name,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.3,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          item.description,
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                            height: 1.3,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (item.orderCount > 0)
                          Row(
                            children: [
                              Icon(
                                Icons.local_fire_department,
                                size: 13,
                                color: Colors.orange.shade700,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                'ขายแล้ว ${item.orderCount}',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '฿${item.price.toStringAsFixed(0)}',
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primary,
                              ),
                            ),
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    AppColors.primary,
                                    AppColors.secondary,
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(10),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.primary.withOpacity(0.3),
                                    blurRadius: 8,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.add_rounded,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildViewCartButton() {
    if (_cartService.isEmpty) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.secondary],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.4),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            // TODO: Navigate to Cart Screen
            _showCartPreview();
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.shopping_cart_rounded,
                      color: Colors.white,
                      size: 24,
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'ดูตะกร้า ($_cartItemCount รายการ)',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
                Text(
                  '฿${_cartTotalAmount.toStringAsFixed(0)}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showMenuCustomizationDialog(MenuItemModel item) {
    setState(() {
      _itemQuantity = 1;
      _selectedModifiers.clear();
      _instructionsController.clear();
      _specialInstructions = '';
    });

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) {
          double totalPrice = item.price * _itemQuantity;
          _selectedModifiers.forEach((groupId, modifiers) {
            for (var modifier in modifiers) {
              totalPrice += modifier.price * _itemQuantity;
            }
          });

          bool canAddToCart = true;
          for (var group in item.modifierGroups) {
            if (group.isRequired) {
              final selectedCount = _selectedModifiers[group.id]?.length ?? 0;
              if (selectedCount < group.minSelection) {
                canAddToCart = false;
                break;
              }
            }
          }

          return Container(
            height: MediaQuery.of(context).size.height * 0.85,
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(24),
                topRight: Radius.circular(24),
              ),
            ),
            child: Column(
              children: [
                _buildDialogHeader(item, setModalState),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Show modifier groups if available
                        if (item.modifierGroups.isNotEmpty) ...[
                          const Text(
                            'ปรับแต่งเมนู',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ...item.modifierGroups.map((group) {
                            return _buildModifierGroup(group, setModalState);
                          }).toList(),
                        ] else ...[
                          // If no modifiers, show info message
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.blue.shade50,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.blue.shade200),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.info_outline,
                                  color: Colors.blue.shade700,
                                  size: 20,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    'เมนูนี้ไม่มีตัวเลือกเสริม',
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: Colors.blue.shade900,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        if (item.allowSpecialInstructions)
                          _buildSpecialInstructionsSection(setModalState),
                      ],
                    ),
                  ),
                ),
                _buildDialogFooter(
                  item,
                  totalPrice,
                  canAddToCart,
                  setModalState,
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildDialogHeader(MenuItemModel item, StateSetter setModalState) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Main info row
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Image
              Container(
                width: 90,
                height: 90,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppColors.primary.withOpacity(0.2),
                      AppColors.secondary.withOpacity(0.3),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: (item.menuImage != null && item.menuImage!.isNotEmpty)
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Image.memory(
                          base64Decode(item.menuImage!),
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return Icon(
                              Icons.restaurant_menu,
                              size: 40,
                              color: AppColors.primary.withOpacity(0.3),
                            );
                          },
                        ),
                      )
                    : (item.imageUrl != null && item.imageUrl!.isNotEmpty)
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Image.network(
                          item.imageUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return Icon(
                              Icons.restaurant_menu,
                              size: 40,
                              color: AppColors.primary.withOpacity(0.3),
                            );
                          },
                        ),
                      )
                    : Icon(
                        Icons.restaurant_menu,
                        size: 40,
                        color: AppColors.primary.withOpacity(0.3),
                      ),
              ),
              const SizedBox(width: 16),

              // Details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.name,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.5,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.pop(context),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '฿${item.price.toStringAsFixed(0)}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                    if (item.orderCount > 0) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(
                            Icons.local_fire_department,
                            size: 14,
                            color: Colors.orange.shade700,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'ขายแล้ว ${item.orderCount} ครั้ง',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),

          // Description
          if (item.description.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                item.description,
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                  height: 1.5,
                ),
              ),
            ),
          ],

          // Featured badge
          if (item.isFeatured) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.accent,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                '⭐ แนะนำ',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildModifierGroup(ModifierGroup group, StateSetter setModalState) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border, width: 1.5),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: group.isRequired,
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          title: Row(
            children: [
              Expanded(
                child: Text(
                  group.name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (group.isRequired)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'จำเป็น',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
            ],
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              group.allowMultiple
                  ? 'เลือก ${group.minSelection}-${group.maxSelection} รายการ'
                  : 'เลือก 1 รายการ',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
          ),
          children: [
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: group.modifiers.map((modifier) {
                  if (!modifier.available) return const SizedBox.shrink();

                  final isSelected =
                      _selectedModifiers[group.id]?.any(
                        (m) => m.id == modifier.id,
                      ) ??
                      false;

                  return InkWell(
                    onTap: () {
                      setModalState(() {
                        if (!_selectedModifiers.containsKey(group.id)) {
                          _selectedModifiers[group.id] = [];
                        }

                        if (group.allowMultiple) {
                          if (isSelected) {
                            _selectedModifiers[group.id]!.removeWhere(
                              (m) => m.id == modifier.id,
                            );
                          } else {
                            if (_selectedModifiers[group.id]!.length <
                                group.maxSelection) {
                              _selectedModifiers[group.id]!.add(modifier);
                            }
                          }
                        } else {
                          // Single-select: toggle ได้ถ้ากดซ้ำ (และไม่ required)
                          if (isSelected && !group.isRequired) {
                            _selectedModifiers[group.id] = [];
                          } else {
                            _selectedModifiers[group.id] = [modifier];
                          }
                        }
                      });
                    },
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.primary.withOpacity(0.05)
                            : Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected
                              ? AppColors.primary
                              : Colors.transparent,
                          width: 2,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            isSelected
                                ? (group.allowMultiple
                                      ? Icons.check_box_rounded
                                      : Icons.radio_button_checked_rounded)
                                : (group.allowMultiple
                                      ? Icons.check_box_outline_blank_rounded
                                      : Icons.radio_button_unchecked_rounded),
                            color: isSelected
                                ? AppColors.primary
                                : Colors.grey.shade400,
                            size: 24,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              modifier.name,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: isSelected
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                                color: isSelected
                                    ? AppColors.primary
                                    : AppColors.textPrimary,
                              ),
                            ),
                          ),
                          if (modifier.price > 0)
                            Text(
                              '+฿${modifier.price.toStringAsFixed(0)}',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: isSelected
                                    ? AppColors.primary
                                    : AppColors.textSecondary,
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSpecialInstructionsSection(StateSetter setModalState) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border, width: 1.5),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          title: const Text(
            'หมายเหตุเพิ่มเติม',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'ระบุความต้องการพิเศษ (ถ้ามี)',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
          ),
          children: [
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                controller: _instructionsController,
                maxLines: 4,
                maxLength: 200,
                onChanged: (value) {
                  setModalState(() {
                    _specialInstructions = value;
                  });
                },
                decoration: InputDecoration(
                  hintText: 'เช่น ไม่ใส่ผักชี, น้ำแข็งน้อย...',
                  hintStyle: TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary.withOpacity(0.6),
                  ),
                  filled: true,
                  fillColor: Colors.grey.shade50,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.all(16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDialogFooter(
    MenuItemModel item,
    double totalPrice,
    bool canAddToCart,
    StateSetter setModalState,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 20,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            Container(
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.border, width: 1.5),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.remove_rounded),
                    onPressed: _itemQuantity > 1
                        ? () {
                            setModalState(() {
                              _itemQuantity--;
                            });
                          }
                        : null,
                    color: AppColors.primary,
                  ),
                  Container(
                    constraints: const BoxConstraints(minWidth: 30),
                    child: Text(
                      '$_itemQuantity',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.add_rounded),
                    onPressed: () {
                      setModalState(() {
                        _itemQuantity++;
                      });
                    },
                    color: AppColors.primary,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Opacity(
                opacity: canAddToCart ? 1.0 : 0.5,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.primary, AppColors.secondary],
                    ),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: canAddToCart
                        ? [
                            BoxShadow(
                              color: AppColors.primary.withOpacity(0.4),
                              blurRadius: 12,
                              offset: const Offset(0, 6),
                            ),
                          ]
                        : null,
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: canAddToCart
                          ? () {
                              if (_currentRestaurant == null) return;

                              final selectedModifiersList = _selectedModifiers
                                  .values
                                  .expand((list) => list)
                                  .toList();
                              _addToCart(
                                item,
                                selectedModifiersList,
                                _specialInstructions,
                                _currentRestaurant!,
                              );
                              Navigator.pop(context);
                            }
                          : null,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 16,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Row(
                              children: [
                                Icon(
                                  Icons.shopping_cart_rounded,
                                  color: Colors.white,
                                  size: 22,
                                ),
                                SizedBox(width: 10),
                                Text(
                                  'ใส่ตะกร้า',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              '฿${totalPrice.toStringAsFixed(0)}',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _addToCart(
    MenuItemModel item,
    List<Modifier> selectedModifiers,
    String specialInstructions,
    RestaurantModel restaurant,
  ) {
    // Generate unique ID for OrderItem
    final id = '${DateTime.now().millisecondsSinceEpoch}_${item.menuItemId}';

    final orderItem = OrderItem(
      id: id,
      menuItemId: item.menuItemId,
      menuItemName: item.name,
      basePrice: item.price,
      selectedModifiers: selectedModifiers,
      quantity: _itemQuantity,
      specialInstructions: specialInstructions,
    );

    try {
      // สลับลำดับ parameter ให้ restaurant อยู่หน้า orderItem
      _cartService.addItem(restaurant!, orderItem);
      setState(() {});
      _showAddToCartSnackbar(item.name);
    } catch (e) {
      _showCartConflictDialog(e.toString(), orderItem, restaurant!);
    }
  }

  void _showAddToCartSnackbar(String itemName) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(child: Text('เพิ่ม "$itemName" ลงตะกร้าแล้ว')),
          ],
        ),
        backgroundColor: Colors.green.shade600,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showCartPreview() {
    // Navigate to Cart Screen instead of modal
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const CartScreen()),
    ).then((_) {
      // Refresh UI when coming back from cart
      setState(() {});
    });
  }

  void _showCartConflictDialog(
    String error,
    OrderItem newItem,
    RestaurantModel newRestaurant,
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('ตะกร้ามีสินค้าจากร้านอื่น'),
        content: Text(
          'ตะกร้าของคุณมีสินค้าจากร้านอื่นอยู่แล้ว\nต้องการล้างตะกร้าและเพิ่มสินค้าจากร้านนี้หรือไม่?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('ยกเลิก'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _cartService.clearCart();
              // สลับลำดับตรงนี้ด้วย
              _cartService.addItem(newRestaurant, newItem);
              setState(() {});
              _showAddToCartSnackbar(newItem.menuItemName);
            },
            child: const Text('ล้างตะกร้าและเพิ่มใหม่'),
          ),
        ],
      ),
    );
  }
}
