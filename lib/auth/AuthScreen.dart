import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wasil_driver/services/api_service.dart';
import 'package:wasil_driver/screens/driver_grid_new.dart';

class AuthScreen extends StatefulWidget {
  final Function(String)? onLoginSuccess;
  
  const AuthScreen({super.key, this.onLoginSuccess});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _addressController = TextEditingController();
  final bool _isLogin = true;
  bool _isLoading = false;

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      if (_isLogin) {
        await _handleLogin();
      } else {
        await _handleRegistration();
      }
    } catch (e) {
      _showErrorDialog('حدث خطأ غير متوقع: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleLogin() async {
    if (!mounted) return;
    
    print('=== DRIVER LOGIN ATTEMPT ===');
    print('Phone: ${_phoneController.text}');
    print('Password: ${_passwordController.text}');

    try {
      // محاولة تسجيل الدخول عبر API
      print('📱 Trying API authentication...');
      final result = await ApiService.login(
        _phoneController.text.trim(),
        _passwordController.text.trim(),
      );

      if (!mounted) return;

      if (result['success']) {
        print('✅ Login successful');
        final prefs = await SharedPreferences.getInstance();
        
        // التأكد من حفظ التوكن (يتم حفظه تلقائياً في ApiService.login)
        final token = prefs.getString('auth_token');
        if (token == null || token.isEmpty) {
          // إذا لم يتم حفظ التوكن، نحفظه من النتيجة
          final data = result['data'];
          if (data != null && data['access_token'] != null) {
            await prefs.setString('auth_token', data['access_token']);
            print('✅ تم حفظ auth_token من النتيجة');
          } else {
            _showErrorDialog('فشل في حفظ بيانات تسجيل الدخول');
            return;
          }
        }
        
        await prefs.setString('key', 'driver');
        
        // الحصول على نوع المستخدم
        final userType = result['data']?['user_type'] ?? result['user_type'] ?? '';
        print('👤 User type: $userType');
        
        // تطبيق السائقين - يقبل السائقين فقط
        if (userType == 'driver' || userType == 'true' || userType.toString().toLowerCase() == 'driver') {
          // سائق - نحتاج للحصول على معرف المستخدم
          print('🔍 جلب معلومات المستخدم...');
          final userResult = await ApiService.getCurrentUser();
          
          if (!mounted) return;
          
          if (userResult['success']) {
            final userId = userResult['data']?['id']?.toString() ?? 
                           userResult['data']?['user_id']?.toString() ?? '';
            
            if (userId.isEmpty) {
              _showErrorDialog('فشل في الحصول على معرف المستخدم');
              return;
            }
            
            // حفظ user_id
            await prefs.setString('user_id', userId);
            print('✅ تم حفظ user_id: $userId');
            
            // التأكد من وجود التوكن
            final finalToken = prefs.getString('auth_token');
            if (finalToken == null || finalToken.isEmpty) {
              print('⚠️ التحذير: auth_token غير موجود بعد getCurrentUser');
              _showErrorDialog('حدث خطأ في حفظ بيانات تسجيل الدخول');
              return;
            }
            
            print('✅ تم التأكد من وجود auth_token و user_id');
            
            // الانتقال للصفحة الرئيسية
            await _navigateToDriverHome(userId);
          } else {
            final errorMsg = userResult['error'] ?? 'فشل في الحصول على معلومات المستخدم';
            print('❌ خطأ في getCurrentUser: $errorMsg');
            _showErrorDialog(errorMsg);
          }
        } else {
          // هذا التطبيق للسائقين فقط
          print('❌ المستخدم ليس سائقاً. User type: $userType');
          _showErrorDialog('هذا التطبيق خاص بالسائقين فقط. يرجى التأكد من أن حسابك مسجل كسائق');
        }
      } else {
        final errorMsg = result['error'] ?? 'فشل في تسجيل الدخول';
        print('❌ Login failed: $errorMsg');
        _showErrorDialog(errorMsg);
      }
    } catch (e) {
      print('💥 Exception in _handleLogin: $e');
      if (mounted) {
        _showErrorDialog('حدث خطأ أثناء تسجيل الدخول: $e');
      }
    }
  }

  Future<void> _handleRegistration() async {
    print('=== DRIVER REGISTRATION ATTEMPT ===');
    
    // ملاحظة: التسجيل يحدث في التطبيق الرئيسي، ثم يتم تفعيل المستخدم كسائق
    _showErrorDialog('لإنشاء حساب سائق جديد، يرجى التسجيل في التطبيق الرئيسي ثم التنسيق مع الإدارة لتفعيل حسابك كسائق');
  }

  Future<void> _showErrorDialog(String message) async {
    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('تنبيه', style: TextStyle(color: Colors.red)),
        content: Text(message, style: const TextStyle(fontSize: 16)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('حسناً', style: TextStyle(color: Colors.blue)),
          ),
        ],
      ),
    );
  }

  Future<void> _navigateToDriverHome(String userId) async {
    if (!mounted) return;
    
    print('🚀 الانتقال للصفحة الرئيسية...');
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('key', 'driver');
    
    // التأكد من حفظ جميع البيانات قبل الانتقال
    final token = prefs.getString('auth_token');
    final savedUserId = prefs.getString('user_id');
    
    print('🔍 التحقق من البيانات المحفوظة:');
    print('   - auth_token: ${token != null && token.isNotEmpty ? "موجود" : "غير موجود"}');
    print('   - user_id: $savedUserId');
    
    if (token == null || token.isEmpty || savedUserId == null || savedUserId.isEmpty) {
      print('❌ خطأ: البيانات غير مكتملة');
      if (mounted) {
        _showErrorDialog('حدث خطأ في حفظ بيانات تسجيل الدخول. يرجى المحاولة مرة أخرى');
      }
      return;
    }
    
    // استدعاء callback أولاً لتحديث حالة التطبيق الرئيسي
    if (widget.onLoginSuccess != null) {
      print('📞 استدعاء callback onLoginSuccess مع userId: $userId');
      try {
        widget.onLoginSuccess!(userId);
        print('✅ تم استدعاء callback بنجاح');
        
        // انتظار قليلاً لضمان تحديث الحالة
        await Future.delayed(const Duration(milliseconds: 100));
        
        // التحقق من أن التطبيق تم تحديثه
        final checkPrefs = await SharedPreferences.getInstance();
        final checkToken = checkPrefs.getString('auth_token');
        final checkUserId = checkPrefs.getString('user_id');
        
        if (checkToken != null && checkToken.isNotEmpty && checkUserId != null && checkUserId.isNotEmpty) {
          print('✅ تم التحقق من البيانات - التطبيق جاهز');
          // لا حاجة لـ Navigator لأن setState سيحدث التطبيق تلقائياً
          return;
        }
      } catch (e) {
        print('❌ خطأ في استدعاء callback: $e');
      }
    }
    
    // إذا لم يعمل callback أو لم يكن موجوداً، استخدم Navigator مباشرة
    print('⚠️ استخدام Navigator مباشرة');
    if (mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (context) => DriverGridNew(documentId: userId),
        ),
        (route) => false,
      );
      print('✅ تم الانتقال إلى الصفحة الرئيسية بنجاح');
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isSmallScreen = size.width < 600;

    return Scaffold(
      body: Stack(
        children: [
          // Background Gradient
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.blue.shade800,
                  Colors.blue.shade600,
                  Colors.blue.shade400,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),

          // Content
          SafeArea(
            child: SingleChildScrollView(
              child: Padding(
                padding: EdgeInsets.all(isSmallScreen ? 20 : 32),
                child: Column(
                  children: [
                    SizedBox(height: 50),
                    // Logo and Title
                    Column(
                      children: [
                        Icon(
                          Icons.drive_eta,
                          size: 100,
                          color: Colors.white,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'كابتن واصل العراق',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: isSmallScreen ? 24 : 28,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'تسجيل دخول السائقين',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.9),
                            fontSize: isSmallScreen ? 16 : 18,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 32),

                    // Form
                    Card(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: 8,
                      child: Padding(
                        padding: EdgeInsets.all(isSmallScreen ? 20 : 24),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            children: [
                              _buildTextField(
                                controller: _phoneController,
                                label: 'رقم الهاتف',
                                icon: Icons.phone,
                                keyboardType: TextInputType.phone,
                                validator: (value) => value!.isEmpty
                                    ? 'الرجاء إدخال رقم الهاتف'
                                    : null,
                              ),
                              const SizedBox(height: 16),
                              _buildTextField(
                                controller: _passwordController,
                                label: 'كلمة المرور',
                                icon: Icons.lock,
                                obscureText: true,
                                validator: (value) {
                                  if (value!.isEmpty) {
                                    return 'الرجاء إدخال كلمة المرور';
                                  }
                                  if (value.length < 6) {
                                    return 'كلمة المرور يجب أن تكون 6 أحرف على الأقل';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 24),
                              if (_isLoading)
                                const CircularProgressIndicator()
                              else
                                SizedBox(
                                  width: double.infinity,
                                  height: isSmallScreen ? 50 : 56,
                                  child: ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.blue.shade700,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      elevation: 0,
                                    ),
                                    onPressed: _submit,
                                    child: Text(
                                      'تسجيل الدخول',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                              const SizedBox(height: 16),
                              Text(
                                'ملاحظة: هذا التطبيق خاص بالسائقين فقط',
                                style: TextStyle(
                                  color: Colors.grey.shade600,
                                  fontSize: 12,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool obscureText = false,
    TextInputType keyboardType = TextInputType.text,
    required String? Function(String?) validator,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: Colors.blue.shade700),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.blue.shade700, width: 2),
        ),
        filled: true,
        fillColor: Colors.grey.shade50,
      ),
    );
  }
}
