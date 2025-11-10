import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:wasil_driver/services/api_service.dart';
import 'package:wasil_driver/screens/complete_order_screen.dart';

class DriverOrderDetailsScreen extends StatefulWidget {
  final Map<String, dynamic> orderData;

  const DriverOrderDetailsScreen({
    super.key,
    required this.orderData,
  });

  @override
  State<DriverOrderDetailsScreen> createState() => _DriverOrderDetailsScreenState();
}

class _DriverOrderDetailsScreenState extends State<DriverOrderDetailsScreen> {
  MapController? _mapController;
  LatLng? _driverLocation;
  LatLng? _pickupLocation;
  LatLng? _destinationLocation;
  bool _isLoading = true;
  Timer? _locationTimer;
  String _currentStatus = 'viewing'; // viewing, coming, arrived, completed

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _initializeLocations();
    _startLocationUpdates();
  }

  @override
  void dispose() {
    _locationTimer?.cancel();
    super.dispose();
  }

  void _initializeLocations() {
    try {
      print('🔍 تهيئة المواقع من بيانات الطلب...');
      
      // البحث عن إحداثيات نقطة الانطلاق
      double? pickupLat, pickupLng;
      if (widget.orderData['la2'] != null && widget.orderData['lo2'] != null) {
        pickupLat = double.tryParse(widget.orderData['la2'].toString()) ?? 0.0;
        pickupLng = double.tryParse(widget.orderData['lo2'].toString()) ?? 0.0;
        print('✅ نقطة الانطلاق من la2/lo2: $pickupLat, $pickupLng');
      } else if (widget.orderData['pickup_lat'] != null && widget.orderData['pickup_lng'] != null) {
        pickupLat = double.tryParse(widget.orderData['pickup_lat'].toString()) ?? 0.0;
        pickupLng = double.tryParse(widget.orderData['pickup_lng'].toString()) ?? 0.0;
        print('✅ نقطة الانطلاق من pickup_lat/pickup_lng: $pickupLat, $pickupLng');
      }

      // البحث عن إحداثيات الوجهة
      double? destLat, destLng;
      if (widget.orderData['la3'] != null && widget.orderData['lo3'] != null) {
        destLat = double.tryParse(widget.orderData['la3'].toString()) ?? 0.0;
        destLng = double.tryParse(widget.orderData['lo3'].toString()) ?? 0.0;
        print('✅ الوجهة من la3/lo3: $destLat, $destLng');
      } else if (widget.orderData['destination_lat'] != null && widget.orderData['destination_lng'] != null) {
        destLat = double.tryParse(widget.orderData['destination_lat'].toString()) ?? 0.0;
        destLng = double.tryParse(widget.orderData['destination_lng'].toString()) ?? 0.0;
        print('✅ الوجهة من destination_lat/destination_lng: $destLat, $destLng');
      }

      // تعيين المواقع
      if (pickupLat != null && pickupLng != null && pickupLat != 0.0 && pickupLng != 0.0) {
        _pickupLocation = LatLng(pickupLat, pickupLng);
        print('✅ تم تعيين نقطة الانطلاق: ${_pickupLocation!.latitude}, ${_pickupLocation!.longitude}');
      }

      if (destLat != null && destLng != null && destLat != 0.0 && destLng != 0.0) {
        _destinationLocation = LatLng(destLat, destLng);
        print('✅ تم تعيين الوجهة: ${_destinationLocation!.latitude}, ${_destinationLocation!.longitude}');
      }

      // الموقع الحالي للسائق (افتراضي - يمكن تحديثه لاحقاً)
      _driverLocation = _pickupLocation ?? const LatLng(33.3152, 44.3661);
      print('🚗 موقع السائق: ${_driverLocation!.latitude}, ${_driverLocation!.longitude}');

      // إيقاف التحميل فوراً
      setState(() {
        _isLoading = false;
      });

      // تحريك الخريطة بعد فترة قصيرة
      Future.delayed(const Duration(milliseconds: 100), () {
        if (mounted) {
          _fitMapToBounds();
        }
      });
      
      print('🗺️ تم تهيئة المواقع بنجاح');
    } catch (e) {
      print('❌ خطأ في تهيئة المواقع: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _startLocationUpdates() {
    // تحديث موقع السائق كل 10 ثوان
    _locationTimer = Timer.periodic(const Duration(seconds: 10), (timer) {
      _updateDriverLocation();
    });
  }

  Future<void> _updateDriverLocation() async {
    try {
      // هنا يمكن إضافة كود لجلب الموقع الحالي للسائق
      print('تحديث موقع السائق...');
    } catch (e) {
      print('خطأ في تحديث موقع السائق: $e');
    }
  }

  void _fitMapToBounds() {
    print('🗺️ تحريك الخريطة...');
    
    if (_mapController != null) {
      if (_pickupLocation != null && _destinationLocation != null) {
        // إذا كان لدينا كلا الموقعين، احسب المركز المتوسط
        final centerLat = (_pickupLocation!.latitude + _destinationLocation!.latitude) / 2;
        final centerLng = (_pickupLocation!.longitude + _destinationLocation!.longitude) / 2;
        
        // حساب المسافة بين النقطتين
        final latDiff = (_pickupLocation!.latitude - _destinationLocation!.latitude).abs();
        final lngDiff = (_pickupLocation!.longitude - _destinationLocation!.longitude).abs();
        final maxDiff = latDiff > lngDiff ? latDiff : lngDiff;
        
        // تحديد مستوى التكبير بناءً على المسافة (أسرع)
        double zoom = 12.0; // تقليل التكبير الأولي
        if (maxDiff < 0.001) {
          zoom = 16.0; // قريب جداً
        } else if (maxDiff < 0.01) zoom = 14.0; // قريب
        else if (maxDiff < 0.1) zoom = 12.0; // متوسط
        else zoom = 10.0; // بعيد
        
        print('✅ تحريك الخريطة للمركز: $centerLat, $centerLng (zoom: $zoom)');
        _mapController!.move(LatLng(centerLat, centerLng), zoom);
      } else if (_pickupLocation != null) {
        // إذا كان لدينا فقط نقطة الانطلاق
        print('✅ تحريك الخريطة لنقطة الانطلاق (zoom: 13)');
        _mapController!.move(_pickupLocation!, 13.0);
      } else if (_destinationLocation != null) {
        // إذا كان لدينا فقط الوجهة
        print('✅ تحريك الخريطة للوجهة (zoom: 13)');
        _mapController!.move(_destinationLocation!, 13.0);
      } else {
        // إذا لم يكن لدينا أي موقع، استخدم الموقع الافتراضي
        print('⚠️ استخدام الموقع الافتراضي (zoom: 10)');
        _mapController!.move(const LatLng(33.3152, 44.3661), 10.0);
      }
    } else {
      print('❌ MapController غير متاح');
    }
  }

  // فتح Waze للذهاب إلى نقطة الانطلاق
  Future<void> _openWazeToPickup() async {
    if (_pickupLocation != null) {
      final url = 'waze://?ll=${_pickupLocation!.latitude},${_pickupLocation!.longitude}&navigate=yes';
      if (await canLaunchUrl(Uri.parse(url))) {
        await launchUrl(Uri.parse(url));
      } else {
        // إذا لم يكن Waze مثبت، افتح في المتصفح
        final webUrl = 'https://waze.com/ul?ll=${_pickupLocation!.latitude},${_pickupLocation!.longitude}&navigate=yes';
        await launchUrl(Uri.parse(webUrl));
      }
    }
  }

  // فتح Waze للذهاب إلى الوجهة
  Future<void> _openWazeToDestination() async {
    if (_destinationLocation != null) {
      final url = 'waze://?ll=${_destinationLocation!.latitude},${_destinationLocation!.longitude}&navigate=yes';
      if (await canLaunchUrl(Uri.parse(url))) {
        await launchUrl(Uri.parse(url));
      } else {
        // إذا لم يكن Waze مثبت، افتح في المتصفح
        final webUrl = 'https://waze.com/ul?ll=${_destinationLocation!.latitude},${_destinationLocation!.longitude}&navigate=yes';
        await launchUrl(Uri.parse(webUrl));
      }
    }
  }

  // قبول الطلب
  Future<void> _acceptOrder() async {
    try {
      final orderId = int.parse(widget.orderData['id'].toString());
      print('✅ محاولة قبول الطلب #$orderId...');
      
      final result = await ApiService.acceptOrder(orderId);
      
      if (result['success']) {
        print('✅ تم قبول الطلب بنجاح');
        
        setState(() {
          _currentStatus = 'coming';
        });
        
        // إظهار رسالة نجاح
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('تم قبول الطلب بنجاح! 🎉'),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 3),
            ),
          );
        }
      } else {
        print('❌ فشل في قبول الطلب: ${result['message']}');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('فشل في قبول الطلب: ${result['message']}'),
              backgroundColor: Colors.red,
              duration: Duration(seconds: 3),
            ),
          );
        }
      }
    } catch (e) {
      print('💥 خطأ في قبول الطلب: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('حدث خطأ أثناء قبول الطلب: $e'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 3),
          ),
        );
      }
    }
  }

  // رفض الطلب
  Future<void> _rejectOrder() async {
    try {
      final orderId = int.parse(widget.orderData['id'].toString());
      print('❌ محاولة رفض الطلب #$orderId...');
      
      // إظهار مربع حوار لإدخال سبب الرفض
      final rejectionReason = await _showRejectionDialog();
      if (rejectionReason == null) return; // المستخدم ألغى
      
      final result = await ApiService.rejectOrder(orderId, rejectionReason);
      
      if (result['success']) {
        print('✅ تم رفض الطلب بنجاح');
        
        // العودة للصفحة السابقة
        if (mounted) {
          Navigator.pop(context);
        }
      } else {
        print('❌ فشل في رفض الطلب: ${result['message']}');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('فشل في رفض الطلب: ${result['message']}'),
              backgroundColor: Colors.red,
              duration: Duration(seconds: 3),
            ),
          );
        }
      }
    } catch (e) {
      print('💥 خطأ في رفض الطلب: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('حدث خطأ أثناء رفض الطلب: $e'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 3),
          ),
        );
      }
    }
  }

  // إظهار مربع حوار سبب الرفض
  Future<String?> _showRejectionDialog() async {
    final TextEditingController reasonController = TextEditingController();
    
    return showDialog<String>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('سبب رفض الطلب'),
          content: TextField(
            controller: reasonController,
            decoration: const InputDecoration(
              hintText: 'أدخل سبب رفض الطلب...',
              border: OutlineInputBorder(),
            ),
            maxLines: 3,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, reasonController.text.trim()),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              child: const Text('رفض الطلب'),
            ),
          ],
        );
      },
    );
  }

  // إظهار مربع حوار تأكيد إكمال الطلب
  Future<bool> _showCompletionConfirmation() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('تأكيد إكمال الطلب'),
          content: const Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('سيتم استقطاع 500 دينار من رصيدك عند إكمال الطلب.'),
              SizedBox(height: 8),
              Text('هل تريد المتابعة؟', style: TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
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
        );
      },
    );
    return result ?? false;
  }

  // تحديث الحالة إلى "وصلت"
  void _updateStatusToArrived() {
    setState(() {
      _currentStatus = 'arrived';
    });
  }

  // إكمال الطلب
  void _completeOrder() async {
    try {
      // إظهار رسالة تأكيد قبل إكمال الطلب
      final shouldComplete = await _showCompletionConfirmation();
      if (!shouldComplete) return; // المستخدم ألغى
      
             // استقطاع 500 دينار من رصيد السائق
       final driverId = await ApiService.getUserId();
       if (driverId == null) {
         if (mounted) {
           ScaffoldMessenger.of(context).showSnackBar(
             const SnackBar(
               content: Text('❌ خطأ: لم يتم العثور على معرف السائق'),
               backgroundColor: Colors.red,
               duration: Duration(seconds: 3),
             ),
           );
         }
         return;
       }
       
       // استقطاع المبلغ من رصيد السائق
       final deductionResult = await ApiService.deductDriverBalance(driverId, 500);
      if (!deductionResult['success']) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('❌ خطأ في استقطاع المبلغ: ${deductionResult['message']}'),
              backgroundColor: Colors.red,
              duration: Duration(seconds: 3),
            ),
          );
        }
        return;
      }
      
      // إكمال الطلب
      final result = await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => CompleteOrderScreen(
            orderId: int.parse(widget.orderData['id'].toString()),
            orderData: widget.orderData,
          ),
        ),
      );
      
      // إذا تم إكمال الطلب بنجاح، عد للصفحة السابقة
      if (result == true) {
        if (mounted) {
          // إظهار رسالة نجاح مع تأكيد استقطاع المبلغ
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('✅ تم إكمال الطلب بنجاح! تم استقطاع 500 دينار من رصيدك'),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 4),
            ),
          );
          
          // انتظار قليلاً ثم العودة مع إرجاع true لتحديث القائمة
          await Future.delayed(const Duration(seconds: 2));
          if (mounted) {
            Navigator.pop(context, true); // إرجاع true لإعلام الصفحة السابقة بتحديث القائمة
          }
        }
      }
    } catch (e) {
      print('💥 خطأ في إكمال الطلب: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('حدث خطأ أثناء إكمال الطلب: $e'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 3),
          ),
        );
      }
    }
  }

  // إظهار خيارات الاتصال بالزبون (WhatsApp أو إتصال بالهاتف)
  void _showContactOptions() async {
    // استخراج رقم الهاتف من بيانات الطلب
    final String phoneNumber = widget.orderData['phone_number']?.toString() ?? '';
    
    if (phoneNumber.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('رقم الهاتف غير متوفر في الطلب'),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 3),
        ),
      );
      return;
    }

    await showDialog<String>(
      context: context,
      barrierDismissible: false, // لا يمكن إغلاقه بالضغط خارج الصندوق
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.blue[50],
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
              ),
            ),
            child: Row(
              children: [
                Icon(Icons.phone, color: Colors.blue[700], size: 28),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'اتصال بالزبون',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                ),
              ],
            ),
          ),
          content: Container(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // عرض رقم الهاتف
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey[300]!),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.contact_phone, color: Colors.grey[600], size: 24),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'رقم الهاتف:',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              phoneNumber,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                                fontFamily: 'monospace',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                
                // معلومات مساعدة
                Container(
                  margin: const EdgeInsets.only(top: 12),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue[50],
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.blue[200]!),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info, color: Colors.blue[600], size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'اختر طريقة الاتصال المفضلة لديك. إذا لم تعمل التطبيقات، استخدم المتصفح.',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.blue[700],
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                
                const SizedBox(height: 24),
                
                // أزرار الاتصال
                Column(
                  children: [
                    // صف أول: WhatsApp العادي و WhatsApp Business
                    Row(
                      children: [
                        // زر WhatsApp العادي
                        Expanded(
                          child: SizedBox(
                            height: 56,
                            child: ElevatedButton.icon(
                              onPressed: () async {
                                Navigator.pop(context); // إغلاق الصندوق أولاً
                                
                                try {
                                  // تنظيف رقم الهاتف (إزالة + و - و مسافات)
                                  final cleanPhone = phoneNumber.replaceAll(RegExp(r'[+\-\s]'), '');
                                  
                                  // محاولة فتح WhatsApp بعدة طرق
                                  bool launched = false;
                                  
                                  // الطريقة الأولى: WhatsApp App
                                  try {
                                    final whatsappUrl = 'whatsapp://send?phone=$cleanPhone';
                                    await launchUrl(Uri.parse(whatsappUrl));
                                    launched = true;
                                  } catch (e) {
                                    print('فشل في فتح WhatsApp App: $e');
                                  }
                                  
                                  // الطريقة الثانية: WhatsApp Web
                                  if (!launched) {
                                    try {
                                      final whatsappWebUrl = 'https://wa.me/$cleanPhone';
                                      await launchUrl(Uri.parse(whatsappWebUrl));
                                      launched = true;
                                    } catch (e) {
                                      print('فشل في فتح WhatsApp Web: $e');
                                    }
                                  }
                                  
                                  // الطريقة الثالثة: WhatsApp Business
                                  if (!launched) {
                                    try {
                                      final whatsappBusinessUrl = 'whatsapp://send?phone=$cleanPhone';
                                      await launchUrl(Uri.parse(whatsappBusinessUrl));
                                      launched = true;
                                    } catch (e) {
                                      print('فشل في فتح WhatsApp Business: $e');
                                    }
                                  }
                                  
                                  // إذا لم يفتح أي شيء، اعرض رسالة خطأ
                                  if (!launched) {
                                    _showErrorSnackBar('لا يمكن فتح WhatsApp. تأكد من تثبيت التطبيق أو استخدم المتصفح');
                                  }
                                } catch (e) {
                                  _showErrorSnackBar('خطأ في فتح WhatsApp: $e');
                                }
                              },
                              icon: const Icon(Icons.chat, color: Colors.white, size: 24),
                              label: const Text(
                                'WhatsApp',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.green[600],
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 16),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                elevation: 3,
                              ),
                            ),
                          ),
                        ),
                        
                        const SizedBox(width: 16),
                        
                        // زر WhatsApp Business
                        Expanded(
                          child: SizedBox(
                            height: 56,
                            child: ElevatedButton.icon(
                              onPressed: () async {
                                Navigator.pop(context); // إغلاق الصندوق أولاً
                                
                                try {
                                  // تنظيف رقم الهاتف (إزالة + و - و مسافات)
                                  final cleanPhone = phoneNumber.replaceAll(RegExp(r'[+\-\s]'), '');
                                  
                                  // محاولة فتح WhatsApp Business بعدة طرق
                                  bool launched = false;
                                  
                                  // الطريقة الأولى: WhatsApp Business App
                                  try {
                                    final whatsappBusinessUrl = 'whatsapp://send?phone=$cleanPhone';
                                    await launchUrl(Uri.parse(whatsappBusinessUrl));
                                    launched = true;
                                  } catch (e) {
                                    print('فشل في فتح WhatsApp Business App: $e');
                                  }
                                  
                                  // الطريقة الثانية: WhatsApp Web
                                  if (!launched) {
                                    try {
                                      final whatsappWebUrl = 'https://wa.me/$cleanPhone';
                                      await launchUrl(Uri.parse(whatsappWebUrl));
                                      launched = true;
                                    } catch (e) {
                                      print('فشل في فتح WhatsApp Web: $e');
                                    }
                                  }
                                  
                                  // الطريقة الثالثة: WhatsApp العادي
                                  if (!launched) {
                                    try {
                                      final whatsappUrl = 'whatsapp://send?phone=$cleanPhone';
                                      await launchUrl(Uri.parse(whatsappUrl));
                                      launched = true;
                                    } catch (e) {
                                      print('فشل في فتح WhatsApp العادي: $e');
                                    }
                                  }
                                  
                                  // إذا لم يفتح أي شيء، اعرض رسالة خطأ
                                  if (!launched) {
                                    _showErrorSnackBar('لا يمكن فتح WhatsApp Business. تأكد من تثبيت التطبيق أو استخدم المتصفح');
                                  }
                                } catch (e) {
                                  _showErrorSnackBar('خطأ في فتح WhatsApp Business: $e');
                                }
                              },
                              icon: const Icon(Icons.business, color: Colors.white, size: 24),
                              label: const Text(
                                'WhatsApp\nBusiness',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.teal[600],
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 16),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                elevation: 3,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    
                    const SizedBox(height: 16),
                    
                    // صف ثاني: الاتصال الهاتفي
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          Navigator.pop(context); // إغلاق الصندوق أولاً
                          
                          try {
                            // تنظيف رقم الهاتف (إزالة + و - و مسافات)
                            final cleanPhone = phoneNumber.replaceAll(RegExp(r'[+\-\s]'), '');
                            
                            // محاولة فتح المكالمة الهاتفية بعدة طرق
                            bool launched = false;
                            
                            // الطريقة الأولى: tel:
                            try {
                              final callUrl = 'tel:$cleanPhone';
                              await launchUrl(Uri.parse(callUrl));
                              launched = true;
                            } catch (e) {
                              print('فشل في فتح tel: $e');
                            }
                            
                            // الطريقة الثانية: tel://
                            if (!launched) {
                              try {
                                final callUrl2 = 'tel://$cleanPhone';
                                await launchUrl(Uri.parse(callUrl2));
                                launched = true;
                              } catch (e) {
                                print('فشل في فتح tel:// $e');
                              }
                            }
                            
                            // الطريقة الثالثة: callto:
                            if (!launched) {
                              try {
                                final callUrl3 = 'callto:$cleanPhone';
                                await launchUrl(Uri.parse(callUrl3));
                                launched = true;
                              } catch (e) {
                                print('فشل في فتح callto: $e');
                              }
                            }
                            
                            // الطريقة الرابعة: استخدام intent Android
                            if (!launched) {
                              try {
                                final androidIntent = 'intent://dial/$cleanPhone#Intent;scheme=tel;package=com.android.dialer;end';
                                await launchUrl(Uri.parse(androidIntent));
                                launched = true;
                              } catch (e) {
                                print('فشل في فتح Android Intent: $e');
                              }
                            }
                            
                            // إذا لم يفتح أي شيء، اعرض رسالة خطأ
                            if (!launched) {
                              _showErrorSnackBar('لا يمكن إجراء مكالمة هاتفية. تأكد من إعدادات الهاتف أو استخدم WhatsApp');
                            }
                          } catch (e) {
                            _showErrorSnackBar('خطأ في إجراء المكالمة: $e');
                          }
                        },
                        icon: const Icon(Icons.phone, color: Colors.white, size: 24),
                        label: const Text(
                          'اتصال هاتفي',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue[600],
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 3,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                
                // صف ثالث: فتح المتصفح كبديل
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      Navigator.pop(context); // إغلاق الصندوق أولاً
                      
                      try {
                        // تنظيف رقم الهاتف (إزالة + و - و مسافات)
                        final cleanPhone = phoneNumber.replaceAll(RegExp(r'[+\-\s]'), '');
                        
                        // فتح المتصفح مع WhatsApp Web
                        final whatsappWebUrl = 'https://wa.me/$cleanPhone';
                        await launchUrl(
                          Uri.parse(whatsappWebUrl),
                          mode: LaunchMode.externalApplication,
                        );
                      } catch (e) {
                        _showErrorSnackBar('خطأ في فتح المتصفح: $e');
                      }
                    },
                    icon: const Icon(Icons.language, color: Colors.blue, size: 20),
                    label: const Text(
                      'فتح في المتصفح (WhatsApp Web)',
                      style: TextStyle(
                        color: Colors.blue,
                        fontWeight: FontWeight.w500,
                        fontSize: 14,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: Colors.blue[300]!),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: TextButton(
                onPressed: () => Navigator.pop(context),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text(
                  'إلغاء',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: Colors.grey,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  // دالة مساعدة لعرض رسائل الخطأ
  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error, color: Colors.white, size: 20),
            const SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: Colors.red[600],
        duration: const Duration(seconds: 4),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    print('🏗️ بناء الواجهة - الحالة الحالية:');
    print('📍 نقطة الانطلاق: $_pickupLocation');
    print('🎯 الوجهة: $_destinationLocation');
    print('🚗 موقع السائق: $_driverLocation');
    print('📱 حالة الطلب: $_currentStatus');
    
    // طباعة إضافية للتأكد من العلامات
    if (_pickupLocation != null) {
      print('📍 علامة نقطة الانطلاق ستظهر في: ${_pickupLocation!.latitude}, ${_pickupLocation!.longitude}');
    }
    if (_destinationLocation != null) {
      print('🎯 علامة الوجهة ستظهر في: ${_destinationLocation!.latitude}, ${_destinationLocation!.longitude}');
    }
    if (_driverLocation != null) {
      print('🚗 علامة السائق ستظهر في: ${_driverLocation!.latitude}, ${_driverLocation!.longitude}');
    }
    
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Text('طلب #${widget.orderData['id']}'),
          backgroundColor: Colors.blue,
          foregroundColor: Colors.white,
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: () {
                setState(() {
                  _isLoading = true;
                });
                _initializeLocations();
              },
              tooltip: 'تحديث',
            ),
          ],
        ),
        body: _isLoading
            ? const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.blue),
                      strokeWidth: 3, // تقليل العرض لتحسين الأداء
                    ),
                    SizedBox(height: 16),
                    Text(
                      'جاري تحميل الخريطة...',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              )
            : Column(
                children: [
                  // معلومات الطلب
                  Container(
                    padding: const EdgeInsets.all(16),
                    color: Colors.blue[50],
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.local_taxi, color: Colors.blue[700], size: 24),
                            const SizedBox(width: 8),
                            Text(
                              'طلب جديد #${widget.orderData['id']}',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.blue[700],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _buildInfoRow('من:', widget.orderData['pickup_location'] ?? 'غير محدد'),
                        _buildInfoRow('إلى:', widget.orderData['destination'] ?? 'غير محدد'),
                        _buildInfoRow('السعر:', '${widget.orderData['fee'] ?? 0} دينار'),
                        _buildInfoRow('المسافة:', '${widget.orderData['distance'] ?? 0} كم'),
                        _buildInfoRow('اسم العميل:', widget.orderData['name'] ?? 'غير معروف'),
                        _buildInfoRow('رقم الهاتف:', widget.orderData['phone_number'] ?? 'غير محدد'),
                        const SizedBox(height: 8),
                        // زر الاتصال بالزبون (صغير)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: SizedBox(
                            width: 140,
                            height: 40,
                            child: ElevatedButton.icon(
                              onPressed: () => _showContactOptions(),
                              icon: const Icon(Icons.phone, color: Colors.white, size: 16),
                              label: const Text(
                                'الاتصال بالزبون',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.green,
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  
                  // الخريطة
                  Expanded(
                    child: Container(
                      margin: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: FlutterMap(
                          mapController: _mapController,
                          options: MapOptions(
                            initialCenter: _driverLocation ?? const LatLng(33.3152, 44.3661),
                            initialZoom: 10, // تقليل التكبير الأولي لتحسين الأداء
                            onMapReady: () {
                              print('🗺️ الخريطة جاهزة!');
                              // تأخير بسيط لضمان تحميل الخريطة
                              Future.delayed(const Duration(milliseconds: 300), () {
                                if (mounted) {
                                  _fitMapToBounds();
                                }
                              });
                            },
                            // تحسينات الأداء
                            keepAlive: true,
                            maxZoom: 18,
                            minZoom: 8,
                          ),
                          children: [
                            // استخدام مزود خرائط أسرع
                            TileLayer(
                              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                              // إزالة subdomains لتحسين الأداء
                              userAgentPackageName: 'com.wasil.iraq.app',
                              // تحسينات الأداء
                              tileProvider: NetworkTileProvider(),
                              // تقليل عدد التايلات المحملة
                              maxZoom: 18,
                              minZoom: 8,
                            ),
                            
                            // موقع السائق
                            if (_driverLocation != null)
                              MarkerLayer(
                                markers: [
                                  Marker(
                                    point: _driverLocation!,
                                    width: 40, // تقليل الحجم لتحسين الأداء
                                    height: 40,
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: Colors.blue,
                                        shape: BoxShape.circle,
                                        border: Border.all(color: Colors.white, width: 2), // تقليل العرض
                                        // إزالة boxShadow لتحسين الأداء
                                      ),
                                      child: const Icon(
                                        Icons.directions_car,
                                        color: Colors.white,
                                        size: 20, // تقليل الحجم
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            
                            // موقع نقطة الانطلاق
                            if (_pickupLocation != null)
                              MarkerLayer(
                                markers: [
                                  Marker(
                                    point: _pickupLocation!,
                                    width: 40, // تقليل الحجم
                                    height: 40,
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: Colors.orange,
                                        shape: BoxShape.circle,
                                        border: Border.all(color: Colors.white, width: 2),
                                        // إزالة boxShadow
                                      ),
                                      child: const Icon(
                                        Icons.location_on,
                                        color: Colors.white,
                                        size: 20,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            
                            // موقع الوجهة
                            if (_destinationLocation != null)
                              MarkerLayer(
                                markers: [
                                  Marker(
                                    point: _destinationLocation!,
                                    width: 40, // تقليل الحجم
                                    height: 40,
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: Colors.red,
                                        shape: BoxShape.circle,
                                        border: Border.all(color: Colors.white, width: 2),
                                        // إزالة boxShadow
                                      ),
                                      child: const Icon(
                                        Icons.flag,
                                        color: Colors.white,
                                        size: 20,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  
                  // أزرار التحكم حسب الحالة
                  Container(
                    padding: const EdgeInsets.all(16),
                    child: _buildControlButtons(),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildControlButtons() {
    // التحقق من حالة الطلب
    final orderStatus = widget.orderData['status']?.toString() ?? 'pending';
    
    // إذا كان الطلب مقبول، اعرض أزرار Waze وإكمال الطلب
    if (orderStatus == 'accepted') {
      return Column(
        children: [
          // زر فتح Waze لنقطة الانطلاق (موقع العميل)
          Container(
            width: double.infinity,
            height: 48,
            margin: const EdgeInsets.only(bottom: 8),
            child: ElevatedButton.icon(
              onPressed: _openWazeToPickup,
              icon: const Icon(Icons.location_on, color: Colors.white, size: 20),
              label: const Text(
                'موقع العميل على Waze',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          // زر فتح Waze للوجهة (موقع الوجهة)
          Container(
            width: double.infinity,
            height: 48,
            margin: const EdgeInsets.only(bottom: 8),
            child: ElevatedButton.icon(
              onPressed: _openWazeToDestination,
              icon: const Icon(Icons.flag, color: Colors.white, size: 20),
              label: const Text(
                'موقع الوجهة على Waze',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          // زر إكمال الطلب
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton.icon(
              onPressed: _completeOrder,
              icon: const Icon(Icons.check_circle, color: Colors.white, size: 24),
              label: const Text(
                'إكمال الطلب',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      );
    }
    
    // إذا كان الطلب مكتمل، لا تعرض أي أزرار
    if (orderStatus == 'completed') {
      return Container();
    }
    
    switch (_currentStatus) {
      case 'viewing':
        // حالة عرض الطلب - أزرار القبول والرفض (فقط للطلبات المعلقة)
        if (orderStatus == 'pending') {
          return Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _acceptOrder,
                  icon: const Icon(Icons.check_circle, color: Colors.white),
                  label: const Text(
                    'قبول الطلب',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _rejectOrder,
                  icon: const Icon(Icons.cancel, color: Colors.white),
                  label: const Text(
                    'رفض الطلب',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          );
        } else {
          // للطلبات المقبولة أو المكتملة، لا تعرض أزرار
          return Container();
        }

      case 'coming':
        // حالة "أنا قادم إليك"
        return Column(
          children: [
            // زر فتح Waze لنقطة الانطلاق (موقع العميل)
            Container(
              width: double.infinity,
              height: 48,
              margin: const EdgeInsets.only(bottom: 8),
              child: ElevatedButton.icon(
                onPressed: _openWazeToPickup,
                icon: const Icon(Icons.location_on, color: Colors.white, size: 20),
                label: const Text(
                  'موقع العميل على Waze',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            // زر فتح Waze للوجهة (موقع الوجهة)
            Container(
              width: double.infinity,
              height: 48,
              margin: const EdgeInsets.only(bottom: 8),
              child: ElevatedButton.icon(
                onPressed: _openWazeToDestination,
                icon: const Icon(Icons.flag, color: Colors.white, size: 20),
                label: const Text(
                  'موقع الوجهة على Waze',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            // زر "أنا قادم إليك" (أكبر وأوضح)
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton.icon(
                onPressed: _updateStatusToArrived,
                icon: const Icon(Icons.directions_car, color: Colors.white, size: 24),
                label: const Text(
                  'أنا قادم إليك',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        );

      case 'arrived':
        // حالة "لقد وصلت"
        return Column(
          children: [
            // زر فتح Waze لنقطة الانطلاق (موقع العميل) - يبقى ظاهراً
            Container(
              width: double.infinity,
              height: 48,
              margin: const EdgeInsets.only(bottom: 8),
              child: ElevatedButton.icon(
                onPressed: _openWazeToPickup,
                icon: const Icon(Icons.location_on, color: Colors.white, size: 20),
                label: const Text(
                  'موقع العميل على Waze',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            // زر فتح Waze للوجهة (موقع الوجهة)
            Container(
              width: double.infinity,
              height: 48,
              margin: const EdgeInsets.only(bottom: 8),
              child: ElevatedButton.icon(
                onPressed: _openWazeToDestination,
                icon: const Icon(Icons.flag, color: Colors.white, size: 20),
                label: const Text(
                  'موقع الوجهة على Waze',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            // زر إكمال الطلب (أكبر وأوضح)
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton.icon(
                onPressed: _completeOrder,
                icon: const Icon(Icons.check_circle, color: Colors.white, size: 24),
                label: const Text(
                  'إكمال الطلب',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        );

      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              value,
              style: const TextStyle(color: Colors.black54),
            ),
          ),
        ],
      ),
    );
  }
}
