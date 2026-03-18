import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:final_project_69/models/review_model.dart';
import 'package:flutter/material.dart';
import '../../services/user_service.dart';
import '../../models/user_model.dart';
import '../../constants/colors.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({Key? key}) : super(key: key);

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final UserService _userService = UserService();

  // ค้นหา - จัดการผู้ใช้
  final TextEditingController _userSearchController = TextEditingController();
  String _userSearchText = '';

  // ค้นหา - จัดการรีวิว
  final TextEditingController _reviewSearchController = TextEditingController();
  String _reviewSearchText = '';
  DateTime? _reviewFilterDate;

  @override
  void dispose() {
    _userSearchController.dispose();
    _reviewSearchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Admin Dashboard'),
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.textOnPrimary,
          elevation: 4,
          centerTitle: true,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.logout, color: AppColors.textOnPrimary),
              tooltip: 'ออกจากระบบ',
              onPressed: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('ออกจากระบบ'),
                    content: const Text('คุณต้องการออกจากระบบใช่หรือไม่?'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text('ยกเลิก'),
                      ),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.error,
                        ),
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text(
                          'ออกจากระบบ',
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                );
                if (confirm == true) {
                  // TODO: Uncomment if using FirebaseAuth
                  // await FirebaseAuth.instance.signOut();
                  Navigator.of(
                    context,
                  ).pushNamedAndRemoveUntil('/login', (route) => false);
                }
              },
            ),
          ],
          bottom: const TabBar(
            indicatorColor: AppColors.secondary,
            labelColor: AppColors.secondary,
            unselectedLabelColor: AppColors.textOnPrimary,
            tabs: [
              Tab(icon: Icon(Icons.store), text: 'อนุมัติร้านค้า'),
              Tab(icon: Icon(Icons.people), text: 'จัดการผู้ใช้'),
              Tab(icon: Icon(Icons.reviews), text: 'จัดการรีวิวร้านค้า'),
            ],
          ),
        ),
        backgroundColor: AppColors.background,
        body: TabBarView(
          children: [
            _buildApprovalTab(),
            _buildManagementTab(),
            _buildReviewTab(),
          ],
        ),
      ),
    );
  }

  // แท็บจัดการรีวิวร้านค้า
  // ว่าง = จัดกลุ่มตามร้าน, พิมพ์ = flat list ค้นหาชื่อร้าน+comment
  Widget _buildReviewTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _reviewSearchController,
                  decoration: InputDecoration(
                    hintText: 'ค้นหาชื่อร้านค้า หรือ เนื้อหารีวิว...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _reviewSearchText.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _reviewSearchController.clear();
                              setState(() => _reviewSearchText = '');
                            },
                          )
                        : null,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      vertical: 0,
                      horizontal: 12,
                    ),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  onChanged: (v) => setState(() => _reviewSearchText = v),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _reviewFilterDate ?? DateTime.now(),
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now(),
                    helpText: 'กรองตามวันที่รีวิว',
                  );
                  if (picked != null)
                    setState(() => _reviewFilterDate = picked);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: _reviewFilterDate != null
                        ? AppColors.primary
                        : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade400),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.calendar_today,
                        size: 18,
                        color: _reviewFilterDate != null
                            ? Colors.white
                            : Colors.grey,
                      ),
                      if (_reviewFilterDate != null) ...[
                        const SizedBox(width: 4),
                        Text(
                          '${_reviewFilterDate!.day}/${_reviewFilterDate!.month}/${_reviewFilterDate!.year}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 4),
                        GestureDetector(
                          onTap: () => setState(() => _reviewFilterDate = null),
                          child: const Icon(
                            Icons.close,
                            size: 16,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _reviewSearchText.isNotEmpty
              ? _buildReviewFlatList()
              : _buildReviewGrouped(),
        ),
      ],
    );
  }

  /// Flat list: ค้นหาจากทุกรีวิว กรองตามชื่อร้าน หรือ comment
  Widget _buildReviewFlatList() {
    return FutureBuilder<QuerySnapshot>(
      future: FirebaseFirestore.instance.collection('restaurants').get(),
      builder: (context, restSnap) {
        if (restSnap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        // สร้าง map: restaurantId → restaurantName
        final nameMap = <String, String>{};
        for (final doc in (restSnap.data?.docs ?? [])) {
          final d = doc.data() as Map<String, dynamic>?;
          nameMap[doc.id] = (d?['restaurantName'] ?? '').toString();
        }

        return StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance.collection('reviews').snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError)
              return const Center(child: Text('เกิดข้อผิดพลาด'));
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            final q = _reviewSearchText.toLowerCase();
            final filtered = snapshot.data!.docs.where((doc) {
              final d = doc.data() as Map<String, dynamic>?;
              final comment = (d?['comment'] ?? '').toString().toLowerCase();
              // ค้นหาชื่อร้านจาก map (ใช้ restaurantId เพื่อ lookup)
              final restaurantId = (d?['restaurantId'] ?? '').toString();
              final name = (nameMap[restaurantId] ?? '').toLowerCase();
              if (_reviewFilterDate != null) {
                final ts = d?['createdAt'];
                if (ts == null) return false;
                final dt = (ts as Timestamp).toDate();
                if (!(dt.year == _reviewFilterDate!.year &&
                    dt.month == _reviewFilterDate!.month &&
                    dt.day == _reviewFilterDate!.day))
                  return false;
              }
              return comment.contains(q) || name.contains(q);
            }).toList();

            if (filtered.isEmpty) {
              return const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.search_off, size: 48, color: Colors.grey),
                    SizedBox(height: 8),
                    Text(
                      'ไม่พบรีวิวที่ตรงกับคำค้นหา',
                      style: TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
              );
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 4),
                  child: Text(
                    'พบ ${filtered.length} รีวิว',
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(
                      vertical: 4,
                      horizontal: 12,
                    ),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final doc = filtered[index];
                      final review = Review.fromFirestore(doc);
                      final d = doc.data() as Map<String, dynamic>?;
                      final restaurantId = (d?['restaurantId'] ?? '')
                          .toString();
                      final restaurantName =
                          nameMap[restaurantId] ?? 'ไม่ทราบชื่อร้าน';
                      return Card(
                        margin: const EdgeInsets.symmetric(vertical: 5),
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.primary.withOpacity(
                                          0.1,
                                        ),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.restaurant,
                                            size: 13,
                                            color: AppColors.primary,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            restaurantName,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: AppColors.primary,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Row(
                                      children: [
                                        Text(
                                          review.customerName,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 1,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.secondary
                                                .withOpacity(0.1),
                                            borderRadius: BorderRadius.circular(
                                              6,
                                            ),
                                          ),
                                          child: Text(
                                            '⭐ ${review.rating.toStringAsFixed(1)}',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: AppColors.secondary,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (review.comment.isNotEmpty)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 4),
                                        child: _buildHighlightedComment(
                                          review.comment,
                                          q,
                                        ),
                                      ),
                                    Padding(
                                      padding: const EdgeInsets.only(top: 4),
                                      child: Text(
                                        'วันที่รีวิว: ${review.createdAt.day}/${review.createdAt.month}/${review.createdAt.year}',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: Colors.grey,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: AppColors.error,
                                  size: 22,
                                ),
                                tooltip: 'ลบรีวิวนี้',
                                onPressed: () async {
                                  final confirm = await showDialog<bool>(
                                    context: context,
                                    builder: (ctx) => AlertDialog(
                                      title: const Text('ลบรีวิว'),
                                      content: const Text(
                                        'คุณต้องการลบรีวิวนี้ใช่หรือไม่?',
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.pop(ctx, false),
                                          child: const Text('ยกเลิก'),
                                        ),
                                        ElevatedButton(
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: AppColors.error,
                                          ),
                                          onPressed: () =>
                                              Navigator.pop(ctx, true),
                                          child: const Text(
                                            'ลบรีวิว',
                                            style: TextStyle(
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                  if (confirm == true) {
                                    await FirebaseFirestore.instance
                                        .collection('reviews')
                                        .doc(review.id)
                                        .delete();
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        const SnackBar(
                                          content: Text('ลบรีวิวเรียบร้อย'),
                                          backgroundColor: AppColors.error,
                                        ),
                                      );
                                    }
                                  }
                                },
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  /// Grouped view: จัดกลุ่มตามร้าน พร้อม date filter
  Widget _buildReviewGrouped() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('restaurants').snapshots(),
      builder: (context, restSnapshot) {
        if (restSnapshot.hasError)
          return const Center(child: Text('เกิดข้อผิดพลาดในการโหลดร้านค้า'));
        if (restSnapshot.connectionState == ConnectionState.waiting)
          return const Center(child: CircularProgressIndicator());
        final allRestaurants = restSnapshot.data!.docs;
        if (allRestaurants.isEmpty)
          return const Center(child: Text('ยังไม่มีร้านค้าในระบบ'));

        return ListView.builder(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
          itemCount: allRestaurants.length,
          itemBuilder: (context, index) {
            final restDoc = allRestaurants[index];
            final restData = restDoc.data() as Map<String, dynamic>?;
            final restaurantName =
                restData?['restaurantName'] ?? 'ไม่พบชื่อร้าน';
            final restaurantId = restDoc.id;
            return Card(
              margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
              color: Colors.white,
              elevation: 3,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              child: ExpansionTile(
                title: Row(
                  children: [
                    Icon(Icons.restaurant, color: AppColors.primary, size: 22),
                    const SizedBox(width: 10),
                    Text(
                      restaurantName,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
                childrenPadding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 4,
                ),
                expandedCrossAxisAlignment: CrossAxisAlignment.start,
                expandedAlignment: Alignment.topLeft,
                subtitle: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('reviews')
                      .where('restaurantId', isEqualTo: restaurantId)
                      .snapshots(),
                  builder: (context, reviewSnapshot) {
                    final allDocs = reviewSnapshot.data?.docs ?? [];
                    final reviews = _reviewFilterDate == null
                        ? allDocs
                        : allDocs.where((r) {
                            final d = r.data() as Map<String, dynamic>?;
                            final ts = d?['createdAt'];
                            if (ts == null) return false;
                            final dt = (ts as Timestamp).toDate();
                            return dt.year == _reviewFilterDate!.year &&
                                dt.month == _reviewFilterDate!.month &&
                                dt.day == _reviewFilterDate!.day;
                          }).toList();
                    return Row(
                      children: [
                        Icon(
                          Icons.rate_review,
                          color: AppColors.secondary,
                          size: 18,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${reviews.length} รีวิว',
                          style: const TextStyle(
                            fontSize: 13,
                            color: Colors.black54,
                          ),
                        ),
                      ],
                    );
                  },
                ),
                children: [
                  StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('reviews')
                        .where('restaurantId', isEqualTo: restaurantId)
                        .snapshots(),
                    builder: (context, reviewSnapshot) {
                      if (reviewSnapshot.hasError)
                        return const Padding(
                          padding: EdgeInsets.all(16),
                          child: Text('เกิดข้อผิดพลาดในการโหลดรีวิว'),
                        );
                      if (reviewSnapshot.connectionState ==
                          ConnectionState.waiting) {
                        return const Padding(
                          padding: EdgeInsets.all(16),
                          child: Center(child: CircularProgressIndicator()),
                        );
                      }
                      final allReviewDocs = reviewSnapshot.data!.docs;
                      final reviews = _reviewFilterDate == null
                          ? allReviewDocs
                          : allReviewDocs.where((r) {
                              final d = r.data() as Map<String, dynamic>?;
                              final ts = d?['createdAt'];
                              if (ts == null) return false;
                              final dt = (ts as Timestamp).toDate();
                              return dt.year == _reviewFilterDate!.year &&
                                  dt.month == _reviewFilterDate!.month &&
                                  dt.day == _reviewFilterDate!.day;
                            }).toList();
                      if (reviews.isEmpty)
                        return const Padding(
                          padding: EdgeInsets.all(16),
                          child: Text('ยังไม่มีรีวิวสำหรับร้านนี้'),
                        );
                      return Column(
                        children: reviews.map((doc) {
                          final review = Review.fromFirestore(doc);
                          return Container(
                            margin: const EdgeInsets.symmetric(vertical: 4),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade50,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.grey.shade200),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Text(
                                            review.customerName,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 15,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppColors.secondary
                                                  .withOpacity(0.1),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              '⭐ ${review.rating.toStringAsFixed(1)}',
                                              style: const TextStyle(
                                                color: AppColors.secondary,
                                                fontWeight: FontWeight.bold,
                                                fontSize: 13,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      if (review.comment.isNotEmpty)
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            top: 4,
                                          ),
                                          child: Text(
                                            '"${review.comment}"',
                                            style: const TextStyle(
                                              fontSize: 14,
                                              fontStyle: FontStyle.italic,
                                              color: Colors.black87,
                                            ),
                                          ),
                                        ),
                                      Padding(
                                        padding: const EdgeInsets.only(top: 4),
                                        child: Text(
                                          'วันที่รีวิว: ${review.createdAt.day}/${review.createdAt.month}/${review.createdAt.year}',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    color: AppColors.error,
                                    size: 22,
                                  ),
                                  tooltip: 'ลบรีวิวนี้',
                                  onPressed: () async {
                                    final confirm = await showDialog<bool>(
                                      context: context,
                                      builder: (ctx) => AlertDialog(
                                        title: const Text('ลบรีวิว'),
                                        content: const Text(
                                          'คุณต้องการลบรีวิวนี้ใช่หรือไม่?',
                                        ),
                                        actions: [
                                          TextButton(
                                            onPressed: () =>
                                                Navigator.pop(ctx, false),
                                            child: const Text('ยกเลิก'),
                                          ),
                                          ElevatedButton(
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: AppColors.error,
                                            ),
                                            onPressed: () =>
                                                Navigator.pop(ctx, true),
                                            child: const Text(
                                              'ลบรีวิว',
                                              style: TextStyle(
                                                color: Colors.white,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                    if (confirm == true) {
                                      await FirebaseFirestore.instance
                                          .collection('reviews')
                                          .doc(review.id)
                                          .delete();
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          const SnackBar(
                                            content: Text('ลบรีวิวเรียบร้อย'),
                                            backgroundColor: AppColors.error,
                                          ),
                                        );
                                      }
                                    }
                                  },
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      );
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  /// Builds comment text with keyword highlighted in orange
  Widget _buildHighlightedComment(String comment, String keyword) {
    if (keyword.isEmpty) {
      return Text(
        '"$comment"',
        style: const TextStyle(fontSize: 13, fontStyle: FontStyle.italic),
      );
    }
    final lowerComment = comment.toLowerCase();
    final List<TextSpan> spans = [];
    int start = 0;
    while (true) {
      final idx = lowerComment.indexOf(keyword, start);
      if (idx == -1) {
        spans.add(TextSpan(text: comment.substring(start)));
        break;
      }
      if (idx > start) {
        spans.add(TextSpan(text: comment.substring(start, idx)));
      }
      spans.add(
        TextSpan(
          text: comment.substring(idx, idx + keyword.length),
          style: const TextStyle(
            backgroundColor: Color(0xFFFFCC80),
            color: Colors.deepOrange,
            fontWeight: FontWeight.bold,
          ),
        ),
      );
      start = idx + keyword.length;
    }
    return RichText(
      text: TextSpan(
        style: const TextStyle(
          fontSize: 13,
          fontStyle: FontStyle.italic,
          color: Colors.black87,
        ),
        children: spans,
      ),
    );
  }

  Widget _buildManagementTab() {
    return Column(
      children: [
        // Search bar อยู่นอก StreamBuilder เพื่อไม่ให้ TextField เสีย focus เมื่อพิมพ์
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
          child: TextField(
            controller: _userSearchController,
            decoration: InputDecoration(
              hintText: 'ค้นหาชื่อ, เบอร์โทร, อีเมล, ประเภทผู้ใช้...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _userSearchText.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _userSearchController.clear();
                        setState(() => _userSearchText = '');
                      },
                    )
                  : null,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              contentPadding: const EdgeInsets.symmetric(
                vertical: 0,
                horizontal: 12,
              ),
              filled: true,
              fillColor: Colors.white,
            ),
            onChanged: (v) => setState(() => _userSearchText = v),
          ),
        ),
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('users')
                .where('role', isNotEqualTo: 'admin')
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError)
                return const Center(child: Text('เกิดข้อผิดพลาด'));
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              final allUsers = snapshot.data!.docs;

              // กรองตาม search text (ชื่อ, เบอร์โทร, อีเมล, ประเภท)
              final users = _userSearchText.isEmpty
                  ? allUsers
                  : allUsers.where((doc) {
                      final user = UserModel.fromFirestore(doc);
                      final q = _userSearchText.toLowerCase();
                      return user.name.toLowerCase().contains(q) ||
                          user.phone.toLowerCase().contains(q) ||
                          user.email.toLowerCase().contains(q) ||
                          (user.userType == 'restaurant' &&
                              'ร้านค้า'.contains(q)) ||
                          (user.userType != 'restaurant' &&
                              'ลูกค้า'.contains(q));
                    }).toList();

              if (users.isEmpty) {
                return const Center(child: Text('ไม่พบผู้ใช้ที่ค้นหา'));
              }

              return ListView.builder(
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                itemCount: users.length,
                itemBuilder: (context, index) {
                  final user = UserModel.fromFirestore(users[index]);
                  return Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () {},
                      child: Card(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 8,
                        ),
                        color: Colors.white,
                        elevation: 3,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 14,
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              _buildSafeProfileImage(
                                user.profileImageUrl ?? '',
                                Icons.person,
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Flexible(
                                          child: Text(
                                            user.name,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 16,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: user.userType == 'restaurant'
                                                ? AppColors.primary.withOpacity(
                                                    0.08,
                                                  )
                                                : AppColors.secondary
                                                      .withOpacity(0.08),
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                          ),
                                          child: Row(
                                            children: [
                                              Icon(
                                                user.userType == 'restaurant'
                                                    ? Icons.store
                                                    : Icons.person,
                                                size: 14,
                                                color:
                                                    user.userType ==
                                                        'restaurant'
                                                    ? AppColors.primary
                                                    : AppColors.secondary,
                                              ),
                                              const SizedBox(width: 2),
                                              Text(
                                                user.userType == 'restaurant'
                                                    ? 'ร้านค้า'
                                                    : 'ลูกค้า',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color:
                                                      user.userType ==
                                                          'restaurant'
                                                      ? AppColors.primary
                                                      : AppColors.secondary,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        Container(
                                          width: 8,
                                          height: 8,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: user.isActive
                                                ? AppColors.success
                                                : AppColors.error,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          user.isActive
                                              ? 'ใช้งานได้'
                                              : 'ถูกระงับ',
                                          style: TextStyle(
                                            fontSize: 13,
                                            color: user.isActive
                                                ? AppColors.success
                                                : AppColors.error,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(
                                      Icons.edit,
                                      color: AppColors.primary,
                                      size: 22,
                                    ),
                                    tooltip: 'แก้ไขข้อมูล',
                                    onPressed: () => _showEditDialog(user),
                                  ),
                                  IconButton(
                                    icon: Icon(
                                      user.isActive
                                          ? Icons.block
                                          : Icons.check_circle,
                                      color: user.isActive
                                          ? AppColors.error
                                          : AppColors.success,
                                      size: 22,
                                    ),
                                    tooltip: user.isActive
                                        ? 'ระงับผู้ใช้'
                                        : 'ปลดระงับผู้ใช้',
                                    onPressed: () async {
                                      final willBlock = user.isActive;
                                      final confirm = await showDialog<bool>(
                                        context: context,
                                        builder: (ctx) => AlertDialog(
                                          title: Text(
                                            willBlock
                                                ? 'ระงับผู้ใช้'
                                                : 'ปลดระงับผู้ใช้',
                                          ),
                                          content: Text(
                                            willBlock
                                                ? 'คุณต้องการระงับบัญชี "${user.name}" ใช่หรือไม่?'
                                                : 'คุณต้องการปลดระงับบัญชี "${user.name}" ใช่หรือไม่?',
                                          ),
                                          actions: [
                                            TextButton(
                                              onPressed: () =>
                                                  Navigator.pop(ctx, false),
                                              child: const Text('ยกเลิก'),
                                            ),
                                            ElevatedButton(
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor: willBlock
                                                    ? AppColors.error
                                                    : AppColors.success,
                                              ),
                                              onPressed: () =>
                                                  Navigator.pop(ctx, true),
                                              child: Text(
                                                willBlock
                                                    ? 'ระงับ'
                                                    : 'ปลดระงับ',
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                      if (confirm == true) {
                                        await _userService
                                            .updateUserProfile(user.userId, {
                                              'isActive': !willBlock,
                                              'status': willBlock
                                                  ? 'suspended'
                                                  : 'active',
                                              'updatedAt': Timestamp.now(),
                                            });
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                willBlock
                                                    ? 'ระงับบัญชี "${user.name}" เรียบร้อย'
                                                    : 'ปลดระงับบัญชี "${user.name}" เรียบร้อย',
                                              ),
                                              backgroundColor: willBlock
                                                  ? AppColors.error
                                                  : AppColors.success,
                                            ),
                                          );
                                        }
                                      }
                                    },
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildApprovalTab() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('restaurants')
          .where('status', isEqualTo: 'pending')
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final docs = snapshot.data!.docs;
        if (docs.isEmpty) {
          return const Center(child: Text('ไม่มีร้านค้าที่รออนุมัติ'));
        }
        return ListView.builder(
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final doc = docs[index];
            final data = doc.data() as Map<String, dynamic>;
            final restaurantName = data['restaurantName'] ?? 'ไม่ระบุชื่อร้าน';
            final ownerName = data['ownerName'] ?? '-';
            final base64Image = data['restaurantImage'] ?? '';
            final phone = data['restaurantPhone'] ?? 'ไม่มีข้อมูลเบอร์โทร';
            String createdAt = '-';
            if (data['createdAt'] is Timestamp) {
              createdAt = (data['createdAt'] as Timestamp)
                  .toDate()
                  .toString()
                  .split(' ')[0];
            }

            return Card(
              color: AppColors.surface,
              elevation: 2,
              shadowColor: AppColors.shadowLight,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: ExpansionTile(
                title: Text(
                  restaurantName,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('เจ้าของร้าน: $ownerName'),
                    Text('เบอร์โทร: $phone'),
                  ],
                ),
                children: [
                  Container(
                    height: 200,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: AppColors.surfaceVariant,
                    ),
                    child: base64Image.isNotEmpty
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.memory(
                              base64Decode(base64Image),
                              height: 200,
                              width: double.infinity,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) =>
                                  Center(
                                    child: Icon(
                                      Icons.image_not_supported,
                                      size: 48,
                                      color: AppColors.error,
                                    ),
                                  ),
                            ),
                          )
                        : Center(
                            child: Icon(
                              Icons.image_not_supported,
                              size: 48,
                              color: AppColors.error,
                            ),
                          ),
                  ),
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'ชื่อเจ้าของร้าน: $ownerName',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'เบอร์โทรศัพท์: $phone',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'วันที่ส่งคำขอ: $createdAt',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.success,
                          foregroundColor: AppColors.textOnPrimary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 12,
                          ),
                        ),
                        icon: const Icon(Icons.check),
                        label: const Text('อนุมัติ'),
                        onPressed: () async {
                          // อนุมัติร้านค้า: อัปเดต status เป็น active ใน restaurants และ users
                          await FirebaseFirestore.instance
                              .collection('restaurants')
                              .doc(doc.id)
                              .update({
                                'status': 'active',
                                'isActive': true,
                              }); // ✅ เพิ่มบรรทัดนี้

                          await FirebaseFirestore.instance
                              .collection('users')
                              .doc(doc.id)
                              .update({'status': 'active', 'isActive': true});
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('อนุมัติร้านค้าเรียบร้อย'),
                              backgroundColor: AppColors.success,
                            ),
                          );
                        },
                      ),
                      const SizedBox(width: 16),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.error,
                          foregroundColor: AppColors.textOnPrimary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 12,
                          ),
                        ),
                        icon: const Icon(Icons.close),
                        label: const Text('ปฏิเสธ'),
                        onPressed: () async {
                          // ปฏิเสธร้านค้า: อัปเดต status เป็น rejected ใน restaurants และ users
                          await FirebaseFirestore.instance
                              .collection('restaurants')
                              .doc(doc.id)
                              .update({'status': 'rejected'});
                          await FirebaseFirestore.instance
                              .collection('users')
                              .doc(doc.id)
                              .update({'status': 'rejected'});
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('ปฏิเสธร้านค้าเรียบร้อย'),
                              backgroundColor: AppColors.error,
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showEditDialog(UserModel user) {
    final nameController = TextEditingController(text: user.name);
    final phoneController = TextEditingController(text: user.phone);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'แก้ไขข้อมูลผู้ใช้',
          style: TextStyle(color: AppColors.primary),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: 'ชื่อ'),
            ),
            TextField(
              controller: phoneController,
              decoration: const InputDecoration(labelText: 'เบอร์โทรศัพท์'),
              keyboardType: TextInputType.phone,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'ยกเลิก',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
          TextButton(
            onPressed: () async {
              final data = {
                'name': nameController.text.trim(),
                'phone': phoneController.text.trim(),
                'updatedAt': Timestamp.now(),
              };
              await _userService.updateUserProfile(user.userId, data);
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('แก้ไขข้อมูลเรียบร้อย'),
                  backgroundColor: AppColors.success,
                ),
              );
            },
            child: const Text(
              'บันทึก',
              style: TextStyle(color: AppColors.primary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSafeProfileImage(String base64, IconData fallbackIcon) {
    try {
      final bytes = base64Decode(base64);
      if (bytes.isEmpty) {
        return CircleAvatar(
          backgroundColor: AppColors.surfaceVariant,
          child: Icon(fallbackIcon, color: AppColors.primary),
        );
      }
      return CircleAvatar(backgroundImage: MemoryImage(bytes));
    } catch (_) {
      return CircleAvatar(
        backgroundColor: AppColors.surfaceVariant,
        child: Icon(fallbackIcon, color: AppColors.primary),
      );
    }
  }
}
