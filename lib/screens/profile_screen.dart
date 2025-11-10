import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:wasil_driver/services/api_service.dart';
import 'package:wasil_driver/auth/AuthScreen.dart';

class ProfileScreen extends StatefulWidget {
  final String documentId;

  const ProfileScreen({super.key, required this.documentId});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  List<Map<String, dynamic>> cartsData = [];
  Map<String, dynamic>? userData;
  bool isLoading = true;

  TextEditingController passwordController = TextEditingController();
  TextEditingController locationController = TextEditingController();
  TextEditingController nameController = TextEditingController();
  TextEditingController phoneNumberController = TextEditingController();
  TextEditingController codeController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadUserData();
    getCartsData();
  }

  @override
  void dispose() {
    // تحديث الرصيد في البيانات المحلية عند الخروج من الصفحة
    _updateLocalBalance();
    super.dispose();
  }

  Future<void> _updateLocalBalance() async {
    try {
      if (userData != null && userData!['money'] != null) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setDouble('user_money', userData!['money']);
        print('💰 تم تحديث الرصيد المحلي: ${userData!['money']} دينار');
      }
    } catch (e) {
      print('❌ خطأ في تحديث الرصيد المحلي: $e');
    }
  }

  Future<void> _loadUserData() async {
    try {
      // جلب بيانات المستخدم من الباك إند الجديد
      final userId = await ApiService.getUserId();
      if (userId != null) {
        // جلب بيانات المستخدم من الباك إند
        final profileResult = await ApiService.getUserProfile(userId);
        
        if (profileResult['success']) {
          final profileData = profileResult['data'];
          
          setState(() {
            userData = profileData;
            
            // تهيئة Controllers بالقيم الحالية
            nameController.text = profileData['name'] ?? '';
            phoneNumberController.text = profileData['phone_number'] ?? '';
            locationController.text = profileData['place'] ?? '';
            passwordController.text = ''; // لا نعرض كلمة المرور
            isLoading = false;
          });
        } else {
          // إذا فشل جلب البيانات من الباك إند، استخدم البيانات المحلية
          final prefs = await SharedPreferences.getInstance();
          final userName = prefs.getString('user_name') ?? 'غير محدد';
          final userPhone = prefs.getString('user_phone') ?? 'غير محدد';
          final userPlace = prefs.getString('user_place') ?? 'غير محدد';
          final userMoney = prefs.getDouble('user_money') ?? 0.0;
          final userCardNumber = prefs.getString('user_card_number') ?? 'غير محدد';
          
          setState(() {
            userData = {
              'id': userId,
              'name': userName,
              'phone_number': userPhone,
              'place': userPlace,
              'money': userMoney,
              'card_number': userCardNumber,
            };
            
            // تهيئة Controllers بالقيم الحالية
            nameController.text = userName;
            phoneNumberController.text = userPhone;
            locationController.text = userPlace;
            passwordController.text = '';
            isLoading = false;
          });
        }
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

  Future<void> getCartsData() async {
    try {
      // يمكن إضافة endpoint جديد لجلب بيانات الشحن
      // حالياً نستخدم قائمة فارغة
      setState(() {
        cartsData = [];
      });
    } catch (e) {
      debugPrint("Error loading carts data: $e");
    }
  }

  void showDialogMessage(BuildContext context, String title, String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("OK"),
          ),
        ],
      ),
    );
  }

  Future<void> _updateUserProfile() async {
    try {
      // تحديث بيانات المستخدم في الباك إند الجديد
      final userId = await ApiService.getUserId();
      if (userId == null) {
        showDialogMessage(context, "خطأ", "لم يتم العثور على معرف المستخدم");
        return;
      }

      // بناء بيانات التحديث
      final Map<String, dynamic> updateData = {};
      
      if (nameController.text.isNotEmpty && nameController.text != userData!['name']) {
        updateData['name'] = nameController.text;
      }
      if (phoneNumberController.text.isNotEmpty && phoneNumberController.text != userData!['phone_number']) {
        updateData['phone_number'] = phoneNumberController.text;
      }
      if (locationController.text.isNotEmpty && locationController.text != userData!['place']) {
        updateData['place'] = locationController.text;
      }
      if (passwordController.text.isNotEmpty) {
        updateData['password'] = passwordController.text;
      }

      if (updateData.isEmpty) {
        showDialogMessage(context, "ملاحظة", "لم تقم بإجراء أي تغييرات");
        return;
      }

      // تحديث البيانات في الباك إند
      final updateResult = await ApiService.updateUserProfile(userId, updateData);
      
      if (updateResult['success']) {
        // تحديث البيانات المحلية
        setState(() {
          userData!.addAll(updateData);
        });

        // تحديث البيانات المحلية
        final prefs = await SharedPreferences.getInstance();
        if (updateData.containsKey('name')) {
          await prefs.setString('user_name', updateData['name']);
        }
        if (updateData.containsKey('phone_number')) {
          await prefs.setString('user_phone', updateData['phone_number']);
        }
        if (updateData.containsKey('place')) {
          await prefs.setString('user_place', updateData['place']);
        }

        // مسح كلمة المرور
        passwordController.clear();

        // تحديث الرصيد المحلي
        await _updateLocalBalance();

        showDialogMessage(context, "نجاح", "تم تحديث المعلومات بنجاح");
      } else {
        showDialogMessage(context, "خطأ", "فشل في تحديث المعلومات: ${updateResult['error']}");
      }
    } catch (e) {
      showDialogMessage(context, "خطأ", "حدث خطأ أثناء تحديث المعلومات: $e");
    }
  }

  Future<void> _chargeCard() async {
    try {
      String code = codeController.text.trim();

      if (code.isEmpty) {
        showDialogMessage(context, "خطأ", "الرجاء إدخال كود الشحن");
        return;
      }

      // التحقق من صحة كود الشحن أولاً
      final validateResult = await ApiService.validateCardCode(code);
      
      if (!validateResult['success'] || !validateResult['valid']) {
        showDialogMessage(context, "خطأ", validateResult['message'] ?? "كود الشحن غير صحيح");
        return;
      }

      final cardData = validateResult['data'];
      final amount = cardData['amount'];

      // تأكيد الشحن
      final shouldCharge = await showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('تأكيد الشحن'),
          content: Text('هل تريد شحن البطاقة بكود $code بمبلغ $amount دينار؟'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
              child: const Text('تأكيد'),
            ),
          ],
        ),
      );

      if (shouldCharge != true) return;

      // شحن البطاقة
      final chargeResult = await ApiService.chargeUserCard(code, amount);
      
      if (chargeResult['success']) {
        // تحديث الرصيد في الواجهة
        setState(() {
          userData!['money'] = (userData!['money'] ?? 0) + amount;
        });

        // تحديث الرصيد محلياً
        final prefs = await SharedPreferences.getInstance();
        await prefs.setDouble('user_money', userData!['money']);

        // تحديث الرصيد المحلي
        await _updateLocalBalance();

        showDialogMessage(
          context, 
          "نجاح", 
          "تم شحن البطاقة بنجاح! تم إضافة $amount دينار لرصيدك"
        );
        
        codeController.clear();
      } else {
        showDialogMessage(context, "خطأ", "فشل في شحن البطاقة: ${chargeResult['error']}");
      }
    } catch (e) {
      showDialogMessage(context, "خطأ", "حدث خطأ أثناء شحن البطاقة: $e");
    }
  }

  Future<void> _logout() async {
    try {
      // تسجيل الخروج من الباك إند الجديد
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('auth_token');
      await prefs.remove('user_id');
      await prefs.remove('user_name');
      await prefs.remove('user_phone');
      await prefs.remove('user_place');
      await prefs.remove('user_money');
      await prefs.remove('user_card_number');
      await prefs.setString('key', 'off');

      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => AuthScreen()),
        );
      }
    } catch (e) {
      debugPrint("Error during logout: $e");
    }
  }

  Future<void> _deleteAccount() async {
    try {
      // حذف الحساب من الباك إند الجديد
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('auth_token');
      await prefs.remove('user_id');
      await prefs.remove('user_name');
      await prefs.remove('user_phone');
      await prefs.remove('user_place');
      await prefs.remove('user_money');
      await prefs.remove('user_card_number');
      await prefs.setString('key', 'off');

      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => AuthScreen()),
        );
        launchUrl(
          Uri.parse('https://qutaeba.github.io/tiktikDeletePage/'),
        );
      }
    } catch (e) {
      debugPrint("Error during account deletion: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 600;

    if (isLoading) {
      return Scaffold(
        body: Center(
          child: Lottie.asset(
            'assets/lotties/loading2.json',
            height: 75,
            width: 75,
            fit: BoxFit.cover,
          ),
        ),
      );
    }

    if (userData == null) {
      return const Scaffold(body: Center(child: Text("المستخدم غير موجود")));
    }

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: const Text(
          'معلومات المستخدم',
          style: TextStyle(color: Colors.white, fontSize: 18),
        ),
      ),
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(
            horizontal: isSmallScreen ? 10 : screenWidth * 0.1,
            vertical: 10,
          ),
          child: Column(
            children: [
              // Wasil Card
              Container(
                width: double.infinity,
                height: isSmallScreen ? 170 : 200,
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color: Colors.blue,
                  borderRadius: BorderRadius.circular(15),
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFFB3E5FC),
                      Color(0xFF4FC3F7),
                      Color(0xFF039BE5),
                      Color(0xFF0277BD),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.2),
                      blurRadius: 10,
                      spreadRadius: 2,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                padding: EdgeInsets.all(isSmallScreen ? 15 : 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Wasil Card',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          userData!['card_number'],
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: isSmallScreen ? 18 : 22,
                            letterSpacing: 2.0,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          '${userData!['money']}',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: isSmallScreen ? 16 : 20,
                            letterSpacing: 2.0,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            userData!['name'],
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: isSmallScreen ? 14 : 18,
                              fontWeight: FontWeight.bold,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.asset(
                            'assets/images/app_logo2.jpg',
                            height: isSmallScreen ? 40 : 50,
                            width: isSmallScreen ? 40 : 50,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Form Fields
              _buildTextField(
                context: context,
                controller: nameController,
                hintText: 'اسم المستخدم',
                icon: Icons.person,
                isSmallScreen: isSmallScreen,
              ),
              const SizedBox(height: 10),
              _buildTextField(
                context: context,
                controller: phoneNumberController,
                hintText: 'رقم الهاتف',
                icon: Icons.call,
                isSmallScreen: isSmallScreen,
              ),
              const SizedBox(height: 10),
              _buildTextField(
                context: context,
                controller: locationController,
                hintText: 'المحافظة',
                icon: Icons.place,
                isSmallScreen: isSmallScreen,
              ),
              const SizedBox(height: 10),
              _buildTextField(
                context: context,
                controller: passwordController,
                hintText: 'كلمة المرور الجديدة (اختياري)',
                icon: Icons.key,
                isSmallScreen: isSmallScreen,
                isPassword: true,
              ),
              const SizedBox(height: 10),
              _buildTextField(
                context: context,
                controller: codeController,
                hintText: 'ادخل كود الشحن',
                icon: Icons.credit_card,
                isSmallScreen: isSmallScreen,
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.blue[50],
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.blue[200]!),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.info_outline, color: Colors.blue[700], size: 20),
                        const SizedBox(width: 8),
                        Text(
                          'معلومات الشحن',
                          style: TextStyle(
                            color: Colors.blue[700],
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '• أدخل كود الشحن في الحقل أعلاه\n• سيتم التحقق من صحة الكود تلقائياً\n• سيتم عرض المبلغ قبل التأكيد',
                      style: TextStyle(
                        color: Colors.blue[600],
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Buttons
              _buildActionButton(
                context: context,
                onTap: _chargeCard,
                text: 'شحن البطاقة',
                icon: Icons.credit_card,
                colors: [
                  Color.fromARGB(255, 135, 184, 207),
                  Color(0xFF4FC3F7),
                  Color(0xFF039BE5),
                  Color(0xFF0277BD),
                ],
                isSmallScreen: isSmallScreen,
              ),
              const SizedBox(height: 15),
              _buildActionButton(
                context: context,
                onTap: _updateUserProfile,
                text: 'تحديث المعلومات',
                icon: Icons.update,
                colors: [
                  Color(0xFFBBDEFB),
                  Color(0xFF64B5F6),
                  Color(0xFF42A5F5),
                  Color(0xFF1E88E5),
                ],
                isSmallScreen: isSmallScreen,
              ),
              const SizedBox(height: 15),
              _buildActionButton(
                context: context,
                onTap: _logout,
                text: 'تسجيل الخروج',
                icon: Icons.logout,
                colors: [
                  Color(0xFFD7CCC8),
                  Color(0xFFA1887F),
                  Color(0xFF6D4C41),
                  Color(0xFF4E342E),
                ],
                isSmallScreen: isSmallScreen,
              ),
              const SizedBox(height: 15),
              _buildActionButton(
                context: context,
                onTap: _deleteAccount,
                text: 'حذف الحساب',
                icon: Icons.delete,
                colors: [
                  Color(0xFFE57373),
                  Color(0xFFEF5350),
                  Color(0xFFE53935),
                  Color(0xFFC62828),
                ],
                isSmallScreen: isSmallScreen,
              ),
              SizedBox(height: isSmallScreen ? 15 : 30),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required BuildContext context,
    required TextEditingController controller,
    required String hintText,
    required IconData icon,
    required bool isSmallScreen,
    bool isPassword = false,
  }) {
    return TextField(
      controller: controller,
      obscureText: isPassword,
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: TextStyle(color: Colors.grey.shade600),
        filled: true,
        fillColor: Colors.grey.shade200,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300, width: 2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.blue, width: 2),
        ),
        suffixIcon: Icon(icon, color: Colors.blue),
        contentPadding: EdgeInsets.symmetric(
          vertical: isSmallScreen ? 15 : 18,
          horizontal: isSmallScreen ? 20 : 24,
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required BuildContext context,
    required VoidCallback onTap,
    required String text,
    required IconData icon,
    required List<Color> colors,
    required bool isSmallScreen,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        height: isSmallScreen ? 44 : 50,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: colors,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Center(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                text,
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: isSmallScreen ? 15 : 18,
                ),
              ),
              const SizedBox(width: 10),
              Icon(icon, color: Colors.white),
            ],
          ),
        ),
      ),
    );
  }
}
