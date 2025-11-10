import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:url_launcher/url_launcher.dart';
// Chat screen removed - not needed for driver app
import 'package:wasil_driver/screens/profile_screen.dart';

class DriverGrid extends StatefulWidget {
  final String documentId;

  const DriverGrid({super.key, required this.documentId});

  @override
  State<DriverGrid> createState() => _TaxiDriverDashboardState();
}

class _TaxiDriverDashboardState extends State<DriverGrid> {
  int _currentIndex = 0;
  double userMoney = 0.0;
  Map<String, dynamic>? userData;
  bool isLoading = true;
  final Set<String> _displayedOrderIds = {};

  @override
  void initState() {
    super.initState();
    fetchUserMoney();
    _loadUserData();
  }

  Future<void> fetchUserMoney() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      setState(() {
        userMoney = userDoc['money'] ?? 0;
      });
    }
  }

  Future<void> _loadUserData() async {
    try {
      DocumentSnapshot snapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.documentId)
          .get();
      if (snapshot.exists) {
        setState(() {
          userData = snapshot.data() as Map<String, dynamic>;
          isLoading = false;
        });
      } else {
        setState(() {
          isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        isLoading = false;
      });
      debugPrint("Error loading user data: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _currentIndex == 0
              ? 'الرحلات المتاحة'
              : _currentIndex == 1
              ? 'سجل الرحلات'
              : 'الملف الشخصي',
          style: const TextStyle(color: Colors.white),
        ),
        backgroundColor: Colors.blue[800],
        centerTitle: true,
      ),
      body: isLoading
          ? Center(
              child: Lottie.asset(
                'assets/lotties/loading2.json',
                height: 75,
                width: 75,
              ),
            )
          : IndexedStack(
              index: _currentIndex,
              children: [
                _buildOrdersScreen(),
                _buildHistoryScreen(),
                ProfileScreen(
                  documentId: FirebaseAuth.instance.currentUser!.uid,
                ),
              ],
            ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.directions_car),
            label: 'الرحلات',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.done), label: 'المقبولة'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'الملف'),
        ],
        selectedItemColor: Colors.blue[800],
        unselectedItemColor: Colors.grey,
      ),
    );
  }

  Widget _buildOrdersScreen() {
    if (userMoney < 5000) {
      return _buildInsufficientFundsView();
    }

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('orders')
          .orderBy('time')
          .snapshots(),
      builder: (BuildContext context, AsyncSnapshot<QuerySnapshot> snapshot) {
        if (snapshot.hasError) {
          return _buildErrorView();
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return _buildLoadingView();
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return _buildEmptyView();
        }

        final filteredProducts = snapshot.data!.docs;

        return RefreshIndicator(
          onRefresh: () async {
            setState(() {});
          },
          color: const Color(0xFF3B82F6),
          child: ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            itemCount: filteredProducts.length,
            itemBuilder: (context, index) {
              final product = filteredProducts[index];
              return _buildOrderCard(product);
            },
          ),
        );
      },
    );
  }

  Widget _buildOrderCard(QueryDocumentSnapshot product) {
    _displayedOrderIds.add(product.id);
    final data = product.data() as Map<String, dynamic>;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Header with passenger info
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.blue.withValues(alpha: 0.1),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.person,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        data['name'] ?? 'راكب',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.blue,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        data['phoneNumber'] ?? '',
                        style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF10B981),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${data['fee']}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Text(
                        'د.ع',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Route information
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                _buildLocationRow(
                  icon: Icons.trip_origin,
                  iconColor: const Color(0xFF10B981),
                  label: 'من',
                  location: data['start'] ?? '',
                ),
                Container(
                  margin: const EdgeInsets.symmetric(vertical: 12),
                  height: 1,
                  color: const Color(0xFFE2E8F0),
                ),
                _buildLocationRow(
                  icon: Icons.location_on,
                  iconColor: const Color(0xFFEF4444),
                  label: 'إلى',
                  location: data['end'] ?? '',
                ),

                // Distance info if available
                if (data['distance'] != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.orange.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.straighten,
                          color: Colors.orange[700],
                          size: 16,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'المسافة: ${data['distance']} كم',
                          style: TextStyle(
                            color: Colors.orange[700],
                            fontWeight: FontWeight.w500,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 24),

                // Action buttons
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: ElevatedButton.icon(
                        onPressed: () => _acceptOrder(product),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF10B981),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 0,
                        ),
                        icon: const Icon(Icons.check_circle_outline, size: 20),
                        label: const Text(
                          'قبول الرحلة',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _showPickupLocation(product),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF3B82F6),
                          side: const BorderSide(color: Color(0xFF3B82F6)),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.location_on, size: 20),
                        label: const Text(
                          'الموقع',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _showDestinationLocation(product),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFEF4444),
                          side: const BorderSide(color: Color(0xFFEF4444)),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.flag, size: 20),
                        label: const Text(
                          'الوجهة',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryScreen() {
    return Container(
      color: Colors.grey[100],
      child: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('history')
            .orderBy('time', descending: true)
            .snapshots(),
        builder: (context, AsyncSnapshot<QuerySnapshot> snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Lottie.asset(
                'assets/lotties/loading2.json',
                height: 75,
                width: 75,
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(
              child: Lottie.asset(
                'assets/lotties/loading2.json',
                height: 75,
                width: 75,
              ),
            );
          }

          final data = snapshot.requireData;
          final Set<String> displayedTripIds = {};

          return data.docs.isEmpty
              ? const Center(
                  child: Text(
                    'لا توجد رحلات سابقة',
                    style: TextStyle(fontSize: 22, color: Colors.black54),
                  ),
                )
              : ListView.builder(
                  itemCount: data.docs.length,
                  itemBuilder: (context, index) {
                    final trip = data.docs[index];
                    final tripData = trip.data() as Map<String, dynamic>;

                    if (tripData['driverId'] !=
                        FirebaseAuth.instance.currentUser!.uid) {
                      return const SizedBox.shrink();
                    }

                    if (displayedTripIds.contains(trip.id)) {
                      return const SizedBox.shrink();
                    }

                    displayedTripIds.add(trip.id);

                    return _buildTripCard(context, trip, tripData, userData!);
                  },
                );
        },
      ),
    );
  }

  Widget _buildTripCard(
    BuildContext context,
    DocumentSnapshot trip,
    Map<String, dynamic> tripData,
    Map<String, dynamic> personData,
  ) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white, Colors.grey.shade50],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, 4),
            spreadRadius: 0,
          ),
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 40,
            offset: const Offset(0, 8),
            spreadRadius: 0,
          ),
        ],
        border: Border.all(color: Colors.grey.shade200, width: 1),
      ),
      child: Column(
        children: [
          // Header Section
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.blue.shade600, Colors.blue.shade700],
              ),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.local_taxi, color: Colors.white, size: 24),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'رحلة نشطة',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        tripData['name'] ?? 'راكب',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.9),
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.green,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'نشط',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Trip Details Section
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                // Route Information
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Column(
                    children: [
                      _buildEnhancedTripInfoRow(
                        icon: Icons.trip_origin,
                        label: 'نقطة الانطلاق',
                        value: tripData['start'] ?? '',
                        iconColor: Colors.green.shade600,
                        backgroundColor: Colors.green.shade50,
                      ),
                      const SizedBox(height: 16),
                      // Route Line
                      Container(
                        margin: const EdgeInsets.only(right: 28),
                        child: Column(
                          children: List.generate(
                            3,
                            (index) => Container(
                              margin: const EdgeInsets.only(bottom: 4),
                              width: 2,
                              height: 8,
                              decoration: BoxDecoration(
                                color: Colors.grey.shade400,
                                borderRadius: BorderRadius.circular(1),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildEnhancedTripInfoRow(
                        icon: Icons.flag,
                        label: 'الوجهة',
                        value: tripData['end'] ?? '',
                        iconColor: Colors.red.shade600,
                        backgroundColor: Colors.red.shade50,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // Additional Info
                if (tripData['distance'] != null ||
                    tripData['phoneNumber'] != null)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.blue.shade200),
                    ),
                    child: Column(
                      children: [
                        if (tripData['distance'] != null)
                          _buildInfoRow(
                            icon: Icons.straighten,
                            label: 'المسافة',
                            value: '${tripData['distance']} كم',
                            iconColor: Colors.blue.shade600,
                          ),
                        if (tripData['distance'] != null &&
                            tripData['phoneNumber'] != null)
                          const SizedBox(height: 12),
                        if (tripData['phoneNumber'] != null)
                          _buildInfoRow(
                            icon: Icons.phone,
                            label: 'رقم الهاتف',
                            value: tripData['phoneNumber'],
                            iconColor: Colors.blue.shade600,
                          ),
                      ],
                    ),
                  ),

                const SizedBox(height: 20),

                // Fare Information
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.amber.shade50, Colors.orange.shade50],
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.amber.shade200),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.amber.shade100,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.payments,
                          color: Colors.amber.shade700,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'الأجرة',
                              style: TextStyle(
                                color: Colors.grey.shade600,
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${tripData['fee']} دينار',
                              style: TextStyle(
                                color: Colors.amber.shade800,
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // Action Buttons
                Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _buildModernActionButton(
                            context: context,
                            icon: Icons.location_on,
                            label: 'نقطة الانطلاق',
                            color: Colors.green.shade600,
                            backgroundColor: Colors.green.shade50,
                            onPressed: () => _showTripPickupLocation(tripData),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildModernActionButton(
                            context: context,
                            icon: Icons.flag,
                            label: 'الوجهة',
                            color: Colors.red.shade600,
                            backgroundColor: Colors.red.shade50,
                            onPressed: () =>
                                _showTripDestinationLocation(tripData),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _buildModernActionButton(
                            context: context,
                            icon: Icons.phone_outlined,
                            label: 'الاتصال',
                            color: Colors.blue.shade600,
                            backgroundColor: Colors.blue.shade50,
                            onPressed: () =>
                                _launchPhoneCall(tripData['phoneNumber']),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildModernActionButton(
                            context: context,
                            icon: Icons.chat_bubble_outline,
                            label: 'مراسلة الراكب',
                            color: Colors.purple.shade600,
                            backgroundColor: Colors.purple.shade50,
                            onPressed: () =>
                                _navigateToChat(context, tripData, personData),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: _buildModernActionButton(
                        context: context,
                        icon: Icons.check_circle_outline,
                        label: 'إنهاء الرحلة',
                        color: Colors.teal.shade600,
                        backgroundColor: Colors.teal.shade50,
                        onPressed: () => _completeTrip(trip),
                        isImportant: true,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
    required Color iconColor,
  }) {
    return Row(
      children: [
        Icon(icon, color: iconColor, size: 18),
        const SizedBox(width: 12),
        Text(
          '$label: ',
          style: TextStyle(
            color: Colors.grey.shade600,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              color: Colors.grey.shade800,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEnhancedTripInfoRow({
    required IconData icon,
    required String label,
    required String value,
    required Color iconColor,
    required Color backgroundColor,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: iconColor, size: 20),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: Colors.grey.shade600,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: TextStyle(
                  color: Colors.grey.shade800,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildModernActionButton({
    required BuildContext context,
    required IconData icon,
    required String label,
    required Color color,
    required Color backgroundColor,
    required VoidCallback onPressed,
    bool isImportant = false,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: isImportant ? color : backgroundColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isImportant ? color : color.withValues(alpha: 0.3),
              width: isImportant ? 0 : 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: isImportant ? Colors.white : color, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: isImportant ? Colors.white : color,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Helper methods for orders screen
  Widget _buildInsufficientFundsView() {
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 24),
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.red.withValues(alpha: 0.1),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.account_balance_wallet_outlined,
                size: 48,
                color: Colors.red,
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'رصيد غير كافي',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1E293B),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'لا يمكنك الوصول إلى هذا المحتوى لأن رصيدك غير كافي.',
              style: TextStyle(
                fontSize: 16,
                color: Color(0xFF64748B),
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            const Text(
              'تحتاج إلى 5,000 د.ع على الأقل للمتابعة.',
              style: TextStyle(
                fontSize: 16,
                color: Color(0xFF64748B),
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF3B82F6),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                ),
                child: const Text(
                  'العودة',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingView() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(color: Color(0xFF3B82F6)),
          SizedBox(height: 16),
          Text(
            'جاري تحميل الرحلات...',
            style: TextStyle(fontSize: 16, color: Color(0xFF64748B)),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: const Color(0xFF64748B).withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.directions_car_outlined,
              size: 64,
              color: Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'لا توجد رحلات متاحة',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1E293B),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'سيتم عرض الرحلات المتاحة هنا',
            style: TextStyle(fontSize: 16, color: Color(0xFF64748B)),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.red.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.error_outline, size: 64, color: Colors.red),
          ),
          const SizedBox(height: 24),
          const Text(
            'حدث خطأ',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1E293B),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'حاول مرة أخرى',
            style: TextStyle(fontSize: 16, color: Color(0xFF64748B)),
          ),
        ],
      ),
    );
  }

  Widget _buildLocationRow({
    required IconData icon,
    required Color iconColor,
    required String label,
    required String location,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: iconColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: iconColor, size: 20),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF64748B),
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                location,
                style: const TextStyle(
                  fontSize: 16,
                  color: Color(0xFF1E293B),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // Action methods
  void _showPickupLocation(QueryDocumentSnapshot product) {
    final data = product.data() as Map<String, dynamic>;
    // Use la2, lo2 for pickup location coordinates
    final lat = data['la2'] ?? data['la'];
    final lng = data['lo2'] ?? data['lo'];

    launchUrl(
      Uri.parse('https://www.google.com/maps/search/?api=1&query=$lat,$lng'),
    );
  }

  void _showDestinationLocation(QueryDocumentSnapshot product) {
    final data = product.data() as Map<String, dynamic>;
    // Use la3, lo3 for destination coordinates
    final lat = data['la3'];
    final lng = data['lo3'];

    if (lat != null && lng != null) {
      launchUrl(
        Uri.parse('https://www.google.com/maps/search/?api=1&query=$lat,$lng'),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('إحداثيات الوجهة غير متوفرة'),
          backgroundColor: Colors.orange,
        ),
      );
    }
  }

  void _showTripPickupLocation(Map<String, dynamic> tripData) {
    // Use la2, lo2 for pickup location coordinates in history
    final lat = tripData['la2'] ?? tripData['la'];
    final lng = tripData['lo2'] ?? tripData['lo'];

    launchUrl(
      Uri.parse('https://www.google.com/maps/search/?api=1&query=$lat,$lng'),
    );
  }

  void _showTripDestinationLocation(Map<String, dynamic> tripData) {
    // Use la3, lo3 for destination coordinates in history
    final lat = tripData['la3'];
    final lng = tripData['lo3'];

    if (lat != null && lng != null) {
      launchUrl(
        Uri.parse('https://www.google.com/maps/search/?api=1&query=$lat,$lng'),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('إحداثيات الوجهة غير متوفرة'),
          backgroundColor: Colors.orange,
        ),
      );
    }
  }

  Future<void> _acceptOrder(QueryDocumentSnapshot product) async {
    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(
          child: CircularProgressIndicator(color: Color(0xFF3B82F6)),
        ),
      );

      final data = product.data() as Map<String, dynamic>;

      // Add to history with all the new data structure
      CollectionReference history = FirebaseFirestore.instance.collection(
        'history',
      );
      await history.add({
        'chat': 'off',
        'name': data['name'],
        'start': data['start'],
        'end': data['end'],
        'fee': data['fee'],
        'time': Timestamp.now(),
        'uid': data['uid'],
        'driverId': FirebaseAuth.instance.currentUser!.uid,
        'phoneNumber': data['phoneNumber'],
        // Original current location coordinates
        'la': data['la'],
        'lo': data['lo'],
        // Pickup location coordinates
        'la2': data['la2'],
        'lo2': data['lo2'],
        // Destination coordinates
        'la3': data['la3'],
        'lo3': data['lo3'],
        // Additional info
        'distance': data['distance'],
      });

      // Delete from orders
      CollectionReference orders = FirebaseFirestore.instance.collection(
        'orders',
      );
      await orders.doc(product.id).delete();

      _displayedOrderIds.remove(product.id);

      Navigator.pop(context); // Close loading dialog

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تم قبول الرحلة بنجاح'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (error) {
      Navigator.pop(context); // Close loading dialog

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('حدث خطأ: $error'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
    }
  }

  Future<void> _completeTrip(DocumentSnapshot trip) async {
    try {
      final tripData = trip.data() as Map<String, dynamic>;
      final driverId = tripData['driverId'];
      final passengerId = tripData['uid'];

      await FirebaseFirestore.instance
          .collection('history')
          .doc(trip.id)
          .delete();

      await FirebaseFirestore.instance.runTransaction((transaction) async {
        final driverDoc = await transaction.get(
          FirebaseFirestore.instance.collection('users').doc(driverId),
        );

        final passengerDoc = await transaction.get(
          FirebaseFirestore.instance.collection('users').doc(passengerId),
        );

        if (!driverDoc.exists || !passengerDoc.exists) {
          throw Exception('User documents not found');
        }

        final driverBalance = (driverDoc['money'] ?? 0) - 500;

        transaction.update(driverDoc.reference, {'money': driverBalance});

        await _recordTransaction(
          driverId: driverId,
          passengerId: passengerId,
          amount: 500,
          tripId: trip.id,
        );
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم اتمام الرحلة وخصم 500 دينار'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('حدث خطأ: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _recordTransaction({
    required String driverId,
    required String passengerId,
    required num amount,
    required String tripId,
  }) async {
    await FirebaseFirestore.instance.collection('transactions').add({
      'driverId': driverId,
      'passengerId': passengerId,
      'amount': amount,
      'tripId': tripId,
      'timestamp': FieldValue.serverTimestamp(),
      'type': 'trip_payment',
    });
  }

  Future<void> _launchPhoneCall(String phoneNumber) async {
    final url = Uri.parse('tel:$phoneNumber');
    if (await canLaunchUrl(url)) {
      await launchUrl(url);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تعذر فتح تطبيق الهاتف'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _navigateToChat(
    BuildContext context,
    Map<String, dynamic> tripData,
    Map<String, dynamic> personData,
  ) async {
    try {
      CollectionReference chat = FirebaseFirestore.instance
          .collection('chats')
          .doc('id')
          .collection('chat');

      await chat.doc(tripData['uid']).set({
        'driverId': FirebaseAuth.instance.currentUser!.uid,
        'userId': tripData['uid'],
        'userName': tripData['name'],
        'driverName': personData['name'],
        'chatId': tripData['uid'],
      });

      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => Scaffold(
              appBar: AppBar(title: Text('المحادثات')),
              body: Center(child: Text('المحادثات غير متاحة في تطبيق السائقين')),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('حدث خطأ: ${e.toString()}')));
      }
    }
  }
}
