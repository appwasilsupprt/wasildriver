import 'dart:convert';
import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'dart:io'; 
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http_parser/http_parser.dart';

class ApiService {
  static const String baseUrl = 'http://91.109.114.11:5500';
  
  // مدة الجلسة: سنة واحدة (365 يوم)
  static const Duration sessionDuration = Duration(days: 365);
  
  // متغير عام لتتبع حالة انتهاء صلاحية التوكن
  static bool _isTokenExpired = false;
  static bool get isTokenExpired => _isTokenExpired;
  
  // مفتاح تاريخ آخر تسجيل دخول
  static const String _lastLoginDateKey = 'last_login_date';
  
  // Headers
  static Map<String, String> get _headers => {
    'Content-Type': 'application/json',
  };
  
  static Map<String, String> _getAuthHeaders(String token) => {
    'Content-Type': 'application/json',
    'Authorization': 'Bearer $token',
  };

  // دالة للتحقق من انتهاء صلاحية التوكن
  static bool _isTokenExpiredResponse(http.Response response) {
    return response.statusCode == 401 || 
           response.statusCode == 403 ||
           (response.body.contains('token') && response.body.contains('expired')) ||
           (response.body.contains('unauthorized')) ||
           (response.body.contains('invalid token'));
  }

  // دالة للتحقق من انتهاء مدة الجلسة المحلية (سنة)
  static Future<bool> _isSessionExpired() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final lastLoginDateStr = prefs.getString(_lastLoginDateKey);
      
      if (lastLoginDateStr == null) {
        return false; // لا يوجد تاريخ محفوظ، لا تعتبر منتهية
      }
      
      final lastLoginDate = DateTime.parse(lastLoginDateStr);
      final now = DateTime.now();
      final difference = now.difference(lastLoginDate);
      
      // إذا تجاوزت المدة سنة، تعتبر الجلسة منتهية
      return difference > sessionDuration;
    } catch (e) {
      debugPrint('Error checking session expiry: $e');
      return false;
    }
  }

  // دالة لمعالجة انتهاء صلاحية التوكن
  static Future<void> _handleTokenExpiration() async {
    if (!_isTokenExpired) {
      _isTokenExpired = true;
      
      // التحقق من مدة الجلسة المحلية أولاً
      final isSessionExpired = await _isSessionExpired();
      if (!isSessionExpired) {
        // إذا لم تنتهي الجلسة المحلية، لا تحذف البيانات
        _isTokenExpired = false;
        return;
      }
      
      // مسح جميع بيانات الجلسة فقط إذا انتهت المدة
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();
      
      // إعادة تعيين المتغير
      _isTokenExpired = false;
    }
  }

  // دالة للتحقق من صحة التوكن
  static Future<bool> isTokenValid() async {
    try {
      // التحقق من انتهاء مدة الجلسة المحلية أولاً
      final isSessionExpired = await _isSessionExpired();
      if (isSessionExpired) {
        debugPrint('Session expired locally (exceeded 1 year)');
        return false;
      }
      
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      
      if (token == null || token.isEmpty) {
        return false;
      }

      final response = await http.get(
        Uri.parse('$baseUrl/auth/me'),
        headers: _getAuthHeaders(token),
      );

      if (_isTokenExpiredResponse(response)) {
        await _handleTokenExpiration();
        return false;
      }

      return response.statusCode == 200;
    } catch (e) {
      debugPrint('Error checking token validity: $e');
      return false;
    }
  }

  // دالة لإعادة تسجيل الدخول تلقائياً
  static Future<bool> refreshToken() async {
    try {
      // التحقق من انتهاء مدة الجلسة المحلية
      final isSessionExpired = await _isSessionExpired();
      if (isSessionExpired) {
        debugPrint('Session expired locally, cannot auto-refresh');
        return false;
      }
      
      final prefs = await SharedPreferences.getInstance();
      final phoneNumber = prefs.getString('user_phone');
      final password = prefs.getString('user_password');
      
      if (phoneNumber == null || password == null) {
        return false;
      }

      final result = await login(phoneNumber, password);
      return result['success'];
    } catch (e) {
      debugPrint('Error refreshing token: $e');
      return false;
    }
  }

  // تسجيل الدخول
  static Future<Map<String, dynamic>> login(String phoneNumber, String password) async {
    try {
      if (kDebugMode) {
        debugPrint('Attempting login for: $phoneNumber');
      }
      
      final response = await http.post(
        Uri.parse('$baseUrl/auth/login'),
        headers: _headers,
        body: jsonEncode({
          'phone_number': phoneNumber,
          'password': password,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        
        // حفظ التوكن والبيانات الإضافية
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('auth_token', data['access_token']);
        await prefs.setString('user_type', data['user_type']);
        await prefs.setString('user_phone', phoneNumber);
        await prefs.setString('user_password', password);
        
        // حفظ تاريخ آخر تسجيل دخول (للمدة سنة)
        await prefs.setString(_lastLoginDateKey, DateTime.now().toIso8601String());
        
        // إعادة تعيين حالة انتهاء الصلاحية
        _isTokenExpired = false;
        
        if (kDebugMode) {
          debugPrint('Login successful, session valid for 1 year');
        }
        
        return {
          'success': true,
          'data': data,
        };
      } else {
        final error = jsonDecode(response.body);
        if (kDebugMode) {
          debugPrint('Login failed: ${error['detail'] ?? 'Unknown error'}');
        }
        return {
          'success': false,
          'error': error['detail'] ?? 'حدث خطأ غير متوقع',
        };
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Exception in login: $e');
      }
      return {
        'success': false,
        'error': 'خطأ في الاتصال: $e',
      };
    }
  }

  // إنشاء حساب جديد
  static Future<Map<String, dynamic>> register({
    required String name,
    required String phoneNumber,
    required String password,
    required String place,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/register'),
        headers: _headers,
        body: jsonEncode({
          'name': name,
          'phone_number': phoneNumber,
          'password': password,
          'place': place,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        
        // حفظ التوكن
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('auth_token', data['access_token']);
        await prefs.setString('user_type', data['user_type']);
        
        // حفظ تاريخ آخر تسجيل دخول (للمدة سنة)
        await prefs.setString(_lastLoginDateKey, DateTime.now().toIso8601String());
        
        return {
          'success': true,
          'data': data,
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'error': error['detail'] ?? 'حدث خطأ غير متوقع',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'error': 'خطأ في الاتصال: $e',
      };
    }
  }

  // الحصول على معلومات المستخدم الحالي
  static Future<Map<String, dynamic>> getCurrentUser() async {
    try {
      // التحقق من انتهاء مدة الجلسة المحلية أولاً
      final isSessionExpired = await _isSessionExpired();
      if (isSessionExpired) {
        if (kDebugMode) {
          debugPrint('Session expired locally (exceeded 1 year)');
        }
        return {
          'success': false,
          'error': 'انتهت صلاحية الجلسة، يرجى تسجيل الدخول مرة أخرى',
          'token_expired': true,
        };
      }
      
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      
      if (token == null) {
        return {
          'success': false,
          'error': 'لم يتم تسجيل الدخول',
        };
      }

      final response = await http.get(
        Uri.parse('$baseUrl/auth/me'),
        headers: _getAuthHeaders(token),
      );

      // التحقق من انتهاء صلاحية التوكن
      if (_isTokenExpiredResponse(response)) {
        await _handleTokenExpiration();
        
        // محاولة إعادة تسجيل الدخول تلقائياً
        final refreshSuccess = await refreshToken();
        if (refreshSuccess) {
          return await getCurrentUser(); // إعادة المحاولة
        } else {
          return {
            'success': false,
            'error': 'انتهت صلاحية الجلسة، يرجى تسجيل الدخول مرة أخرى',
            'token_expired': true,
          };
        }
      }

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'data': data,
        };
      } else {
        final error = jsonDecode(response.body);
        if (kDebugMode) {
          debugPrint('API error in getCurrentUser: ${error['detail']}');
        }
        return {
          'success': false,
          'error': error['detail'] ?? 'حدث خطأ غير متوقع',
        };
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Exception in getCurrentUser: $e');
      }
      return {
        'success': false,
        'error': 'خطأ في الاتصال: $e',
      };
    }
  }

  // تحديث الملف الشخصي
  static Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> updates) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      
      if (token == null) {
        return {
          'success': false,
          'error': 'لم يتم تسجيل الدخول',
        };
      }

      final response = await http.put(
        Uri.parse('$baseUrl/users/profile'),
        headers: _getAuthHeaders(token),
        body: jsonEncode(updates),
      );

      // التحقق من انتهاء صلاحية التوكن
      if (_isTokenExpiredResponse(response)) {
        if (kDebugMode) {
          debugPrint('Token expired in updateProfile, attempting auto-refresh...');
        }
        await _handleTokenExpiration();
        
        // محاولة إعادة تسجيل الدخول تلقائياً
        final refreshSuccess = await refreshToken();
        if (refreshSuccess) {
          return await updateProfile(updates); // إعادة المحاولة
        } else {
          if (kDebugMode) {
            debugPrint('Failed to refresh token in updateProfile');
          }
          return {
            'success': false,
            'error': 'انتهت صلاحية الجلسة، يرجى تسجيل الدخول مرة أخرى',
            'token_expired': true,
          };
        }
      }

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'data': data,
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'error': error['detail'] ?? 'حدث خطأ غير متوقع',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'error': 'خطأ في الاتصال: $e',
      };
    }
  }

  // تسجيل الخروج
  static Future<Map<String, dynamic>> logout() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // مسح جميع بيانات الجلسة
      await prefs.remove('auth_token');
      await prefs.remove('user_type');
      await prefs.remove('user_phone');
      await prefs.remove('user_password');
      await prefs.setString('key', 'off');
      
      // إعادة تعيين حالة انتهاء الصلاحية
      _isTokenExpired = false;
      
      print('✅ Logout successful, session cleared');
      
      return {
        'success': true,
        'message': 'تم تسجيل الخروج بنجاح',
      };
    } catch (e) {
      print('💥 Error in logout: $e');
      return {
        'success': false,
        'error': 'خطأ في تسجيل الخروج: $e',
      };
    }
  }

  // الحصول على معلومات مستخدم بواسطة المعرف
  static Future<Map<String, dynamic>> getUserById(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      
      if (token == null) {
        return {
          'success': false,
          'error': 'لم يتم تسجيل الدخول',
        };
      }

      final response = await http.get(
        Uri.parse('$baseUrl/users/$userId'),
        headers: _getAuthHeaders(token),
      );

      // التحقق من انتهاء صلاحية التوكن
      if (_isTokenExpiredResponse(response)) {
        print('🔴 Token expired in getUserById, attempting auto-refresh...');
        await _handleTokenExpiration();
        
        // محاولة إعادة تسجيل الدخول تلقائياً
        final refreshSuccess = await refreshToken();
        if (refreshSuccess) {
          print('✅ Token refreshed successfully, retrying getUserById...');
          return await getUserById(userId); // إعادة المحاولة
        } else {
          print('❌ Failed to refresh token in getUserById');
          return {
            'success': false,
            'error': 'انتهت صلاحية الجلسة، يرجى تسجيل الدخول مرة أخرى',
            'token_expired': true,
          };
        }
      }

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'data': data,
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'error': error['detail'] ?? 'حدث خطأ غير متوقع',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'error': 'خطأ في الاتصال: $e',
      };
    }
  }

  // فحص حالة الاتصال
  static Future<bool> checkConnection() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/health'),
        headers: _headers,
      );
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  // الحصول على نوع المستخدم
  static Future<String?> getUserType() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('user_type');
  }

  // دالة للتحقق من حالة الجلسة
  static Future<Map<String, dynamic>> checkSessionStatus() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      final userType = prefs.getString('user_type');
      
      if (token == null || token.isEmpty) {
        return {
          'isLoggedIn': false,
          'message': 'لم يتم تسجيل الدخول',
        };
      }

      // التحقق من صحة التوكن
      final isValid = await isTokenValid();
      if (!isValid) {
        return {
          'isLoggedIn': false,
          'message': 'انتهت صلاحية الجلسة',
          'token_expired': true,
        };
      }

      return {
        'isLoggedIn': true,
        'userType': userType,
        'message': 'الجلسة صالحة',
      };
    } catch (e) {
      print('💥 Error checking session status: $e');
      return {
        'isLoggedIn': false,
        'message': 'خطأ في فحص حالة الجلسة',
      };
    }
  }

  // دالة للحصول على التوكن الحالي
  static Future<String?> getAuthToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('auth_token');
  }

  // الحصول على معرف المستخدم
  static Future<String?> getUserId() async {
    try {
      final user = await getCurrentUser();
      if (user['success']) {
        return user['data']['id'];
      }
      return null;
    } catch (e) {
      print('خطأ في الحصول على معرف المستخدم: $e');
      return null;
    }
  }

  // الحصول على اسم المستخدم
  static Future<String?> getUserName() async {
    try {
      final user = await getCurrentUser();
      if (user['success']) {
        return user['data']['name'];
      }
      return null;
    } catch (e) {
      print('خطأ في الحصول على اسم المستخدم: $e');
      return null;
    }
  }



  // حفظ بيانات إكمال الطلب
  static Future<Map<String, dynamic>> saveOrderCompletion(Map<String, dynamic> completionData) async {
    try {
      print('💾 بدء حفظ بيانات إكمال الطلب...');
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      
      if (token == null) {
        return {
          'success': false,
          'error': 'لم يتم تسجيل الدخول',
        };
      }

      print('📡 إرسال طلب حفظ إكمال الطلب إلى /orders/completion');
      final response = await http.post(
        Uri.parse('$baseUrl/orders/completion'),
        headers: {
          ..._getAuthHeaders(token),
          'Content-Type': 'application/json',
        },
        body: jsonEncode(completionData),
      );


      if (response.statusCode == 201) {
        final data = jsonDecode(response.body);
        print('✅ تم حفظ بيانات إكمال الطلب بنجاح');
        return {
          'success': true,
          'data': data,
        };
      } else {
        final error = jsonDecode(response.body);
        print('❌ خطأ في حفظ بيانات إكمال الطلب: $error');
        return {
          'success': false,
          'error': error['detail'] ?? 'خطأ في حفظ بيانات إكمال الطلب',
        };
      }
    } catch (e) {
      print('💥 خطأ في saveOrderCompletion: $e');
      return {
        'success': false,
        'error': 'خطأ في الاتصال بالخادم: $e',
      };
    }
  }

  // ===== دوال إدارة المستخدمين (للإدارة) =====

  // الحصول على جميع المستخدمين
  static Future<Map<String, dynamic>> getAllUsers() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      
      if (token == null) {
        return {
          'success': false,
          'error': 'لم يتم تسجيل الدخول',
        };
      }

      final response = await http.get(
        Uri.parse('$baseUrl/admin/users'),
        headers: _getAuthHeaders(token),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'data': data,
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'error': error['detail'] ?? 'حدث خطأ غير متوقع',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'error': 'خطأ في الاتصال: $e',
      };
    }
  }

  // تحديث دور المستخدم (سائق/مستخدم عادي)
  static Future<Map<String, dynamic>> updateUserRole(String userId, String newRole) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      
      if (token == null) {
        return {
          'success': false,
          'error': 'لم يتم تسجيل الدخول',
        };
      }

      final response = await http.put(
        Uri.parse('$baseUrl/admin/users/$userId/role'),
        headers: _getAuthHeaders(token),
        body: jsonEncode({
          'is_driver': newRole,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'data': data,
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'error': error['detail'] ?? 'حدث خطأ غير متوقع',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'error': 'خطأ في الاتصال: $e',
      };
    }
  }

  // حذف مستخدم
  static Future<Map<String, dynamic>> deleteUser(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      
      if (token == null) {
        return {
          'success': false,
          'error': 'لم يتم تسجيل الدخول',
        };
      }

      final response = await http.delete(
        Uri.parse('$baseUrl/admin/users/$userId'),
        headers: _getAuthHeaders(token),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'data': data,
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'error': error['detail'] ?? 'حدث خطأ غير متوقع',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'error': 'خطأ في الاتصال: $e',
      };
    }
  }

  // إضافة مستخدم جديد (من قبل الإدارة)
  static Future<Map<String, dynamic>> addUserByAdmin({
    required String name,
    required String phoneNumber,
    required String password,
    required String place,
    required String isDriver,
    required double money,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      
      if (token == null) {
        return {
          'success': false,
          'error': 'لم يتم تسجيل الدخول',
        };
      }

      final response = await http.post(
        Uri.parse('$baseUrl/admin/users'),
        headers: _getAuthHeaders(token),
        body: jsonEncode({
          'name': name,
          'phone_number': phoneNumber,
          'password': password,
          'place': place,
          'is_driver': isDriver,
          'money': money,
        }),
      );

      // التحقق من انتهاء صلاحية التوكن
      if (_isTokenExpiredResponse(response)) {
        print('🔴 Token expired in addUserByAdmin, attempting auto-refresh...');
        await _handleTokenExpiration();
        
        // محاولة إعادة تسجيل الدخول تلقائياً
        final refreshSuccess = await refreshToken();
        if (refreshSuccess) {
          print('✅ Token refreshed successfully, retrying addUserByAdmin...');
          return await addUserByAdmin(
            name: name,
            phoneNumber: phoneNumber,
            password: password,
            place: place,
            isDriver: isDriver,
            money: money,
          ); // إعادة المحاولة
        } else {
          print('❌ Failed to refresh token in addUserByAdmin');
          return {
            'success': false,
            'error': 'انتهت صلاحية الجلسة، يرجى تسجيل الدخول مرة أخرى',
            'token_expired': true,
          };
        }
      }

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'data': data,
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'error': error['detail'] ?? 'حدث خطأ غير متوقع',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'error': 'خطأ في الاتصال: $e',
      };
    }
  }

  // تحديث بيانات المستخدم (من قبل الإدارة)
  static Future<Map<String, dynamic>> updateUserByAdmin(
    String userId, {
    String? name,
    String? phoneNumber,
    String? place,
    String? isDriver,
    double? money,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      
      if (token == null) {
        return {
          'success': false,
          'error': 'لم يتم تسجيل الدخول',
        };
      }

      final updates = <String, dynamic>{};
      if (name != null) updates['name'] = name;
      if (phoneNumber != null) updates['phone_number'] = phoneNumber;
      if (place != null) updates['place'] = place;
      if (isDriver != null) updates['is_driver'] = isDriver;
      if (money != null) updates['money'] = money;

      final response = await http.put(
        Uri.parse('$baseUrl/admin/users/$userId'),
        headers: _getAuthHeaders(token),
        body: jsonEncode(updates),
      );

      // التحقق من انتهاء صلاحية التوكن
      if (_isTokenExpiredResponse(response)) {
        if (kDebugMode) {
          debugPrint('Token expired in updateUserByAdmin, attempting auto-refresh...');
        }
        await _handleTokenExpiration();
        
        // محاولة إعادة تسجيل الدخول تلقائياً
        final refreshSuccess = await refreshToken();
        if (refreshSuccess) {
          return await updateUserByAdmin(
            userId,
            name: name,
            phoneNumber: phoneNumber,
            place: place,
            isDriver: isDriver,
            money: money,
          ); // إعادة المحاولة
        } else {
          if (kDebugMode) {
            debugPrint('Failed to refresh token in updateUserByAdmin');
          }
          return {
            'success': false,
            'error': 'انتهت صلاحية الجلسة، يرجى تسجيل الدخول مرة أخرى',
            'token_expired': true,
          };
        }
      }

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'data': data,
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'error': error['detail'] ?? 'حدث خطأ غير متوقع',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'error': 'خطأ في الاتصال: $e',
      };
    }
  }

  // ===== دوال إدارة الطلبات =====

  // إنشاء طلب جديد
  static Future<Map<String, dynamic>> createOrder(Map<String, dynamic> orderData) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      
      if (token == null) {
        return {
          'success': false,
          'error': 'لم يتم تسجيل الدخول',
        };
      }

      final response = await http.post(
        Uri.parse('$baseUrl/orders'),
        headers: {
          ..._getAuthHeaders(token),
          'Content-Type': 'application/json',
        },
        body: jsonEncode(orderData),
      );

      // التحقق من انتهاء صلاحية التوكن
      if (_isTokenExpiredResponse(response)) {
        if (kDebugMode) {
          debugPrint('Token expired in createOrder, attempting auto-refresh...');
        }
        await _handleTokenExpiration();
        
        // محاولة إعادة تسجيل الدخول تلقائياً
        final refreshSuccess = await refreshToken();
        if (refreshSuccess) {
          return await createOrder(orderData); // إعادة المحاولة
        } else {
          if (kDebugMode) {
            debugPrint('Failed to refresh token in createOrder');
          }
          return {
            'success': false,
            'error': 'انتهت صلاحية الجلسة، يرجى تسجيل الدخول مرة أخرى',
            'token_expired': true,
          };
        }
      }

      if (response.statusCode == 201) {
        final data = jsonDecode(response.body);
        
        return {
          'success': true,
          'data': data,
          'id': data['id'],
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'error': error['detail'] ?? 'خطأ في إنشاء الطلب',
        };
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error in createOrder: $e');
      }
      return {
        'success': false,
        'error': 'خطأ في الاتصال بالخادم: $e',
      };
    }
  }

  // الحصول على طلبات المستخدم
  static Future<Map<String, dynamic>> getUserOrders() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      
      if (token == null) {
        return {
          'success': false,
          'error': 'لم يتم تسجيل الدخول',
        };
      }

      final response = await http.get(
        Uri.parse('$baseUrl/orders'),
        headers: _getAuthHeaders(token),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        
        // حماية إضافية من البيانات الفارغة
        if (data == null) {
          return {
            'success': false,
            'error': 'بيانات فارغة من الباك إند',
          };
        }
        
        // التحقق من أن البيانات تحتوي على الحقول المطلوبة
        if (data is! Map<String, dynamic>) {
          if (kDebugMode) {
            debugPrint('Invalid data format in getUserOrders: ${data.runtimeType}');
          }
          return {
            'success': false,
            'error': 'شكل البيانات غير صحيح',
          };
        }
        
        return {
          'success': true,
          'data': data,
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'error': error['detail'] ?? 'حدث خطأ غير متوقع',
        };
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error in getUserOrders: $e');
      }
      return {
        'success': false,
        'error': 'خطأ في الاتصال: $e',
      };
    }
  }

  // الحصول على الطلبات المعلقة للمستخدم
  static Future<List<Map<String, dynamic>>> getPendingOrders() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      
      if (token == null) {
        return [];
      }

      final response = await http.get(
        Uri.parse('$baseUrl/orders?status=pending'),
        headers: _getAuthHeaders(token),
      );
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        
        if (data['data'] is List) {
          return List<Map<String, dynamic>>.from(data['data']);
        }
        return [];
      } else {
        return [];
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error in getPendingOrders: $e');
      }
      return [];
    }
  }

  // الحصول على الطلبات المقبولة والمكتملة للسائق
  static Future<List<Map<String, dynamic>>> getDriverAcceptedAndCompletedOrders() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      
      if (token == null) {
        return [];
      }

      final response = await http.get(
        Uri.parse('$baseUrl/orders/driver/accepted-completed'),
        headers: _getAuthHeaders(token),
      );
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        
        if (data['data'] is List) {
          return List<Map<String, dynamic>>.from(data['data']);
        }
        return [];
      } else {
        return [];
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error in getDriverAcceptedAndCompletedOrders: $e');
      }
      return [];
    }
  }

  // تحديث حالة الطلب
  static Future<Map<String, dynamic>> updateOrderStatus(int orderId, String newStatus) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      
      if (token == null) {
        return {
          'success': false,
          'error': 'لم يتم تسجيل الدخول',
        };
      }

      final response = await http.put(
        Uri.parse('$baseUrl/orders/$orderId/status'),
        headers: _getAuthHeaders(token),
        body: jsonEncode({
          'status': newStatus,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'data': data,
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'error': error['detail'] ?? 'حدث خطأ غير متوقع',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'error': 'خطأ في الاتصال: $e',
      };
    }
  }

  // حذف طلب
  static Future<Map<String, dynamic>> deleteOrder(int orderId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      
      if (token == null) {
        return {
          'success': false,
          'error': 'لم يتم تسجيل الدخول',
        };
      }

      final response = await http.delete(
        Uri.parse('$baseUrl/orders/$orderId'),
        headers: _getAuthHeaders(token),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'data': data,
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'error': error['detail'] ?? 'حدث خطأ غير متوقع',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'error': 'خطأ في الاتصال: $e',
      };
    }
  }

  // ===== دوال التاريخ =====

  // الحصول على تاريخ المستخدم
  static Future<Map<String, dynamic>> getUserHistory(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      
      if (token == null) {
        return {
          'success': false,
          'error': 'لم يتم تسجيل الدخول',
        };
      }

      final response = await http.get(
        Uri.parse('$baseUrl/users/$userId/history'),
        headers: _getAuthHeaders(token),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'data': data,
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'error': error['detail'] ?? 'حدث خطأ غير متوقع',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'error': 'خطأ في الاتصال: $e',
      };
    }
  }

  // جلب الطلبات الجديدة للسائقين
  static Future<List<Map<String, dynamic>>> getNewOrdersForDrivers() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      
      if (token == null) {
        return [];
      }

      final response = await http.get(
        Uri.parse('$baseUrl/orders/new'),
        headers: _getAuthHeaders(token),
      );
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        
        if (data['data'] is List) {
          return List<Map<String, dynamic>>.from(data['data']);
        }
        return [];
      } else {
        return [];
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error in getNewOrdersForDrivers: $e');
      }
      return [];
    }
  }

  // قبول طلب من قبل السائق
  static Future<Map<String, dynamic>> acceptOrder(int orderId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      
      if (token == null) {
        return {
          'success': false,
          'error': 'لم يتم تسجيل الدخول',
        };
      }

      final response = await http.put(
        Uri.parse('$baseUrl/orders/$orderId/accept'),
        headers: _getAuthHeaders(token),
        body: jsonEncode({
          'status': 'accepted',
          'accepted_at': DateTime.now().toIso8601String(),
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'data': data,
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'error': error['detail'] ?? 'خطأ في قبول الطلب',
        };
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error in acceptOrder: $e');
      }
      return {
        'success': false,
        'error': 'خطأ في الاتصال بالخادم: $e',
      };
    }
  }

  // رفض طلب من قبل السائق
  static Future<Map<String, dynamic>> rejectOrder(int orderId, String reason) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      
      if (token == null) {
        return {
          'success': false,
          'error': 'لم يتم تسجيل الدخول',
        };
      }

      final response = await http.put(
        Uri.parse('$baseUrl/orders/$orderId/reject'),
        headers: _getAuthHeaders(token),
        body: jsonEncode({
          'status': 'rejected',
          'rejection_reason': reason,
          'rejected_at': DateTime.now().toIso8601String(),
        }),
      );
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'data': data,
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'error': error['detail'] ?? 'خطأ في رفض الطلب',
        };
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error in rejectOrder: $e');
      }
      return {
        'success': false,
        'error': 'خطأ في الاتصال بالخادم: $e',
      };
    }
  }

  // جلب حالة الطلب للمستخدم
  static Future<Map<String, dynamic>> getOrderStatus(int orderId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      
      if (token == null) {
        return {
          'success': false,
          'error': 'لم يتم تسجيل الدخول',
        };
      }

      final response = await http.get(
        Uri.parse('$baseUrl/orders/$orderId/status'),
        headers: _getAuthHeaders(token),
      );
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'data': data,
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'error': error['detail'] ?? 'خطأ في جلب حالة الطلب',
        };
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error in getOrderStatus: $e');
      }
      return {
        'success': false,
        'error': 'خطأ في الاتصال بالخادم: $e',
      };
    }
  }

  // جلب بيانات إكمال الطلب
  static Future<Map<String, dynamic>> getOrderCompletion(String orderId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      
      if (token == null) {
        return {
          'success': false,
          'error': 'لم يتم تسجيل الدخول',
        };
      }

      final response = await http.get(
        Uri.parse('$baseUrl/orders/$orderId/completion'),
        headers: _getAuthHeaders(token),
      );


      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'data': data['data'],
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'error': error['detail'] ?? 'خطأ في جلب بيانات إكمال الطلب',
        };
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error in getOrderCompletion: $e');
      }
      return {
        'success': false,
        'error': 'خطأ في الاتصال بالخادم: $e',
      };
    }
  }

  // جلب الطلبات المكتملة للإدارة
  static Future<Map<String, dynamic>> getCompletedOrders() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      
      if (token == null) {
        return {
          'success': false,
          'error': 'لم يتم تسجيل الدخول',
        };
      }

      final response = await http.get(
        Uri.parse('$baseUrl/admin/completed-orders'),
        headers: _getAuthHeaders(token),
      );


      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'data': data['data'],
          'message': data['message'],
        };
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'error': error['detail'] ?? 'خطأ في جلب الطلبات المكتملة',
        };
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error in getCompletedOrders: $e');
      }
      return {
        'success': false,
        'error': 'خطأ في الاتصال بالخادم: $e',
      };
    }
  }

  // استقطاع مبلغ من رصيد السائق
    static Future<Map<String, dynamic>> deductDriverBalance(String driverId, int amount) async {
    try {
      print('💰 بدء استقطاع $amount دينار من رصيد السائق #$driverId...');
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      
      if (token == null) {
        return {
          'success': false,
          'error': 'لم يتم تسجيل الدخول',
        };
      }
  
      print('📡 إرسال طلب إلى /drivers/$driverId/deduct-balance');
      final response = await http.post(
        Uri.parse('$baseUrl/drivers/$driverId/deduct-balance'),
        headers: _getAuthHeaders(token),
        body: jsonEncode({
          'amount': amount,
        }),
      );
  
  
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        print('✅ تم استقطاع المبلغ بنجاح');
        return {
          'success': true,
          'data': data['data'],
          'message': data['message'],
        };
      } else {
        final error = jsonDecode(response.body);
        print('❌ خطأ في استقطاع المبلغ: $error');
        return {
          'success': false,
          'error': error['detail'] ?? 'خطأ في استقطاع المبلغ',
        };
      }
    } catch (e) {
      print('💥 خطأ في deductDriverBalance: $e');
      return {
        'success': false,
        'error': 'خطأ في الاتصال بالخادم: $e',
      };
    }
  }

  // ====== صفحة الملف الشخصي ======

  /// جلب ملف المستخدم الشخصي
  static Future<Map<String, dynamic>> getUserProfile(String userId) async {
    try {
      print('👤 جلب ملف المستخدم #$userId...');
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      
      if (token == null) {
        return {
          'success': false,
          'error': 'لم يتم تسجيل الدخول',
        };
      }
  
      final response = await http.get(
        Uri.parse('$baseUrl/users/$userId/profile'),
        headers: _getAuthHeaders(token),
      );
  
      print('📱 حالة الاستجابة: ${response.statusCode}');
  
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        print('✅ تم جلب ملف المستخدم بنجاح');
        return {
          'success': true,
          'data': data['data'],
        };
      } else {
        final error = jsonDecode(response.body);
        print('❌ خطأ في جلب ملف المستخدم: $error');
        return {
          'success': false,
          'error': error['detail'] ?? 'خطأ في جلب ملف المستخدم',
        };
      }
    } catch (e) {
      print('💥 خطأ في getUserProfile: $e');
      return {
        'success': false,
        'error': 'خطأ في الاتصال بالخادم: $e',
      };
    }
  }

  /// تحديث ملف المستخدم الشخصي
  static Future<Map<String, dynamic>> updateUserProfile(
    String userId,
    Map<String, dynamic> profileData,
  ) async {
    try {
      print('✏️ تحديث ملف المستخدم #$userId...');
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      
      if (token == null) {
        return {
          'success': false,
          'error': 'لم يتم تسجيل الدخول',
        };
      }
  
      final response = await http.put(
        Uri.parse('$baseUrl/users/$userId/profile'),
        headers: _getAuthHeaders(token),
        body: jsonEncode(profileData),
      );
  
  
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        print('✅ تم تحديث ملف المستخدم بنجاح');
        return {
          'success': true,
          'data': data,
          'message': data['message'],
        };
      } else {
        final error = jsonDecode(response.body);
        print('❌ خطأ في تحديث ملف المستخدم: $error');
        return {
          'success': false,
          'error': error['detail'] ?? 'خطأ في تحديث ملف المستخدم',
        };
      }
    } catch (e) {
      print('💥 خطأ في updateUserProfile: $e');
      return {
        'success': false,
        'error': 'خطأ في الاتصال بالخادم: $e',
      };
    }
  }

  // ====== نظام شحن البطاقة ======

  /// شحن بطاقة المستخدم
  static Future<Map<String, dynamic>> chargeUserCard(String code, int amount) async {
    try {
      print('💳 شحن البطاقة بكود $code بمبلغ $amount دينار...');
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      
      if (token == null) {
        return {
          'success': false,
          'error': 'لم يتم تسجيل الدخول',
        };
      }
  
      final response = await http.post(
        Uri.parse('$baseUrl/cards/charge'),
        headers: _getAuthHeaders(token),
        body: jsonEncode({
          'code': code,
          'amount': amount,
        }),
      );
  
  
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        print('✅ تم شحن البطاقة بنجاح');
        return {
          'success': true,
          'data': data['data'],
          'message': data['message'],
        };
      } else {
        final error = jsonDecode(response.body);
        print('❌ خطأ في شحن البطاقة: $error');
        return {
          'success': false,
          'error': error['detail'] ?? 'خطأ في شحن البطاقة',
        };
      }
    } catch (e) {
      print('💥 خطأ في chargeUserCard: $e');
      return {
        'success': false,
        'error': 'خطأ في الاتصال بالخادم: $e',
      };
    }
  }

  /// التحقق من صحة كود الشحن
  static Future<Map<String, dynamic>> validateCardCode(String code) async {
    try {
      print('🔍 التحقق من صحة كود الشحن $code...');
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      
      if (token == null) {
        return {
          'success': false,
          'error': 'لم يتم تسجيل الدخول',
        };
      }
  
      final response = await http.get(
        Uri.parse('$baseUrl/cards/validate/$code'),
        headers: _getAuthHeaders(token),
      );
  
      print('📱 حالة الاستجابة: ${response.statusCode}');
  
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        print('✅ تم التحقق من كود الشحن');
        return {
          'success': true,
          'valid': true,
          'data': data['data'] ?? data,
          'message': data['message'] ?? 'كود الشحن صحيح',
        };
      } else {
        final error = jsonDecode(response.body);
        print('❌ خطأ في التحقق من كود الشحن: $error');
        return {
          'success': false,
          'error': error['detail'] ?? 'خطأ في التحقق من كود الشحن',
        };
      }
    } catch (e) {
      print('💥 خطأ في validateCardCode: $e');
      return {
        'success': false,
        'error': 'خطأ في الاتصال بالخادم: $e',
      };
    }
  }

  // ====== إدارة أكواد الشحن للمديرين ======

  /// جلب جميع أكواد الشحن
  static Future<Map<String, dynamic>> getAllCards() async {
    try {
      print('💳 جلب جميع أكواد الشحن...');
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      
      if (token == null) {
        return {
          'success': false,
          'error': 'لم يتم تسجيل الدخول',
        };
      }
  
      final response = await http.get(
        Uri.parse('$baseUrl/admin/cards'),
        headers: _getAuthHeaders(token),
      );
  
      print('📱 حالة الاستجابة: ${response.statusCode}');
  
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        print('✅ تم جلب أكواد الشحن بنجاح');
        return {
          'success': true,
          'data': data['data'],
          'count': data['count'],
        };
      } else {
        final error = jsonDecode(response.body);
        print('❌ خطأ في جلب أكواد الشحن: $error');
        return {
          'success': false,
          'error': error['detail'] ?? 'خطأ في جلب أكواد الشحن',
        };
      }
    } catch (e) {
      print('💥 خطأ في getAllCards: $e');
      return {
        'success': false,
        'error': 'خطأ في الاتصال بالخادم: $e',
      };
    }
  }

  /// إنشاء كود شحن جديد
  static Future<Map<String, dynamic>> createCardCode(String code, int amount) async {
    try {
      print('💳 إنشاء كود شحن جديد: $code - $amount دينار...');
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      
      if (token == null) {
        return {
          'success': false,
          'error': 'لم يتم تسجيل الدخول',
        };
      }
  
      final response = await http.post(
        Uri.parse('$baseUrl/admin/cards'),
        headers: _getAuthHeaders(token),
        body: jsonEncode({
          'code': code,
          'amount': amount,
        }),
      );
  
  
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        print('✅ تم إنشاء كود الشحن بنجاح');
        return {
          'success': true,
          'data': data['data'],
          'message': data['message'],
        };
      } else {
        final error = jsonDecode(response.body);
        print('❌ خطأ في إنشاء كود الشحن: $error');
        return {
          'success': false,
          'error': error['detail'] ?? 'خطأ في إنشاء كود الشحن',
        };
      }
    } catch (e) {
      print('💥 خطأ في createCardCode: $e');
      return {
        'success': false,
        'error': 'خطأ في الاتصال بالخادم: $e',
      };
    }
  }

  /// حذف كود شحن
  static Future<Map<String, dynamic>> deleteCardCode(int cardId) async {
    try {
      print('🗑️ حذف كود الشحن #$cardId...');
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      
      if (token == null) {
        return {
          'success': false,
          'error': 'لم يتم تسجيل الدخول',
        };
      }
  
      final response = await http.delete(
        Uri.parse('$baseUrl/admin/cards/$cardId'),
        headers: _getAuthHeaders(token),
      );
  
  
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        print('✅ تم حذف كود الشحن بنجاح');
        return {
          'success': true,
          'message': data['message'],
        };
      } else {
        final error = jsonDecode(response.body);
        print('❌ خطأ في حذف كود الشحن: $error');
        return {
          'success': false,
          'error': error['detail'] ?? 'خطأ في حذف كود الشحن',
        };
      }
    } catch (e) {
      print('💥 خطأ في deleteCardCode: $e');
      return {
        'success': false,
        'error': 'خطأ في الاتصال بالخادم: $e',
      };
    }
  }

  // ====== شحن رصيد المستخدم للمديرين ======

  /// شحن رصيد المستخدم
  static Future<Map<String, dynamic>> chargeUserBalance(String userId, int amount) async {
    try {
      print('💰 شحن رصيد المستخدم #$userId بمبلغ $amount دينار...');
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      
      if (token == null) {
        return {
          'success': false,
          'error': 'لم يتم تسجيل الدخول',
        };
      }
  
      final response = await http.post(
        Uri.parse('$baseUrl/admin/users/$userId/charge-balance'),
        headers: _getAuthHeaders(token),
        body: jsonEncode({
          'amount': amount,
        }),
      );
  

      // التحقق من انتهاء صلاحية التوكن
      if (_isTokenExpiredResponse(response)) {
        print('🔴 Token expired in chargeUserBalance, attempting auto-refresh...');
        await _handleTokenExpiration();
        
        // محاولة إعادة تسجيل الدخول تلقائياً
        final refreshSuccess = await refreshToken();
        if (refreshSuccess) {
          print('✅ Token refreshed successfully, retrying chargeUserBalance...');
          return await chargeUserBalance(userId, amount); // إعادة المحاولة
        } else {
          print('❌ Failed to refresh token in chargeUserBalance');
          return {
            'success': false,
            'error': 'انتهت صلاحية الجلسة، يرجى تسجيل الدخول مرة أخرى',
            'token_expired': true,
          };
        }
      }

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        print('✅ تم شحن رصيد المستخدم بنجاح');
        return {
          'success': true,
          'data': data['data'],
          'message': data['message'],
        };
      } else {
        final error = jsonDecode(response.body);
        print('❌ خطأ في شحن رصيد المستخدم: $error');
        return {
          'success': false,
          'error': error['detail'] ?? 'خطأ في شحن رصيد المستخدم',
        };
      }
    } catch (e) {
      print('💥 خطأ في chargeUserBalance: $e');
              return {
          'success': false,
          'error': 'خطأ في الاتصال بالخادم: $e',
        };
      }
    }

  // ====== إدارة البانرات للمديرين ======

  /// جلب جميع البانرات
  static Future<Map<String, dynamic>> getAllBanners() async {
    try {
      print('🖼️ جلب جميع البانرات...');
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      
      if (token == null) {
        return {
          'success': false,
          'error': 'لم يتم تسجيل الدخول',
        };
      }
  
      final response = await http.get(
        Uri.parse('$baseUrl/admin/banners'),
        headers: _getAuthHeaders(token),
      );
  
            print('📱 حالة الاستجابة: ${response.statusCode}');

      // التحقق من انتهاء صلاحية التوكن
      if (_isTokenExpiredResponse(response)) {
        print('🔴 Token expired in getAllBanners, attempting auto-refresh...');
        await _handleTokenExpiration();
        
        // محاولة إعادة تسجيل الدخول تلقائياً
        final refreshSuccess = await refreshToken();
        if (refreshSuccess) {
          print('✅ Token refreshed successfully, retrying getAllBanners...');
          return await getAllBanners(); // إعادة المحاولة
        } else {
          print('❌ Failed to refresh token in getAllBanners');
          return {
            'success': false,
            'error': 'انتهت صلاحية الجلسة، يرجى تسجيل الدخول مرة أخرى',
            'token_expired': true,
          };
        }
      }

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        print('✅ تم جلب البانرات بنجاح');
        return {
          'success': true,
          'data': data['data'],
          'count': data['count'],
        };
      } else {
        final error = jsonDecode(response.body);
        print('❌ خطأ في جلب البانرات: $error');
        return {
          'success': false,
          'error': error['detail'] ?? 'خطأ في جلب البانرات',
        };
      }
    } catch (e) {
      print('💥 خطأ في getAllBanners: $e');
      return {
        'success': false,
        'error': 'خطأ في الاتصال بالخادم: $e',
      };
    }
  }

  /// إنشاء بانر جديد
  static Future<Map<String, dynamic>> createBanner(Map<String, dynamic> bannerData) async {
    try {
      print('🖼️ إنشاء بانر جديد...');
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      
      if (token == null) {
        return {
          'success': false,
          'error': 'لم يتم تسجيل الدخول',
        };
      }
  
      final response = await http.post(
        Uri.parse('$baseUrl/admin/banners'),
        headers: _getAuthHeaders(token),
        body: jsonEncode(bannerData),
      );
  

      // التحقق من انتهاء صلاحية التوكن
      if (_isTokenExpiredResponse(response)) {
        print('🔴 Token expired in createBanner, attempting auto-refresh...');
        await _handleTokenExpiration();
        
        // محاولة إعادة تسجيل الدخول تلقائياً
        final refreshSuccess = await refreshToken();
        if (refreshSuccess) {
          print('✅ Token refreshed successfully, retrying createBanner...');
          return await createBanner(bannerData); // إعادة المحاولة
        } else {
          print('❌ Failed to refresh token in createBanner');
          return {
            'success': false,
            'error': 'انتهت صلاحية الجلسة، يرجى تسجيل الدخول مرة أخرى',
            'token_expired': true,
          };
        }
      }

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        print('✅ تم إنشاء البانر بنجاح');
        return {
          'success': true,
          'data': data['data'],
          'message': data['message'],
        };
      } else {
        final error = jsonDecode(response.body);
        print('❌ خطأ في إنشاء البانر: $error');
        return {
          'success': false,
          'error': error['detail'] ?? 'خطأ في إنشاء البانر',
        };
      }
    } catch (e) {
      print('💥 خطأ في createBanner: $e');
      return {
        'success': false,
        'error': 'خطأ في الاتصال بالخادم: $e',
      };
    }
  }

  /// تحديث بانر
  static Future<Map<String, dynamic>> updateBanner(int bannerId, Map<String, dynamic> bannerData) async {
    try {
      print('✏️ تحديث البانر #$bannerId...');
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      
      if (token == null) {
        return {
          'success': false,
          'error': 'لم يتم تسجيل الدخول',
        };
      }
  
      final response = await http.put(
        Uri.parse('$baseUrl/admin/banners/$bannerId'),
        headers: _getAuthHeaders(token),
        body: jsonEncode(bannerData),
      );
  

      // التحقق من انتهاء صلاحية التوكن
      if (_isTokenExpiredResponse(response)) {
        print('🔴 Token expired in updateBanner, attempting auto-refresh...');
        await _handleTokenExpiration();
        
        // محاولة إعادة تسجيل الدخول تلقائياً
        final refreshSuccess = await refreshToken();
        if (refreshSuccess) {
          print('✅ Token refreshed successfully, retrying updateBanner...');
          return await updateBanner(bannerId, bannerData); // إعادة المحاولة
        } else {
          print('❌ Failed to refresh token in updateBanner');
          return {
            'success': false,
            'error': 'انتهت صلاحية الجلسة، يرجى تسجيل الدخول مرة أخرى',
            'token_expired': true,
          };
        }
      }

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        print('✅ تم تحديث البانر بنجاح');
        return {
          'success': true,
          'message': data['message'],
        };
      } else {
        final error = jsonDecode(response.body);
        print('❌ خطأ في تحديث البانر: $error');
        return {
          'success': false,
          'error': error['detail'] ?? 'خطأ في تحديث البانر',
        };
      }
    } catch (e) {
      print('💥 خطأ في updateBanner: $e');
      return {
        'success': false,
        'error': 'خطأ في الاتصال بالخادم: $e',
      };
    }
  }

  /// رفع صورة بانر
  static Future<Map<String, dynamic>> uploadBannerImage(dynamic imageFile) async {
    try {
      print('📤 رفع صورة بانر...');
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      
      if (token == null) {
        return {
          'success': false,
          'error': 'لم يتم تسجيل الدخول',
        };
      }

      // قراءة الصورة
      Uint8List? imageBytes;
      String? fileName;
      String? mimeType;
      
      try {
        if (imageFile is File) {
          // Flutter Mobile - File مباشرة
          imageBytes = await imageFile.readAsBytes();
          fileName = imageFile.path.split('/').last;
          
          // تحديد نوع الملف من الامتداد
          final extension = fileName.split('.').last.toLowerCase();
          if (extension == 'png') {
            mimeType = 'image/png';
          } else if (extension == 'jpg' || extension == 'jpeg') {
            mimeType = 'image/jpeg';
          } else if (extension == 'gif') {
            mimeType = 'image/gif';
          } else if (extension == 'webp') {
            mimeType = 'image/webp';
          } else {
            mimeType = 'image/jpeg'; // افتراضي
          }
        } else if (imageFile is XFile) {
          // Flutter Web/Mobile - XFile
          fileName = imageFile.name.isNotEmpty ? imageFile.name : 'image.jpg';
          
          // تحديد نوع الملف من الامتداد
          final extension = fileName.split('.').last.toLowerCase();
          if (extension == 'png') {
            mimeType = 'image/png';
          } else if (extension == 'jpg' || extension == 'jpeg') {
            mimeType = 'image/jpeg';
          } else if (extension == 'gif') {
            mimeType = 'image/gif';
          } else if (extension == 'webp') {
            mimeType = 'image/webp';
          } else {
            mimeType = 'image/jpeg'; // افتراضي
          }
          
          // قراءة الصورة
          try {
            // محاولة قراءة كـ Stream (للويب)
            final stream = imageFile.openRead();
            final completer = Completer<Uint8List>();
            final chunks = <int>[];
            
            stream.listen(
              (chunk) => chunks.addAll(chunk),
              onDone: () => completer.complete(Uint8List.fromList(chunks)),
              onError: (error) => completer.completeError(error),
              cancelOnError: false,
            );
            
            imageBytes = await completer.future.timeout(
              const Duration(seconds: 30),
              onTimeout: () {
                completer.completeError('Timeout reading image');
                return Uint8List(0);
              },
            );
          } catch (streamError) {
            print('⚠️ فشل في قراءة Stream، جرب استخدام path: $streamError');
            // محاولة أخيرة - استخدام path (للأجهزة المحمولة)
            try {
              if (imageFile.path.isNotEmpty) {
                final file = File(imageFile.path);
                if (await file.exists()) {
                  imageBytes = await file.readAsBytes();
                } else {
                  throw Exception('الملف غير موجود في المسار: ${imageFile.path}');
                }
              } else {
                throw Exception('لا يوجد مسار للصورة');
              }
            } catch (pathError) {
              print('❌ فشل في قراءة من المسار: $pathError');
              return {
                'success': false,
                'error': 'فشل في قراءة الصورة. تأكد من أن الصورة موجودة وجرب مرة أخرى',
              };
            }
          }
        } else {
          return {
            'success': false,
            'error': 'نوع الملف غير مدعوم. يرجى اختيار صورة',
          };
        }
      } catch (e) {
        print('❌ خطأ في قراءة الصورة: $e');
        return {
          'success': false,
          'error': 'فشل في قراءة الصورة: ${e.toString()}',
        };
      }

      if (imageBytes.isEmpty) {
        return {
          'success': false,
          'error': 'فشل في قراءة الصورة أو الصورة فارغة',
        };
      }

      // التأكد من وجود mimeType و fileName (مضمون أنهما ليسا null بعد التحقق أعلاه)
      final finalMimeType = mimeType; // مضمون أنه غير null
      final finalFileName = fileName; // مضمون أنه غير null

      print('✅ تم قراءة الصورة بنجاح: $finalFileName, الحجم: ${imageBytes.length} bytes, النوع: $finalMimeType');

      // إنشاء multipart request
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/admin/banners/upload-image'),
      );

      // إضافة headers
      request.headers.addAll(_getAuthHeaders(token));

      // إضافة الملف مع نوع المحتوى الصحيح
      request.files.add(
        http.MultipartFile.fromBytes(
          'file',
          imageBytes,
          filename: finalFileName,
          contentType: MediaType.parse(finalMimeType),
        ),
      );

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);


      // التحقق من انتهاء صلاحية التوكن
      if (_isTokenExpiredResponse(response)) {
        print('🔴 Token expired in uploadBannerImage, attempting auto-refresh...');
        await _handleTokenExpiration();
        
        // محاولة إعادة تسجيل الدخول تلقائياً
        final refreshSuccess = await refreshToken();
        if (refreshSuccess) {
          print('✅ Token refreshed successfully, retrying uploadBannerImage...');
          return await uploadBannerImage(imageFile); // إعادة المحاولة
        } else {
          print('❌ Failed to refresh token in uploadBannerImage');
          return {
            'success': false,
            'error': 'انتهت صلاحية الجلسة، يرجى تسجيل الدخول مرة أخرى',
            'token_expired': true,
          };
        }
      }

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        print('✅ تم رفع الصورة بنجاح');
        return {
          'success': true,
          'data': data['data'],
          'message': data['message'],
        };
      } else {
        final error = jsonDecode(response.body);
        print('❌ خطأ في رفع الصورة: $error');
        return {
          'success': false,
          'error': error['detail'] ?? 'خطأ في رفع الصورة',
        };
      }
    } catch (e) {
      print('💥 خطأ في uploadBannerImage: $e');
      return {
        'success': false,
        'error': 'خطأ في الاتصال بالخادم: $e',
      };
    }
  }

  /// حذف بانر
  static Future<Map<String, dynamic>> deleteBanner(int bannerId) async {
    try {
      print('🗑️ حذف البانر #$bannerId...');
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      
      if (token == null) {
        return {
          'success': false,
          'error': 'لم يتم تسجيل الدخول',
        };
      }
  
      final response = await http.delete(
        Uri.parse('$baseUrl/admin/banners/$bannerId'),
        headers: _getAuthHeaders(token),
      );
  

      // التحقق من انتهاء صلاحية التوكن
      if (_isTokenExpiredResponse(response)) {
        print('🔴 Token expired in deleteBanner, attempting auto-refresh...');
        await _handleTokenExpiration();
        
        // محاولة إعادة تسجيل الدخول تلقائياً
        final refreshSuccess = await refreshToken();
        if (refreshSuccess) {
          print('✅ Token refreshed successfully, retrying deleteBanner...');
          return await deleteBanner(bannerId); // إعادة المحاولة
        } else {
          print('❌ Failed to refresh token in deleteBanner');
          return {
            'success': false,
            'error': 'انتهت صلاحية الجلسة، يرجى تسجيل الدخول مرة أخرى',
            'token_expired': true,
          };
        }
      }

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        print('✅ تم حذف البانر بنجاح');
        return {
          'success': true,
          'message': data['message'],
        };
      } else {
        final error = jsonDecode(response.body);
        print('❌ خطأ في حذف البانر: $error');
        return {
          'success': false,
          'error': error['detail'] ?? 'خطأ في حذف البانر',
        };
      }
    } catch (e) {
      print('💥 خطأ في deleteBanner: $e');
      return {
        'success': false,
        'error': 'خطأ في الاتصال بالخادم: $e',
      };
    }
  }

  /// جلب البانرات النشطة (للجميع)
  static Future<Map<String, dynamic>> getActiveBanners() async {
    try {
      print('🖼️ جلب البانرات النشطة...');
  
      final response = await http.get(
        Uri.parse('$baseUrl/banners/active'),
        headers: {'Content-Type': 'application/json'},
      );
  
      print('📱 حالة الاستجابة: ${response.statusCode}');
  
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        print('✅ تم جلب البانرات النشطة بنجاح');
        return {
          'success': true,
          'data': data['data'],
          'count': data['count'],
        };
      } else {
        final error = jsonDecode(response.body);
        print('❌ خطأ في جلب البانرات النشطة: $error');
        return {
          'success': false,
          'error': error['detail'] ?? 'خطأ في جلب البانرات النشطة',
        };
      }
    } catch (e) {
      print('💥 خطأ في getActiveBanners: $e');
      return {
        'success': false,
        'error': 'خطأ في الاتصال بالخادم: $e',
      };
    }
  }


}
