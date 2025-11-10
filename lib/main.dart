import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wasil_driver/screens/driver_grid_new.dart';
import 'package:wasil_driver/auth/AuthScreen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
  
  // دالة عامة لتحديث حالة التطبيق من الخارج
  static _MyAppState? of(BuildContext context) {
    return context.findAncestorStateOfType<_MyAppState>();
  }
}

class _MyAppState extends State<MyApp> {
  bool _isLoggedIn = false;
  String? _userId;
  bool _isLoading = true;
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    _checkAuthStatus();
  }

  Future<void> _checkAuthStatus() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');
    final userId = prefs.getString('user_id');
    
    if (mounted) {
      setState(() {
        _isLoggedIn = token != null && token.isNotEmpty && userId != null && userId.isNotEmpty;
        _userId = userId;
        _isLoading = false;
      });
    }
  }

  // دالة لتحديث حالة تسجيل الدخول من AuthScreen
  void _handleLoginSuccess(String userId) {
    print('🔄 _handleLoginSuccess called with userId: $userId');
    
    // التحقق من البيانات المحفوظة
    Future.microtask(() async {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      final savedUserId = prefs.getString('user_id');
      
      print('🔍 التحقق من البيانات بعد callback:');
      print('   - auth_token: ${token != null && token.isNotEmpty ? "موجود" : "غير موجود"}');
      print('   - user_id: $savedUserId');
      
      if (mounted) {
        setState(() {
          _isLoggedIn = true;
          _userId = userId;
        });
        print('✅ State updated successfully in _handleLoginSuccess');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navigatorKey,
      title: 'كابتن واصل العراق',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
      ),
      home: _isLoading
          ? const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            )
          : _isLoggedIn && _userId != null && _userId!.isNotEmpty
              ? DriverGridNew(documentId: _userId!)
              : AuthScreen(onLoginSuccess: _handleLoginSuccess),
    );
  }
}
