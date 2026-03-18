// import 'dart:convert';
// import 'package:image_picker/image_picker.dart';
// import 'package:http/http.dart' as http;
// import 'package:http_parser/http_parser.dart'; // สำหรับระบุชนิดไฟล์
// import 'package:flutter/material.dart';
// import '../../constants/colors.dart';
// import '../../models/order_model.dart';
// import '../../services/order_service.dart';
// import 'package:thaiqr/thaiqr.dart';
// import '../../services/user_service.dart';

// class OrderDetailScreen extends StatefulWidget {
//   final String orderId;

//   const OrderDetailScreen({super.key, required this.orderId});

//   @override
//   State<OrderDetailScreen> createState() => _OrderDetailScreenState();
// }

// class _OrderDetailScreenState extends State<OrderDetailScreen> {
//   bool _isVerifying = false;

//   Future<void> _pickAndVerifySlip(Order order) async {
//     if (_isVerifying) return;
//     setState(() => _isVerifying = true);

//     try {
//       final picker = ImagePicker();
//       final pickedFile = await picker.pickImage(source: ImageSource.gallery);

//       if (pickedFile == null) {
//         setState(() => _isVerifying = false);
//         return;
//       }

//       final bytes = await pickedFile.readAsBytes();
//       final uri = Uri.parse('https://api-da5v.onrender.com/verify-slip');
//       final request = http.MultipartRequest('POST', uri);

//       // แก้จุดที่โค้ดขาดหายไป:
//       request.files.add(
//         http.MultipartFile.fromBytes(
//           'file',
//           bytes,
//           filename: pickedFile.name,
//           contentType: MediaType('image', 'jpeg'),
//         ),
//       );

//       final streamedResponse = await request.send();
//       final response = await http.Response.fromStream(streamedResponse);

//       if (response.statusCode >= 200 || response.statusCode < 300) {
//         final result = json.decode(response.body);
//         if (result['success'] == true) {
//           final data = result['data'];
//           double slipAmount = double.tryParse(data['amount'].toString()) ?? 0.0;

//           if (slipAmount >= order.calculateTotalAmount()) {
//             // ยืนยันผ่าน Firebase
//             final OrderService orderService = OrderService();
//             await orderService.confirmPaymentAfterVerify(
//               orderId: order.id,
//               restaurantId: order.restaurantId,
//               transRef: data['transRef'].toString(),
//             );
//             _showSuccessDialog("สำเร็จ", "ชำระเงินเรียบร้อย");
//           } else {
//             _showErrorDialog(
//               "ยอดเงินไม่ถูกต้อง",
//               "ในสลิปมียอดแค่ ฿$slipAmount",
//             );
//           }
//         } else {
//           _showErrorDialog("ไม่ผ่าน", result['message']);
//         }
//       } else {
//         _showErrorDialog(
//           "Error",
//           "Server ตอบกลับด้วยรหัส ${response.statusCode}",
//         );
//       }
//     } catch (e) {
//       _showErrorDialog("ข้อผิดพลาด", "เชื่อมต่อเซิร์ฟเวอร์ไม่ได้: $e");
//     } finally {
//       if (mounted) setState(() => _isVerifying = false);
//     }
//   }

//   void _showErrorDialog(String title, String message) {
//     showDialog(
//       context: context,
//       builder: (ctx) => AlertDialog(
//         title: Text(title),
//         content: Text(message),
//         actions: [
//           TextButton(
//             onPressed: () => Navigator.pop(ctx),
//             child: const Text("OK"),
//           ),
//         ],
//       ),
//     );
//   }

//   void _showSuccessDialog(String title, String message) {
//     showDialog(
//       context: context,
//       builder: (ctx) => AlertDialog(
//         title: Text(title, style: const TextStyle(color: Colors.green)),
//         content: Text(message),
//         actions: [
//           TextButton(
//             onPressed: () => Navigator.pop(ctx),
//             child: const Text("ตกลง"),
//           ),
//         ],
//       ),
//     );
//   }

//   final UserService _userService = UserService();
//   String? _restaurantPhone;
//   bool _isLoadingRestaurant = false;

//   Future<void> _fetchRestaurantPhone(String restaurantId) async {
//     if (!mounted) return;
//     setState(() {
//       _isLoadingRestaurant = true;
//     });
//     try {
//       final user = await _userService.getOwnerByRestaurantId(restaurantId);
//       if (!mounted) return;
//       if (user != null) {
//         setState(() {
//           _restaurantPhone = user.phone;
//           _isLoadingRestaurant = false;
//         });
//         print('✅ พบเบอร์ร้านค้า: $_restaurantPhone');
//       } else {
//         print('❌ ไม่พบเจ้าของร้านสำหรับ restaurantId = $restaurantId');
//         setState(() => _isLoadingRestaurant = false);
//       }
//     } catch (e) {
//       if (mounted) setState(() => _isLoadingRestaurant = false);
//     }
//   }

//   final OrderService _orderService = OrderService();
//   bool _isCancelling = false;

//   Future<void> _cancelOrder(Order order) async {
//     // Show confirmation dialog
//     final confirm = await showDialog<bool>(
//       context: context,
//       builder: (context) => AlertDialog(
//         title: const Text('ยกเลิกออเดอร์'),
//         content: const Text('คุณต้องการยกเลิกออเดอร์นี้ใช่หรือไม่?'),
//         actions: [
//           TextButton(
//             onPressed: () => Navigator.pop(context, false),
//             child: const Text('ไม่'),
//           ),
//           ElevatedButton(
//             onPressed: () => Navigator.pop(context, true),
//             style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
//             child: const Text('ใช่, ยกเลิก'),
//           ),
//         ],
//       ),
//     );

//     if (confirm != true) return;

//     // Ask for cancel reason
//     final reasonController = TextEditingController();
//     final reason = await showDialog<String>(
//       context: context,
//       builder: (context) => AlertDialog(
//         title: const Text('เหตุผลในการยกเลิก'),
//         content: TextField(
//           controller: reasonController,
//           decoration: const InputDecoration(
//             hintText: 'เช่น สั่งผิด, ต้องไปด่วน',
//             border: OutlineInputBorder(),
//           ),
//           maxLines: 3,
//         ),
//         actions: [
//           TextButton(
//             onPressed: () => Navigator.pop(context),
//             child: const Text('ยกเลิก'),
//           ),
//           ElevatedButton(
//             onPressed: () {
//               final text = reasonController.text.trim();
//               if (text.isNotEmpty) {
//                 Navigator.pop(context, text);
//               }
//             },
//             child: const Text('ยืนยัน'),
//           ),
//         ],
//       ),
//     );

//     if (reason == null || reason.isEmpty) return;

//     setState(() {
//       _isCancelling = true;
//     });

//     try {
//       await _orderService.cancelOrderByCustomer(widget.orderId, reason);

//       if (mounted) {
//         ScaffoldMessenger.of(context).showSnackBar(
//           const SnackBar(
//             content: Text('ยกเลิกออเดอร์สำเร็จ'),
//             backgroundColor: Colors.orange,
//           ),
//         );
//         Navigator.pop(context); // Go back to orders list
//       }
//     } catch (e) {
//       if (mounted) {
//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(
//             content: Text('เกิดข้อผิดพลาด: $e'),
//             backgroundColor: Colors.red,
//           ),
//         );
//       }
//     } finally {
//       if (mounted) {
//         setState(() {
//           _isCancelling = false;
//         });
//       }
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: AppColors.background,
//       appBar: AppBar(
//         title: const Text('รายละเอียดคำสั่งซื้อ'),
//         backgroundColor: Colors.white,
//         foregroundColor: AppColors.textPrimary,
//         iconTheme: const IconThemeData(color: AppColors.textPrimary),
//         elevation: 0,
//       ),
//       body: StreamBuilder<Order?>(
//         stream: _orderService.streamOrder(widget.orderId),
//         builder: (context, snapshot) {
//           if (snapshot.connectionState == ConnectionState.waiting) {
//             return const Center(child: CircularProgressIndicator());
//           }

//           if (snapshot.hasError) {
//             return Center(
//               child: Column(
//                 mainAxisAlignment: MainAxisAlignment.center,
//                 children: [
//                   Icon(Icons.error_outline, size: 64, color: AppColors.error),
//                   const SizedBox(height: 16),
//                   Text(
//                     'เกิดข้อผิดพลาด',
//                     style: TextStyle(
//                       fontSize: 18,
//                       fontWeight: FontWeight.bold,
//                       color: AppColors.textSecondary,
//                     ),
//                   ),
//                   const SizedBox(height: 8),
//                   Text(
//                     snapshot.error.toString(),
//                     style: TextStyle(fontSize: 14, color: AppColors.textLight),
//                     textAlign: TextAlign.center,
//                   ),
//                 ],
//               ),
//             );
//           }

//           final order = snapshot.data;
//           if (order == null) {
//             return Center(
//               child: Column(
//                 mainAxisAlignment: MainAxisAlignment.center,
//                 children: [
//                   Icon(
//                     Icons.shopping_bag_outlined,
//                     size: 64,
//                     color: Colors.grey.shade300,
//                   ),
//                   const SizedBox(height: 16),
//                   Text(
//                     'ไม่พบคำสั่งซื้อ',
//                     style: TextStyle(
//                       fontSize: 18,
//                       color: AppColors.textSecondary,
//                     ),
//                   ),
//                 ],
//               ),
//             );
//           }

//           // เรียก _fetchRestaurantPhone อย่างปลอดภัยด้วย addPostFrameCallback
//           if (_restaurantPhone == null && !_isLoadingRestaurant) {
//             Future.microtask(() => _fetchRestaurantPhone(order.restaurantId));
//           }

//           return SingleChildScrollView(
//             child: Column(
//               children: [
//                 // Modification notice
//                 if (order.isModified) _buildModificationNotice(order),

//                 // Status Timeline
//                 _buildStatusTimeline(order),

//                 // Order Details
//                 _buildOrderInfo(order),

//                 // Items List
//                 _buildItemsList(order),

//                 // Summary
//                 _buildSummary(order),

//                 // Cancel button
//                 if (order.canCancel())
//                   Container(
//                     margin: const EdgeInsets.all(16),
//                     width: double.infinity,
//                     child: OutlinedButton(
//                       onPressed: _isCancelling
//                           ? null
//                           : () => _cancelOrder(order),
//                       style: OutlinedButton.styleFrom(
//                         foregroundColor: Colors.red,
//                         side: const BorderSide(color: Colors.red),
//                         padding: const EdgeInsets.symmetric(vertical: 16),
//                       ),
//                       child: _isCancelling
//                           ? const SizedBox(
//                               height: 20,
//                               width: 20,
//                               child: CircularProgressIndicator(
//                                 strokeWidth: 2,
//                                 valueColor: AlwaysStoppedAnimation<Color>(
//                                   Colors.red,
//                                 ),
//                               ),
//                             )
//                           : const Text('ยกเลิกออเดอร์'),
//                     ),
//                   ),

//                 // Pay button
//                 if (order.isPendingPayment)
//                   Column(
//                     children: [
//                       Container(
//                         margin: const EdgeInsets.symmetric(
//                           horizontal: 16,
//                           vertical: 8,
//                         ),
//                         padding: const EdgeInsets.all(16),
//                         decoration: BoxDecoration(
//                           color: Colors.white,
//                           borderRadius: BorderRadius.circular(16),
//                           boxShadow: [
//                             BoxShadow(
//                               color: Colors.black.withOpacity(0.05),
//                               blurRadius: 10,
//                               offset: const Offset(0, 2),
//                             ),
//                           ],
//                         ),
//                         child: Column(
//                           children: [
//                             const Text(
//                               'สแกน QR เพื่อชำระเงิน',
//                               style: TextStyle(fontWeight: FontWeight.bold),
//                             ),
//                             const SizedBox(height: 45),
//                             if (_isLoadingRestaurant)
//                               const Padding(
//                                 padding: EdgeInsets.all(20.0),
//                                 child: CircularProgressIndicator(),
//                               )
//                             else if (_restaurantPhone != null &&
//                                 _restaurantPhone!.isNotEmpty)
//                               SizedBox(
//                                 width: 150,
//                                 height: 230,
//                                 child: ThaiQRWidget(
//                                   mobileOrId: _restaurantPhone!,
//                                   amount: order
//                                       .calculateTotalAmount()
//                                       .toStringAsFixed(2),
//                                   showHeader: true,
//                                 ),
//                               )
//                             else
//                               const Padding(
//                                 padding: EdgeInsets.all(20.0),
//                                 child: Text(
//                                   'ไม่พบเบอร์พร้อมเพย์ของร้านค้า\nกรุณาติดต่อร้านโดยตรง',
//                                   textAlign: TextAlign.center,
//                                   style: TextStyle(color: Colors.red),
//                                 ),
//                               ),
//                             const SizedBox(height: 12),
//                             Text(
//                               'ยอดชำระ: ฿${order.calculateTotalAmount().toStringAsFixed(2)}',
//                               style: const TextStyle(
//                                 fontSize: 18,
//                                 fontWeight: FontWeight.bold,
//                               ),
//                             ),
//                             const SizedBox(height: 16),
//                             ElevatedButton.icon(
//                               icon: _isVerifying
//                                   ? const SizedBox(
//                                       width: 20,
//                                       height: 20,
//                                       child: CircularProgressIndicator(
//                                         strokeWidth: 2,
//                                         color: Colors.white,
//                                       ),
//                                     )
//                                   : const Icon(
//                                       Icons.upload_file,
//                                       color: Colors.white,
//                                     ),
//                               label: Text(
//                                 _isVerifying
//                                     ? 'กำลังตรวจสอบ...'
//                                     : 'อัปโหลดสลิปยืนยัน',
//                               ),
//                               style: ElevatedButton.styleFrom(
//                                 backgroundColor: Colors.green,
//                                 foregroundColor: Colors.white,
//                                 minimumSize: const Size(180, 48),
//                               ),
//                               onPressed: _isVerifying
//                                   ? null
//                                   : () => _pickAndVerifySlip(order),
//                             ),
//                           ],
//                         ),
//                       ),
//                     ],
//                   ),

//                 const SizedBox(height: 100),
//               ],
//             ),
//           );
//         },
//       ),
//     );
//   }

//   Widget _buildModificationNotice(Order order) {
//     return Container(
//       margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
//       padding: const EdgeInsets.all(16),
//       decoration: BoxDecoration(
//         color: Colors.orange.shade50,
//         borderRadius: BorderRadius.circular(12),
//         border: Border.all(color: Colors.orange.shade300),
//       ),
//       child: Row(
//         children: [
//           Icon(Icons.info, color: Colors.orange.shade700, size: 24),
//           const SizedBox(width: 12),
//           Expanded(
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Text(
//                   'ออเดอร์มีการแก้ไข',
//                   style: TextStyle(
//                     fontSize: 14,
//                     fontWeight: FontWeight.bold,
//                     color: Colors.orange.shade900,
//                   ),
//                 ),
//                 const SizedBox(height: 4),
//                 Text(
//                   'ร้านได้ทำการยกเลิกบางรายการ กรุณาตรวจสอบรายการด้านล่าง',
//                   style: TextStyle(fontSize: 12, color: Colors.orange.shade800),
//                 ),
//               ],
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildStatusTimeline(Order order) {
//     return Container(
//       margin: const EdgeInsets.all(16),
//       padding: const EdgeInsets.all(20),
//       decoration: BoxDecoration(
//         color: Colors.white,
//         borderRadius: BorderRadius.circular(16),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withOpacity(0.05),
//             blurRadius: 10,
//             offset: const Offset(0, 2),
//           ),
//         ],
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Text(
//             'สถานะคำสั่งซื้อ',
//             style: TextStyle(
//               fontSize: 18,
//               fontWeight: FontWeight.bold,
//               color: AppColors.textPrimary,
//             ),
//           ),
//           const SizedBox(height: 20),
//           _buildTimelineItem(
//             'สั่งอาหารแล้ว',
//             order.createdAt,
//             true,
//             isFirst: true,
//           ),
//           _buildTimelineItem(
//             'ร้านยืนยันแล้ว',
//             order.confirmedAt,
//             order.confirmedAt != null,
//           ),
//           _buildTimelineItem(
//             'ชำระเงินแล้ว',
//             order.paidAt,
//             order.paidAt != null,
//           ),
//           _buildTimelineItem(
//             'กำลังเตรียมอาหาร',
//             order.paidAt,
//             order.isPreparing,
//           ),
//           _buildTimelineItem(
//             'เสร็จสิ้น',
//             order.completedAt,
//             order.isCompleted,
//             isLast: true,
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildTimelineItem(
//     String title,
//     DateTime? timestamp,
//     bool isActive, {
//     bool isFirst = false,
//     bool isLast = false,
//   }) {
//     return Row(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         Column(
//           children: [
//             if (!isFirst)
//               Container(
//                 width: 2,
//                 height: 20,
//                 color: isActive ? AppColors.primary : Colors.grey.shade300,
//               ),
//             Container(
//               width: 20,
//               height: 20,
//               decoration: BoxDecoration(
//                 shape: BoxShape.circle,
//                 color: isActive ? AppColors.primary : Colors.grey.shade300,
//                 border: Border.all(
//                   color: isActive ? AppColors.primary : Colors.grey.shade300,
//                   width: 2,
//                 ),
//               ),
//               child: isActive
//                   ? const Icon(Icons.check, size: 12, color: Colors.white)
//                   : null,
//             ),
//             if (!isLast)
//               Container(
//                 width: 2,
//                 height: 20,
//                 color: isActive ? AppColors.primary : Colors.grey.shade300,
//               ),
//           ],
//         ),
//         const SizedBox(width: 12),
//         Expanded(
//           child: Padding(
//             padding: const EdgeInsets.only(bottom: 20),
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Text(
//                   title,
//                   style: TextStyle(
//                     fontSize: 14,
//                     fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
//                     color: isActive
//                         ? AppColors.textPrimary
//                         : AppColors.textSecondary,
//                   ),
//                 ),
//                 if (timestamp != null) ...[
//                   const SizedBox(height: 2),
//                   Text(
//                     _formatDateTime(timestamp),
//                     style: TextStyle(fontSize: 12, color: AppColors.textLight),
//                   ),
//                 ],
//               ],
//             ),
//           ),
//         ),
//       ],
//     );
//   }

//   Widget _buildOrderInfo(Order order) {
//     return Container(
//       margin: const EdgeInsets.symmetric(horizontal: 16),
//       padding: const EdgeInsets.all(16),
//       decoration: BoxDecoration(
//         color: Colors.white,
//         borderRadius: BorderRadius.circular(12),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withOpacity(0.05),
//             blurRadius: 10,
//             offset: const Offset(0, 2),
//           ),
//         ],
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           _buildInfoRow('ร้านอาหาร', order.restaurantName),
//           const Divider(height: 24),
//           _buildInfoRow('เลขที่คำสั่งซื้อ', '#${order.orderNumber}'),
//           if (order.queueNumber != null) ...[
//             const Divider(height: 24),
//             Row(
//               mainAxisAlignment: MainAxisAlignment.spaceBetween,
//               children: [
//                 Text(
//                   'เลขคิว',
//                   style: TextStyle(
//                     fontSize: 14,
//                     color: AppColors.textSecondary,
//                   ),
//                 ),
//                 Container(
//                   padding: const EdgeInsets.symmetric(
//                     horizontal: 16,
//                     vertical: 8,
//                   ),
//                   decoration: BoxDecoration(
//                     color: AppColors.primary,
//                     borderRadius: BorderRadius.circular(8),
//                   ),
//                   child: Text(
//                     '${order.queueNumber}',
//                     style: const TextStyle(
//                       fontSize: 24,
//                       fontWeight: FontWeight.bold,
//                       color: Colors.white,
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//           ],
//           if (order.specialInstructions != null &&
//               order.specialInstructions!.isNotEmpty) ...[
//             const Divider(height: 24),
//             Text(
//               'หมายเหตุพิเศษ',
//               style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
//             ),
//             const SizedBox(height: 8),
//             Text(
//               order.specialInstructions!,
//               style: TextStyle(fontSize: 14, color: AppColors.textPrimary),
//             ),
//           ],
//           if (order.isCancelled && order.cancelReason != null) ...[
//             const Divider(height: 24),
//             Container(
//               padding: const EdgeInsets.all(12),
//               decoration: BoxDecoration(
//                 color: Colors.red.shade50,
//                 borderRadius: BorderRadius.circular(8),
//               ),
//               child: Row(
//                 children: [
//                   Icon(Icons.cancel, color: Colors.red.shade700, size: 20),
//                   const SizedBox(width: 8),
//                   Expanded(
//                     child: Column(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: [
//                         Text(
//                           'เหตุผลที่ยกเลิก',
//                           style: TextStyle(
//                             fontSize: 12,
//                             color: Colors.red.shade700,
//                             fontWeight: FontWeight.bold,
//                           ),
//                         ),
//                         const SizedBox(height: 4),
//                         Text(
//                           order.cancelReason!,
//                           style: TextStyle(
//                             fontSize: 14,
//                             color: Colors.red.shade900,
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//           ],
//         ],
//       ),
//     );
//   }

//   Widget _buildInfoRow(String label, String value) {
//     return Row(
//       mainAxisAlignment: MainAxisAlignment.spaceBetween,
//       children: [
//         Text(
//           label,
//           style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
//         ),
//         Text(
//           value,
//           style: TextStyle(
//             fontSize: 14,
//             fontWeight: FontWeight.bold,
//             color: AppColors.textPrimary,
//           ),
//         ),
//       ],
//     );
//   }

//   Widget _buildItemsList(Order order) {
//     return Container(
//       margin: const EdgeInsets.all(16),
//       padding: const EdgeInsets.all(16),
//       decoration: BoxDecoration(
//         color: Colors.white,
//         borderRadius: BorderRadius.circular(12),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withOpacity(0.05),
//             blurRadius: 10,
//             offset: const Offset(0, 2),
//           ),
//         ],
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Text(
//             'รายการอาหาร',
//             style: TextStyle(
//               fontSize: 16,
//               fontWeight: FontWeight.bold,
//               color: AppColors.textPrimary,
//             ),
//           ),
//           const SizedBox(height: 16),
//           ...order.items.map(
//             (item) => Padding(
//               padding: const EdgeInsets.only(bottom: 12),
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   Row(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       Text(
//                         '${item.quantity}x',
//                         style: TextStyle(
//                           fontSize: 14,
//                           fontWeight: FontWeight.bold,
//                           color: item.isAvailable
//                               ? AppColors.textSecondary
//                               : AppColors.textLight,
//                           decoration: item.isAvailable
//                               ? null
//                               : TextDecoration.lineThrough,
//                         ),
//                       ),
//                       const SizedBox(width: 12),
//                       Expanded(
//                         child: Column(
//                           crossAxisAlignment: CrossAxisAlignment.start,
//                           children: [
//                             Text(
//                               item.menuItemName,
//                               style: TextStyle(
//                                 fontSize: 14,
//                                 fontWeight: FontWeight.w500,
//                                 color: item.isAvailable
//                                     ? AppColors.textPrimary
//                                     : AppColors.textLight,
//                                 decoration: item.isAvailable
//                                     ? null
//                                     : TextDecoration.lineThrough,
//                               ),
//                             ),
//                             if (item.selectedModifiers.isNotEmpty) ...[
//                               const SizedBox(height: 4),
//                               ...item.selectedModifiers.map(
//                                 (modifier) => Text(
//                                   '+ ${modifier.name} (+฿${modifier.price})',
//                                   style: TextStyle(
//                                     fontSize: 12,
//                                     color: item.isAvailable
//                                         ? AppColors.textLight
//                                         : AppColors.textLight.withOpacity(0.5),
//                                     decoration: item.isAvailable
//                                         ? null
//                                         : TextDecoration.lineThrough,
//                                   ),
//                                 ),
//                               ),
//                             ],
//                             if (item.specialInstructions != null &&
//                                 item.specialInstructions!.isNotEmpty) ...[
//                               const SizedBox(height: 4),
//                               Text(
//                                 'หมายเหตุ: ${item.specialInstructions}',
//                                 style: TextStyle(
//                                   fontSize: 12,
//                                   color: AppColors.textLight,
//                                   fontStyle: FontStyle.italic,
//                                 ),
//                               ),
//                             ],
//                           ],
//                         ),
//                       ),
//                       Text(
//                         '฿${item.calculateSubtotal().toStringAsFixed(0)}',
//                         style: TextStyle(
//                           fontSize: 14,
//                           fontWeight: FontWeight.bold,
//                           color: item.isAvailable
//                               ? AppColors.textPrimary
//                               : AppColors.textLight,
//                           decoration: item.isAvailable
//                               ? null
//                               : TextDecoration.lineThrough,
//                         ),
//                       ),
//                     ],
//                   ),
//                   // Show cancel reason if item is not available
//                   if (!item.isAvailable && item.cancelReason != null) ...[
//                     const SizedBox(height: 8),
//                     Container(
//                       padding: const EdgeInsets.all(8),
//                       decoration: BoxDecoration(
//                         color: Colors.orange.shade50,
//                         borderRadius: BorderRadius.circular(6),
//                         border: Border.all(color: Colors.orange.shade200),
//                       ),
//                       child: Row(
//                         children: [
//                           Icon(
//                             Icons.info_outline,
//                             size: 14,
//                             color: Colors.orange.shade700,
//                           ),
//                           const SizedBox(width: 6),
//                           Expanded(
//                             child: Text(
//                               'เหตุผล: ${item.cancelReason}',
//                               style: TextStyle(
//                                 fontSize: 11,
//                                 color: Colors.orange.shade900,
//                               ),
//                             ),
//                           ),
//                         ],
//                       ),
//                     ),
//                   ],
//                 ],
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildSummary(Order order) {
//     final total = order.calculateTotalAmount();

//     return Container(
//       margin: const EdgeInsets.symmetric(horizontal: 16),
//       padding: const EdgeInsets.all(16),
//       decoration: BoxDecoration(
//         color: Colors.white,
//         borderRadius: BorderRadius.circular(12),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withOpacity(0.05),
//             blurRadius: 10,
//             offset: const Offset(0, 2),
//           ),
//         ],
//       ),
//       child: Column(
//         children: [
//           // Show original amount if modified
//           if (order.isModified && order.originalAmount != null) ...[
//             Row(
//               mainAxisAlignment: MainAxisAlignment.spaceBetween,
//               children: [
//                 Text(
//                   'ราคาเดิม',
//                   style: TextStyle(
//                     fontSize: 14,
//                     color: AppColors.textLight,
//                     decoration: TextDecoration.lineThrough,
//                   ),
//                 ),
//                 Text(
//                   '฿${order.originalAmount!.toStringAsFixed(0)}',
//                   style: TextStyle(
//                     fontSize: 16,
//                     color: AppColors.textLight,
//                     decoration: TextDecoration.lineThrough,
//                   ),
//                 ),
//               ],
//             ),
//             const SizedBox(height: 8),
//           ],

//           Row(
//             mainAxisAlignment: MainAxisAlignment.spaceBetween,
//             children: [
//               Text(
//                 order.isModified ? 'ราคาหลังแก้ไข' : 'รวมทั้งหมด',
//                 style: TextStyle(fontSize: 16, color: AppColors.textSecondary),
//               ),
//               Text(
//                 '฿${total.toStringAsFixed(0)}',
//                 style: TextStyle(
//                   fontSize: 24,
//                   fontWeight: FontWeight.bold,
//                   color: order.isModified ? Colors.orange : AppColors.primary,
//                 ),
//               ),
//             ],
//           ),
//           const Divider(height: 24),
//           Row(
//             mainAxisAlignment: MainAxisAlignment.spaceBetween,
//             children: [
//               Text(
//                 'ช่องทางชำระเงิน',
//                 style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
//               ),
//               Row(
//                 children: [
//                   Icon(Icons.qr_code, size: 16, color: AppColors.primary),
//                   const SizedBox(width: 4),
//                   Text(
//                     'พร้อมเพย์',
//                     style: TextStyle(
//                       fontSize: 14,
//                       fontWeight: FontWeight.bold,
//                       color: AppColors.textPrimary,
//                     ),
//                   ),
//                 ],
//               ),
//             ],
//           ),
//         ],
//       ),
//     );
//   }

//   String _formatDateTime(DateTime date) {
//     final months = [
//       'ม.ค.',
//       'ก.พ.',
//       'มี.ค.',
//       'เม.ย.',
//       'พ.ค.',
//       'มิ.ย.',
//       'ก.ค.',
//       'ส.ค.',
//       'ก.ย.',
//       'ต.ค.',
//       'พ.ย.',
//       'ธ.ค.',
//     ];

//     final day = date.day;
//     final month = months[date.month - 1];
//     final year = date.year + 543;
//     final hour = date.hour.toString().padLeft(2, '0');
//     final minute = date.minute.toString().padLeft(2, '0');

//     return '$day $month $year เวลา $hour:$minute น.';
//   }
// }
