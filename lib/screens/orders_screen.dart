// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:firebase_auth/firebase_auth.dart';
// import 'package:flutter/material.dart';
// import 'package:url_launcher/url_launcher.dart';

// class OrdersScreen extends StatefulWidget {
//   const OrdersScreen({super.key});

//   @override
//   State<OrdersScreen> createState() => _OrdersScreenState();
// }

// class _OrdersScreenState extends State<OrdersScreen> {
//   List<QueryDocumentSnapshot> data = [];
//   double userMoney = 0.0;
//   final Set<String> _displayedOrderIds = {};

//   @override
//   void initState() {
//     super.initState();
//     fetchUserMoney();
//   }

//   Future<void> fetchUserMoney() async {
//     final user = FirebaseAuth.instance.currentUser;
//     if (user != null) {
//       final userDoc = await FirebaseFirestore.instance
//           .collection('users')
//           .doc(user.uid)
//           .get();
//       setState(() {
//         userMoney = userDoc['money'] ?? 0;
//       });
//     }
//   }

//   String _getVehicleIcon(String type) {
//     switch (type.toLowerCase()) {
//       case 'taxi':
//         return '🚕';
//       case 'toktok':
//         return '🛺';
//       case 'motor':
//         return '🏍️';
//       default:
//         return '🚗';
//     }
//   }

//   Color _getVehicleColor(String type) {
//     switch (type.toLowerCase()) {
//       case 'taxi':
//         return Colors.amber;
//       case 'toktok':
//         return Colors.green;
//       case 'motor':
//         return Colors.blue;
//       default:
//         return Colors.grey;
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: const Color(0xFFF8FAFC),
//       appBar: AppBar(
//         elevation: 0,
//         backgroundColor: Colors.white,
//         centerTitle: true,
//         leading: IconButton(
//           icon: const Icon(Icons.arrow_back_ios, color: Color(0xFF1E293B)),
//           onPressed: () => Navigator.pop(context),
//         ),
//         title: const Text(
//           'الرحلات المتاحة',
//           style: TextStyle(
//             color: Color(0xFF1E293B),
//             fontSize: 20,
//             fontWeight: FontWeight.w600,
//           ),
//         ),
//         bottom: PreferredSize(
//           preferredSize: const Size.fromHeight(1),
//           child: Container(height: 1, color: const Color(0xFFE2E8F0)),
//         ),
//       ),
//       body: userMoney < 5000
//           ? _buildInsufficientFundsView()
//           : _buildOrdersList(),
//     );
//   }

//   Widget _buildInsufficientFundsView() {
//     return Center(
//       child: Container(
//         margin: const EdgeInsets.symmetric(horizontal: 24),
//         padding: const EdgeInsets.all(32),
//         decoration: BoxDecoration(
//           color: Colors.white,
//           borderRadius: BorderRadius.circular(20),
//           boxShadow: [
//             BoxShadow(
//               color: Colors.red.withOpacity(0.1),
//               blurRadius: 20,
//               offset: const Offset(0, 8),
//             ),
//           ],
//         ),
//         child: Column(
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             Container(
//               padding: const EdgeInsets.all(20),
//               decoration: BoxDecoration(
//                 color: Colors.red.withOpacity(0.1),
//                 shape: BoxShape.circle,
//               ),
//               child: const Icon(
//                 Icons.account_balance_wallet_outlined,
//                 size: 48,
//                 color: Colors.red,
//               ),
//             ),
//             const SizedBox(height: 24),
//             const Text(
//               'رصيد غير كافي',
//               style: TextStyle(
//                 fontSize: 24,
//                 fontWeight: FontWeight.bold,
//                 color: Color(0xFF1E293B),
//               ),
//             ),
//             const SizedBox(height: 12),
//             const Text(
//               'لا يمكنك الوصول إلى هذا المحتوى لأن رصيدك غير كافي.',
//               style: TextStyle(
//                 fontSize: 16,
//                 color: Color(0xFF64748B),
//                 height: 1.5,
//               ),
//               textAlign: TextAlign.center,
//             ),
//             const SizedBox(height: 8),
//             const Text(
//               'تحتاج إلى 5,000 د.ع على الأقل للمتابعة.',
//               style: TextStyle(
//                 fontSize: 16,
//                 color: Color(0xFF64748B),
//                 height: 1.5,
//               ),
//               textAlign: TextAlign.center,
//             ),
//             const SizedBox(height: 32),
//             SizedBox(
//               width: double.infinity,
//               child: ElevatedButton(
//                 onPressed: () => Navigator.pop(context),
//                 style: ElevatedButton.styleFrom(
//                   backgroundColor: const Color(0xFF3B82F6),
//                   foregroundColor: Colors.white,
//                   padding: const EdgeInsets.symmetric(vertical: 16),
//                   shape: RoundedRectangleBorder(
//                     borderRadius: BorderRadius.circular(12),
//                   ),
//                   elevation: 0,
//                 ),
//                 child: const Text(
//                   'العودة',
//                   style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
//                 ),
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   Widget _buildOrdersList() {
//     return StreamBuilder<QuerySnapshot>(
//       stream: FirebaseFirestore.instance
//           .collection('orders')
//           .orderBy('time')
//           .snapshots(),
//       builder: (BuildContext context, AsyncSnapshot<QuerySnapshot> snapshot) {
//         if (snapshot.hasError) {
//           return _buildErrorView();
//         }

//         if (snapshot.connectionState == ConnectionState.waiting) {
//           return _buildLoadingView();
//         }

//         if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
//           return _buildEmptyView();
//         }

//         final filteredProducts = snapshot.data!.docs;

//         return RefreshIndicator(
//           onRefresh: () async {
//             setState(() {});
//           },
//           color: const Color(0xFF3B82F6),
//           child: ListView.builder(
//             physics: const AlwaysScrollableScrollPhysics(),
//             padding: const EdgeInsets.all(16),
//             itemCount: filteredProducts.length,
//             itemBuilder: (context, index) {
//               final product = filteredProducts[index];
//               return _buildOrderCard(product);
//             },
//           ),
//         );
//       },
//     );
//   }

//   Widget _buildOrderCard(QueryDocumentSnapshot product) {
//     _displayedOrderIds.add(product.id);

//     return Container(
//       margin: const EdgeInsets.only(bottom: 16),
//       decoration: BoxDecoration(
//         color: Colors.white,
//         borderRadius: BorderRadius.circular(20),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withOpacity(0.08),
//             blurRadius: 20,
//             offset: const Offset(0, 4),
//           ),
//         ],
//       ),
//       child: Column(
//         children: [
//           // Header with vehicle type
//           Container(
//             padding: const EdgeInsets.all(20),
//             decoration: BoxDecoration(
//               color: _getVehicleColor(
//                 product['type'] ?? 'taxi',
//               ).withOpacity(0.1),
//               borderRadius: const BorderRadius.only(
//                 topLeft: Radius.circular(20),
//                 topRight: Radius.circular(20),
//               ),
//             ),
//             child: Row(
//               children: [
//                 Container(
//                   padding: const EdgeInsets.all(12),
//                   decoration: BoxDecoration(
//                     color: _getVehicleColor(product['type'] ?? 'taxi'),
//                     borderRadius: BorderRadius.circular(12),
//                   ),
//                   child: Text(
//                     _getVehicleIcon(product['type'] ?? 'taxi'),
//                     style: const TextStyle(fontSize: 24),
//                   ),
//                 ),
//                 const SizedBox(width: 16),
//                 Expanded(
//                   child: Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       Text(
//                         product['type']?.toString().toUpperCase() ?? 'TAXI',
//                         style: TextStyle(
//                           fontSize: 14,
//                           fontWeight: FontWeight.bold,
//                           color: _getVehicleColor(product['type'] ?? 'taxi'),
//                           letterSpacing: 1,
//                         ),
//                       ),
//                       const SizedBox(height: 4),
//                       Text(
//                         product['name'] ?? 'راكب',
//                         style: const TextStyle(
//                           fontSize: 16,
//                           color: Color(0xFF1E293B),
//                           fontWeight: FontWeight.w500,
//                         ),
//                       ),
//                     ],
//                   ),
//                 ),
//                 Container(
//                   padding: const EdgeInsets.symmetric(
//                     horizontal: 12,
//                     vertical: 6,
//                   ),
//                   decoration: BoxDecoration(
//                     color: const Color(0xFF10B981),
//                     borderRadius: BorderRadius.circular(20),
//                   ),
//                   child: Row(
//                     mainAxisSize: MainAxisSize.min,
//                     children: [
//                       Text(
//                         '${product['fee']}',
//                         style: const TextStyle(
//                           color: Colors.white,
//                           fontSize: 16,
//                           fontWeight: FontWeight.bold,
//                         ),
//                       ),
//                       const SizedBox(width: 4),
//                       const Text(
//                         'د.ع',
//                         style: TextStyle(
//                           color: Colors.white,
//                           fontSize: 12,
//                           fontWeight: FontWeight.w500,
//                         ),
//                       ),
//                     ],
//                   ),
//                 ),
//               ],
//             ),
//           ),

//           // Route information
//           Padding(
//             padding: const EdgeInsets.all(20),
//             child: Column(
//               children: [
//                 _buildLocationRow(
//                   icon: Icons.trip_origin,
//                   iconColor: const Color(0xFF10B981),
//                   label: 'من',
//                   location: product['start'] ?? '',
//                 ),
//                 Container(
//                   margin: const EdgeInsets.symmetric(vertical: 12),
//                   height: 1,
//                   color: const Color(0xFFE2E8F0),
//                 ),
//                 _buildLocationRow(
//                   icon: Icons.location_on,
//                   iconColor: const Color(0xFFEF4444),
//                   label: 'إلى',
//                   location: product['end'] ?? '',
//                 ),

//                 const SizedBox(height: 24),

//                 // Action buttons
//                 Row(
//                   children: [
//                     Expanded(
//                       flex: 2,
//                       child: ElevatedButton.icon(
//                         onPressed: () => _acceptOrder(product),
//                         style: ElevatedButton.styleFrom(
//                           backgroundColor: const Color(0xFF10B981),
//                           foregroundColor: Colors.white,
//                           padding: const EdgeInsets.symmetric(vertical: 16),
//                           shape: RoundedRectangleBorder(
//                             borderRadius: BorderRadius.circular(12),
//                           ),
//                           elevation: 0,
//                         ),
//                         icon: const Icon(Icons.check_circle_outline, size: 20),
//                         label: const Text(
//                           'قبول الرحلة',
//                           style: TextStyle(
//                             fontSize: 16,
//                             fontWeight: FontWeight.w600,
//                           ),
//                         ),
//                       ),
//                     ),
//                     const SizedBox(width: 12),
//                     Expanded(
//                       child: OutlinedButton.icon(
//                         onPressed: () => _showLocation(product),
//                         style: OutlinedButton.styleFrom(
//                           foregroundColor: const Color(0xFF3B82F6),
//                           side: const BorderSide(color: Color(0xFF3B82F6)),
//                           padding: const EdgeInsets.symmetric(vertical: 16),
//                           shape: RoundedRectangleBorder(
//                             borderRadius: BorderRadius.circular(12),
//                           ),
//                         ),
//                         icon: const Icon(Icons.location_on, size: 20),
//                         label: const Text(
//                           'الموقع',
//                           style: TextStyle(
//                             fontSize: 14,
//                             fontWeight: FontWeight.w600,
//                           ),
//                         ),
//                       ),
//                     ),
//                   ],
//                 ),
//               ],
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildLocationRow({
//     required IconData icon,
//     required Color iconColor,
//     required String label,
//     required String location,
//   }) {
//     return Row(
//       children: [
//         Container(
//           padding: const EdgeInsets.all(8),
//           decoration: BoxDecoration(
//             color: iconColor.withOpacity(0.1),
//             borderRadius: BorderRadius.circular(8),
//           ),
//           child: Icon(icon, color: iconColor, size: 20),
//         ),
//         const SizedBox(width: 16),
//         Expanded(
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               Text(
//                 label,
//                 style: const TextStyle(
//                   fontSize: 12,
//                   color: Color(0xFF64748B),
//                   fontWeight: FontWeight.w500,
//                 ),
//               ),
//               const SizedBox(height: 2),
//               Text(
//                 location,
//                 style: const TextStyle(
//                   fontSize: 16,
//                   color: Color(0xFF1E293B),
//                   fontWeight: FontWeight.w500,
//                 ),
//               ),
//             ],
//           ),
//         ),
//       ],
//     );
//   }

//   Widget _buildLoadingView() {
//     return const Center(
//       child: Column(
//         mainAxisAlignment: MainAxisAlignment.center,
//         children: [
//           CircularProgressIndicator(color: Color(0xFF3B82F6), strokeWidth: 3),
//           SizedBox(height: 16),
//           Text(
//             'جاري تحميل الرحلات...',
//             style: TextStyle(fontSize: 16, color: Color(0xFF64748B)),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildEmptyView() {
//     return Center(
//       child: Column(
//         mainAxisAlignment: MainAxisAlignment.center,
//         children: [
//           Container(
//             padding: const EdgeInsets.all(24),
//             decoration: BoxDecoration(
//               color: const Color(0xFF64748B).withOpacity(0.1),
//               shape: BoxShape.circle,
//             ),
//             child: const Icon(
//               Icons.directions_car_outlined,
//               size: 64,
//               color: Color(0xFF64748B),
//             ),
//           ),
//           const SizedBox(height: 24),
//           const Text(
//             'لا توجد رحلات متاحة',
//             style: TextStyle(
//               fontSize: 20,
//               fontWeight: FontWeight.w600,
//               color: Color(0xFF1E293B),
//             ),
//           ),
//           const SizedBox(height: 8),
//           const Text(
//             'سيتم عرض الرحلات المتاحة هنا',
//             style: TextStyle(fontSize: 16, color: Color(0xFF64748B)),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildErrorView() {
//     return Center(
//       child: Column(
//         mainAxisAlignment: MainAxisAlignment.center,
//         children: [
//           Container(
//             padding: const EdgeInsets.all(24),
//             decoration: BoxDecoration(
//               color: Colors.red.withOpacity(0.1),
//               shape: BoxShape.circle,
//             ),
//             child: const Icon(Icons.error_outline, size: 64, color: Colors.red),
//           ),
//           const SizedBox(height: 24),
//           const Text(
//             'حدث خطأ',
//             style: TextStyle(
//               fontSize: 20,
//               fontWeight: FontWeight.w600,
//               color: Color(0xFF1E293B),
//             ),
//           ),
//           const SizedBox(height: 8),
//           const Text(
//             'حاول مرة أخرى',
//             style: TextStyle(fontSize: 16, color: Color(0xFF64748B)),
//           ),
//         ],
//       ),
//     );
//   }

//   void _showLocation(QueryDocumentSnapshot product) {
//     launchUrl(
//       Uri.parse(
//         'https://www.google.com/maps/search/?api=1&query=${product['la']},${product['lo']}',
//       ),
//     );
//   }

//   Future<void> _acceptOrder(QueryDocumentSnapshot product) async {
//     try {
//       // Show loading
//       showDialog(
//         context: context,
//         barrierDismissible: false,
//         builder: (context) => const Center(
//           child: CircularProgressIndicator(color: Color(0xFF3B82F6)),
//         ),
//       );

//       Navigator.pop(context); // Close loading dialog
//       Navigator.pop(context); // Go back to previous screen

//       // Add to history
//       CollectionReference history = FirebaseFirestore.instance.collection(
//         'history',
//       );
//       await history.add({
//         'chat': 'off',
//         'name': product['name'],
//         'start': product['start'],
//         'end': product['end'],
//         'fee': product['fee'],
//         'time': Timestamp.now(),
//         'uid': product['uid'],
//         'driverId': FirebaseAuth.instance.currentUser!.uid,
//         'phoneNumber': product['phoneNumber'],
//         'la': product['la'],
//         'lo': product['lo'],
//       });

//       // Delete order
//       CollectionReference orders = FirebaseFirestore.instance.collection(
//         'orders',
//       );
//       await orders.doc(product.id).delete();

//       // Remove from tracking set
//       _displayedOrderIds.remove(product.id);
//     } catch (error) {
//       Navigator.pop(context); // Close loading dialog if still open

//       // Show error message
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(
//           content: Text('حدث خطأ: $error'),
//           backgroundColor: Colors.red,
//           behavior: SnackBarBehavior.floating,
//           shape: RoundedRectangleBorder(
//             borderRadius: BorderRadius.circular(10),
//           ),
//         ),
//       );
//     }
//   }
// }
