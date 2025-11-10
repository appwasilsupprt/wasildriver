import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lottie/lottie.dart';
import 'package:wasil_driver/services/api_service.dart';
import 'package:wasil_driver/screens/driver_orders_screen.dart';
import 'package:wasil_driver/screens/driver_order_details_screen.dart';
import 'package:wasil_driver/screens/profile_screen.dart';
import 'package:wasil_driver/auth/AuthScreen.dart';

class DriverGridNew extends StatefulWidget {
  final String documentId;

  const DriverGridNew({super.key, required this.documentId});

  @override
  State<DriverGridNew> createState() => _DriverGridNewState();
}

class _DriverGridNewState extends State<DriverGridNew> {
  int _currentIndex = 0;
  double userMoney = 0.0;
  Map<String, dynamic>? userData;
  bool isLoading = true;
  bool _isLoggingOut = false; // إضافة علامة لتجنب تحميل البيانات عند تسجيل الخروج
  int _refreshKey = 0; // مفتاح لتحديث FutureBuilder عند إكمال الطلب

  @override
  void initState() {
    super.initState();
    if (!_isLoggingOut) {
      fetchUserMoney();
      _loadUserData();
    }
  }





  @override
  void dispose() {
    super.dispose();
  }

  Future<void> fetchUserMoney() async {
    if (_isLoggingOut) return; // لا تحمل البيانات إذا كان في حالة تسجيل خروج
    
    try {
      // جلب الرصيد الحالي من الخادم
      final result = await ApiService.getCurrentUser();
      
      if (result['success'] == true && result['data'] != null) {
        final userData = result['data'];
        final money = userData['money']?.toDouble() ?? 0.0;
        
        setState(() {
          userMoney = money;
        });
        
        // حفظ الرصيد في SharedPreferences للتطبيق الحالي
        final prefs = await SharedPreferences.getInstance();
        await prefs.setDouble('user_money', money);
        
        print('💰 تم جلب الرصيد من الخادم: $money دينار');
      } else {
        print('❌ فشل في جلب بيانات المستخدم من الخادم');
        // في حالة الفشل، استخدم القيمة المحفوظة محلياً
        final prefs = await SharedPreferences.getInstance();
        final userMoneyValue = prefs.get('user_money');
        
        if (userMoneyValue != null) {
          double money;
          if (userMoneyValue is String) {
            money = double.tryParse(userMoneyValue) ?? 0.0;
          } else if (userMoneyValue is double) {
            money = userMoneyValue;
          } else if (userMoneyValue is int) {
            money = userMoneyValue.toDouble();
          } else {
            money = 0.0;
          }
          
          setState(() {
            userMoney = money;
          });
        }
      }
    } catch (e) {
      print('Error fetching user money from server: $e');
      // في حالة الخطأ، استخدم القيمة المحفوظة محلياً
      try {
        final prefs = await SharedPreferences.getInstance();
        final userMoneyValue = prefs.get('user_money');
        
        if (userMoneyValue != null) {
          double money;
          if (userMoneyValue is String) {
            money = double.tryParse(userMoneyValue) ?? 0.0;
          } else if (userMoneyValue is double) {
            money = userMoneyValue;
          } else if (userMoneyValue is int) {
            money = userMoneyValue.toDouble();
          } else {
            money = 0.0;
          }
          
          setState(() {
            userMoney = money;
          });
        }
      } catch (localError) {
        print('Error reading local user money: $localError');
        setState(() {
          userMoney = 0.0;
        });
      }
    }
  }

  // دالة لتحديث الرصيد يدوياً
  Future<void> refreshBalance() async {
    await fetchUserMoney();
  }

  Future<void> _loadUserData() async {
    if (_isLoggingOut) return; // لا تحمل البيانات إذا كان في حالة تسجيل خروج
    
    try {
      setState(() {
        isLoading = true;
      });

      final prefs = await SharedPreferences.getInstance();
      final userDataString = prefs.getString('user_data');
      
      if (userDataString != null) {
        try {
          final data = jsonDecode(userDataString);
          setState(() {
            userData = data;
            isLoading = false;
          });
        } catch (parseError) {
          print('Error parsing user data: $parseError');
          // في حالة خطأ في parsing، استخدم بيانات افتراضية
          setState(() {
            userData = null;
            isLoading = false;
          });
        }
      } else {
        // لا توجد بيانات محفوظة - هذا طبيعي عند تسجيل الدخول لأول مرة
        print('No saved user data found - this is normal for first login');
        setState(() {
          userData = null;
          isLoading = false;
        });
      }
    } catch (e) {
      if (!_isLoggingOut) { // لا تظهر رسائل خطأ إذا كان في حالة تسجيل خروج
        print('Error loading user data: $e');
        setState(() {
          userData = null;
          isLoading = false;
        });
        // لا تظهر رسالة خطأ للمستخدم - هذا طبيعي
      }
    }
  }

  Future<void> _signOut() async {
    setState(() {
      _isLoggingOut = true; // تعيين العلامة عند بدء تسجيل الخروج
    });
    
    try {
      print('🚪 بدء تسجيل الخروج...');
      
      // محاولة تسجيل الخروج من API
      final result = await ApiService.logout();
      print('📱 نتيجة تسجيل الخروج: $result');
      
      if (mounted) {
        // مسح جميع البيانات المحفوظة
        final prefs = await SharedPreferences.getInstance();
        await prefs.clear();
        print('🧹 تم مسح البيانات المحفوظة');
        
        // الذهاب إلى شاشة تسجيل الدخول باستخدام MaterialPageRoute
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (context) => const AuthScreen(),
          ),
          (route) => false,
        );
        print('✅ تم الانتقال لشاشة تسجيل الدخول');
      }
    } catch (e) {
      print('❌ خطأ في تسجيل الخروج: $e');
      
      if (mounted) {
        try {
          // في حالة الخطأ، مسح البيانات المحفوظة والذهاب لتسجيل الدخول
          final prefs = await SharedPreferences.getInstance();
          await prefs.clear();
          print('🧹 تم مسح البيانات المحفوظة بعد الخطأ');
          
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(
              builder: (context) => const AuthScreen(),
            ),
            (route) => false,
          );
          print('✅ تم الانتقال لشاشة تسجيل الدخول بعد الخطأ');
        } catch (navError) {
          print('❌ خطأ في الانتقال: $navError');
          // محاولة أخيرة
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(
              builder: (context) => const AuthScreen(),
            ),
            (route) => false,
          );
        }
      }
    } finally {
      setState(() {
        _isLoggingOut = false; // تعيين العلامة عند انتهاء تسجيل الخروج
      });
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
        actions: [
          IconButton(
            onPressed: _signOut,
            icon: const Icon(Icons.logout, color: Colors.white),
          ),
        ],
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
                  documentId: widget.documentId,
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
    if (userMoney >= 5000) {
      return _buildSufficientFundsView();
    }

    return _buildOrdersList();
  }

  Widget _buildSufficientFundsView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Lottie.asset(
            'assets/lotties/loading2.json',
            height: 200,
            width: 200,
          ),
          const SizedBox(height: 20),
          const Text(
            'رصيد كافي',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.green,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'يمكنك الوصول إلى الطلبات المتاحة',
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey[600],
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.green[100],
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.green[300]!),
            ),
            child: Text(
              'رصيدك الحالي: ${userMoney.toStringAsFixed(0)} دينار',
              style: TextStyle(
                fontSize: 14,
                color: Colors.green[800],
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.blue[100],
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.blue[300]!),
            ),
            child: Text(
              'رصيدك كافي للوصول إلى الطلبات',
              style: TextStyle(
                fontSize: 14,
                color: Colors.blue[800],
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const DriverOrdersScreen(),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green[600],
              padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
            ),
            child: const Text(
              'عرض الطلبات المتاحة',
              style: TextStyle(color: Colors.white, fontSize: 16),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrdersList() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Lottie.asset(
            'assets/lotties/loading2.json',
            height: 200,
            width: 200,
          ),
          const SizedBox(height: 20),
          const Text(
            'لا توجد رحلات متاحة حالياً',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'سيتم إشعارك عند توفر رحلات جديدة',
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey[600],
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 30),
          // زر الطلبات الجديدة - يظهر فقط إذا كان الرصيد كافي
          if (userMoney >= 5000) ...[
            ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const DriverOrdersScreen(),
                  ),
                );
              },
              icon: const Icon(Icons.local_taxi, size: 24),
              label: const Text(
                'عرض الطلبات الجديدة',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 16),
          ] else ...[
            // رسالة للرصيد غير الكافي
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.red[50],
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.red[200]!),
              ),
              child: Column(
                children: [
                  Icon(Icons.warning_amber, color: Colors.red[600], size: 32),
                  const SizedBox(height: 8),
                  Text(
                    'رصيد غير كافي',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.red[800],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'يجب أن يكون رصيدك 5000 دينار أو أكثر للوصول إلى الطلبات',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.red[600],
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.red[100],
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.red[300]!),
                    ),
                    child: Text(
                      'رصيدك الحالي: ${userMoney.toStringAsFixed(0)} دينار',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.red[800],
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.blue[50],
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.blue[200] ?? Colors.blue),
            ),
            child: Row(
              children: [
                Icon(Icons.info, color: Colors.blue[700] ?? Colors.blue, size: 20),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'اضغط على الزر أعلاه لرؤية الطلبات الجديدة والرد عليها',
                    style: TextStyle(
                      color: Colors.blue[700] ?? Colors.blue,
                      fontSize: 14,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryScreen() {
    // لا تعرض أي شيء إذا كان في حالة تسجيل خروج
    if (_isLoggingOut) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    // استخدام key قابل للتحديث لإجبار FutureBuilder على إعادة البناء عند الحاجة
    return FutureBuilder<List<Map<String, dynamic>>>(
      key: ValueKey(_refreshKey),
      future: ApiService.getDriverAcceptedAndCompletedOrders(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(
            child: Lottie.asset(
              'assets/lotties/loading2.json',
              height: 200,
              width: 200,
            ),
          );
        }

        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, size: 64, color: Colors.red),
                const SizedBox(height: 16),
                Text(
                  'حدث خطأ في تحميل الطلبات',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.red[800],
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${snapshot.error}',
                  style: TextStyle(color: Colors.grey[600]),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          );
        }

        final orders = snapshot.data ?? [];

        if (orders.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Lottie.asset(
                  'assets/lotties/loading2.json',
                  height: 200,
                  width: 200,
                ),
                const SizedBox(height: 20),
                const Text(
                  'لا توجد طلبات مقبولة أو مكتملة',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'ستظهر هنا الطلبات التي قبلتها أو أكملتها',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey[600],
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: () async {
            if (!_isLoggingOut) {
              setState(() {});
            }
          },
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: orders.length,
            itemBuilder: (context, index) {
              final order = orders[index];
              return _buildOrderCard(order);
            },
          ),
        );
      },
    );
  }

  Widget _buildOrderCard(Map<String, dynamic> order) {
    final orderId = order['id']?.toString() ?? 'غير محدد';
    final status = order['status']?.toString() ?? 'unknown';
    final pickupLocation = order['pickup_location']?.toString() ?? 'غير محدد';
    final destination = order['destination']?.toString() ?? 'غير محدد';
    final fee = order['fee']?.toString() ?? '0';
    final customerName = order['name']?.toString() ?? 'غير معروف';
    final phoneNumber = order['phone_number']?.toString() ?? 'غير محدد';
    final createdAt = order['created_at']?.toString() ?? '';

    Color statusColor;
    String statusText;
    IconData statusIcon;

    switch (status) {
      case 'accepted':
        statusColor = Colors.blue;
        statusText = 'مقبول';
        statusIcon = Icons.check_circle;
        break;
      case 'completed':
        statusColor = Colors.green;
        statusText = 'مكتمل';
        statusIcon = Icons.done_all;
        break;
      default:
        statusColor = Colors.grey;
        statusText = 'غير محدد';
        statusIcon = Icons.help;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // رأس الطلب مع الحالة
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: statusColor.withOpacity(0.1),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
            ),
            child: Row(
              children: [
                Icon(statusIcon, color: statusColor, size: 24),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'طلب #$orderId',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: statusColor,
                        ),
                      ),
                      Text(
                        statusText,
                        style: TextStyle(
                          color: statusColor,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: statusColor,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    statusText,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // تفاصيل الطلب
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _buildDetailRow('من:', pickupLocation),
                _buildDetailRow('إلى:', destination),
                _buildDetailRow('السعر:', '$fee دينار'),
                _buildDetailRow('اسم العميل:', customerName),
                _buildDetailRow('رقم الهاتف:', phoneNumber),
                if (createdAt.isNotEmpty)
                  _buildDetailRow('تاريخ الطلب:', _formatDate(createdAt)),
              ],
            ),
          ),

          // أزرار الإجراءات
          if (status == 'accepted') ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.grey[50],
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(16),
                  bottomRight: Radius.circular(16),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _viewOrderDetails(order),
                      icon: const Icon(Icons.visibility, size: 18),
                      label: const Text('عرض التفاصيل'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.grey[700],
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              value,
              style: const TextStyle(color: Colors.black87),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(String dateString) {
    try {
      final date = DateTime.parse(dateString);
      return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      return dateString;
    }
  }

  void _viewOrderDetails(Map<String, dynamic> order) async {
    // الانتقال لشاشة التفاصيل وانتظار النتيجة
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => DriverOrderDetailsScreen(
          orderData: order,
        ),
      ),
    );
    
    // إذا تم إكمال الطلب (result == true)، حدّث القائمة
    if (result == true && mounted) {
      // إظهار رسالة نجاح
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تم إكمال الطلب وتحديث القائمة'),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 2),
        ),
      );
      
      // إجبار إعادة بناء FutureBuilder بتحديث المفتاح
      setState(() {
        _refreshKey++; // تحديث المفتاح لإجبار FutureBuilder على إعادة البناء
      });
    }
  }
}
