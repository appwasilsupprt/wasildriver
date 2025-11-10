// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:firebase_auth/firebase_auth.dart';
// import 'package:flutter/material.dart';
// import 'package:lottie/lottie.dart';
// import 'package:url_launcher/url_launcher.dart';
// import 'package:wasil_m/chat/chat_screen.dart';

// class HistoryScreen extends StatefulWidget {
//   final String documentId;

//   const HistoryScreen({super.key, required this.documentId});

//   @override
//   State<HistoryScreen> createState() => _HistoryScreenState();
// }

// class _HistoryScreenState extends State<HistoryScreen> {
//   Future<void> _completeTrip(DocumentSnapshot trip) async {
//     try {
//       final tripData = trip.data() as Map<String, dynamic>;
//       final fare = tripData['fee'] ?? 0;
//       final driverId = tripData['driverId'];
//       final passengerId = tripData['uid'];

//       // Delete the trip from history after successful payment
//       await FirebaseFirestore.instance
//           .collection('history')
//           .doc(trip.id)
//           .delete();

//       // Start transaction
//       await FirebaseFirestore.instance.runTransaction((transaction) async {
//         // Get driver document
//         final driverDoc = await transaction.get(
//           FirebaseFirestore.instance.collection('users').doc(driverId),
//         );

//         // Get passenger document
//         final passengerDoc = await transaction.get(
//           FirebaseFirestore.instance.collection('users').doc(passengerId),
//         );

//         if (!driverDoc.exists || !passengerDoc.exists) {
//           throw Exception('User documents not found');
//         }

//         // Calculate new balances
//         final driverBalance = (driverDoc['money'] ?? 0) - 500;

//         // Update balances
//         transaction.update(driverDoc.reference, {'money': driverBalance});

//         // Record transaction
//         await _recordTransaction(
//           driverId: driverId,
//           passengerId: passengerId,
//           amount: 500,
//           tripId: trip.id,
//         );
//       });

//       if (mounted) {
//         ScaffoldMessenger.of(context).showSnackBar(
//           const SnackBar(
//             content: Text('تم اتمام الرحلة وخصم 500 دينار'),
//             backgroundColor: Colors.green,
//           ),
//         );
//       }
//     } catch (e) {
//       if (mounted) {
//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(
//             content: Text('حدث خطأ: ${e.toString()}'),
//             backgroundColor: Colors.red,
//           ),
//         );
//       }
//     }
//   }

//   Future<void> _recordTransaction({
//     required String driverId,
//     required String passengerId,
//     required num amount,
//     required String tripId,
//   }) async {
//     await FirebaseFirestore.instance.collection('transactions').add({
//       'driverId': driverId,
//       'passengerId': passengerId,
//       'amount': amount,
//       'tripId': tripId,
//       'timestamp': FieldValue.serverTimestamp(),
//       'type': 'trip_payment',
//     });
//   }

//   Future<void> _launchPhoneCall(String phoneNumber) async {
//     final url = Uri.parse('tel:$phoneNumber');
//     if (await canLaunchUrl(url)) {
//       await launchUrl(url);
//     } else {
//       if (mounted) {
//         ScaffoldMessenger.of(context).showSnackBar(
//           const SnackBar(
//             content: Text('تعذر فتح تطبيق الهاتف'),
//             backgroundColor: Colors.red,
//           ),
//         );
//       }
//     }
//   }

//   Future<void> _launchMaps(double lat, double lng) async {
//     final url = Uri.parse(
//       'https://www.google.com/maps/search/?api=1&query=$lat,$lng',
//     );
//     if (await canLaunchUrl(url)) {
//       await launchUrl(url);
//     } else {
//       if (mounted) {
//         ScaffoldMessenger.of(context).showSnackBar(
//           const SnackBar(
//             content: Text('تعذر فتح تطبيق الخرائط'),
//             backgroundColor: Colors.red,
//           ),
//         );
//       }
//     }
//   }

//   void _navigateToChat(
//     BuildContext context,
//     Map<String, dynamic> tripData,
//     Map<String, dynamic> personData,
//   ) async {
//     try {
//       CollectionReference chat = FirebaseFirestore.instance
//           .collection('chats')
//           .doc('id')
//           .collection('chat');

//       await chat.doc(tripData['uid']).set({
//         'driverId': FirebaseAuth.instance.currentUser!.uid,
//         'userId': tripData['uid'],
//         'userName': tripData['name'],
//         'driverName': personData['name'],
//         'chatId': tripData['uid'],
//       });

//       if (mounted) {
//         Navigator.push(
//           context,
//           MaterialPageRoute(
//             builder: (context) => ChatScreen(
//               driverName: personData['name'],
//               driverId: FirebaseAuth.instance.currentUser!.uid,
//               chatId: tripData['uid'],
//               userName: tripData['name'],
//               userId: tripData['uid'],
//             ),
//           ),
//         );
//       }
//     } catch (e) {
//       if (mounted) {
//         ScaffoldMessenger.of(
//           context,
//         ).showSnackBar(SnackBar(content: Text('حدث خطأ: ${e.toString()}')));
//       }
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     CollectionReference users = FirebaseFirestore.instance.collection('users');

//     return FutureBuilder<DocumentSnapshot>(
//       future: users.doc(widget.documentId).get(),
//       builder: (context, AsyncSnapshot<DocumentSnapshot> snapshot) {
//         if (snapshot.hasError) {
//           return const Center(
//             child: Text(
//               "حدث خطأ في تحميل البيانات",
//               style: TextStyle(color: Colors.red, fontSize: 18),
//             ),
//           );
//         }

//         if (snapshot.connectionState == ConnectionState.waiting) {
//           return Scaffold(
//             backgroundColor: Colors.white,
//             body: Center(
//               child: Lottie.asset(
//                 'assets/lotties/loading2.json',
//                 height: 100,
//                 width: 100,
//               ),
//             ),
//           );
//         }

//         if (!snapshot.hasData || !snapshot.data!.exists) {
//           return const Center(
//             child: Text(
//               "المستخدم غير موجود",
//               style: TextStyle(color: Colors.red, fontSize: 18),
//             ),
//           );
//         }

//         final personData = snapshot.data!.data() as Map<String, dynamic>;

//         return Scaffold(
//           appBar: AppBar(
//             title: const Text(
//               'سجل الرحلات',
//               style: TextStyle(color: Colors.white),
//             ),
//             backgroundColor: Colors.blue[800],
//           ),
//           body: Container(
//             color: Colors.grey[100],
//             child: StreamBuilder<QuerySnapshot>(
//               stream: FirebaseFirestore.instance
//                   .collection('history')
//                   .orderBy('time', descending: true)
//                   .snapshots(),
//               builder: (context, AsyncSnapshot<QuerySnapshot> snapshot) {
//                 if (snapshot.hasError) {
//                   return Center(
//                     child: Lottie.asset(
//                       'assets/lotties/loading2.json',
//                       height: 75,
//                       width: 75,
//                     ),
//                   );
//                 }

//                 if (snapshot.connectionState == ConnectionState.waiting) {
//                   return Center(
//                     child: Lottie.asset(
//                       'assets/lotties/loading2.json',
//                       height: 75,
//                       width: 75,
//                     ),
//                   );
//                 }

//                 final data = snapshot.requireData;

//                 // Use a Set to track unique trip IDs
//                 final Set<String> displayedTripIds = {};

//                 return data.docs.isEmpty
//                     ? const Center(
//                         child: Text(
//                           'لا توجد رحلات سابقة',
//                           style: TextStyle(fontSize: 22, color: Colors.black54),
//                         ),
//                       )
//                     : ListView.builder(
//                         itemCount: data.docs.length,
//                         itemBuilder: (context, index) {
//                           final trip = data.docs[index];
//                           final tripData = trip.data() as Map<String, dynamic>;

//                           // Skip if this isn't the driver's trip
//                           if (tripData['driverId'] !=
//                               FirebaseAuth.instance.currentUser!.uid) {
//                             return const SizedBox.shrink();
//                           }

//                           // Skip if we've already displayed this trip ID
//                           if (displayedTripIds.contains(trip.id)) {
//                             return const SizedBox.shrink();
//                           }

//                           // Add this trip ID to the set
//                           displayedTripIds.add(trip.id);

//                           return _buildTripCard(
//                             context,
//                             trip,
//                             tripData,
//                             personData,
//                           );
//                         },
//                       );
//               },
//             ),
//           ),
//         );
//       },
//     );
//   }

//   Widget _buildTripCard(
//     BuildContext context,
//     DocumentSnapshot trip,
//     Map<String, dynamic> tripData,
//     Map<String, dynamic> personData,
//   ) {
//     return Card(
//       margin: const EdgeInsets.all(10),
//       elevation: 4,
//       shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
//       child: Padding(
//         padding: const EdgeInsets.all(16),
//         child: Column(
//           children: [
//             // Trip Information
//             _buildTripInfoRow(
//               icon: Icons.location_on,
//               label: 'النقطة الحالية',
//               value: tripData['start'],
//               iconColor: Colors.red,
//             ),
//             const SizedBox(height: 10),
//             _buildTripInfoRow(
//               icon: Icons.flag,
//               label: 'نقطة الوصول',
//               value: tripData['end'],
//               iconColor: Colors.green,
//             ),
//             const SizedBox(height: 15),
//             _buildTripInfoRow(
//               icon: Icons.attach_money,
//               label: 'الأجرة',
//               value: '${tripData['fee']} دينار',
//               iconColor: Colors.amber,
//             ),
//             const Divider(height: 30, thickness: 1),

//             // Action Buttons
//             _buildActionButton(
//               context: context,
//               icon: Icons.map,
//               label: 'عرض الموقع',
//               color: Colors.blue,
//               onPressed: () => _launchMaps(
//                 double.parse(tripData['la'].toString()),
//                 double.parse(tripData['lo'].toString()),
//               ),
//             ),
//             const SizedBox(height: 10),
//             _buildActionButton(
//               context: context,
//               icon: Icons.phone,
//               label: 'الاتصال بالراكب',
//               color: Colors.green,
//               onPressed: () => _launchPhoneCall(tripData['phoneNumber']),
//             ),
//             const SizedBox(height: 10),
//             _buildActionButton(
//               context: context,
//               icon: Icons.chat,
//               label: 'مراسلة الراكب',
//               color: Colors.purple,
//               onPressed: () => _navigateToChat(context, tripData, personData),
//             ),
//             const SizedBox(height: 10),
//             _buildActionButton(
//               context: context,
//               icon: Icons.done_all,
//               label: 'انهاء الرحلة',
//               color: Colors.teal,
//               onPressed: () => _completeTrip(trip),
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   Widget _buildTripInfoRow({
//     required IconData icon,
//     required String label,
//     required String value,
//     required Color iconColor,
//   }) {
//     return Row(
//       children: [
//         Icon(icon, color: iconColor),
//         const SizedBox(width: 10),
//         Expanded(
//           child: Text(
//             label,
//             style: const TextStyle(fontWeight: FontWeight.bold),
//           ),
//         ),
//         Text(value, style: const TextStyle(color: Colors.black54)),
//       ],
//     );
//   }

//   Widget _buildActionButton({
//     required BuildContext context,
//     required IconData icon,
//     required String label,
//     required Color color,
//     required VoidCallback onPressed,
//   }) {
//     return ElevatedButton.icon(
//       icon: Icon(icon, color: Colors.white),
//       label: Text(label, style: const TextStyle(color: Colors.white)),
//       style: ElevatedButton.styleFrom(
//         backgroundColor: color,
//         minimumSize: const Size(double.infinity, 45),
//         shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
//       ),
//       onPressed: onPressed,
//     );
//   }
// }
