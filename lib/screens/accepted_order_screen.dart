import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:wasil_driver/screens/complete_order_screen.dart';

class AcceptedOrderScreen extends StatefulWidget {
  final int orderId;
  final Map<String, dynamic> orderData;

  const AcceptedOrderScreen({
    super.key,
    required this.orderId,
    required this.orderData,
  });

  @override
  State<AcceptedOrderScreen> createState() => _AcceptedOrderScreenState();
}

class _AcceptedOrderScreenState extends State<AcceptedOrderScreen> {
  MapController? _mapController;
  LatLng? _driverLocation;
  LatLng? _pickupLocation;
  LatLng? _destinationLocation;
  bool _isLoading = true;
  Timer? _locationTimer;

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
      // استخراج إحداثيات المواقع من بيانات الطلب
      if (widget.orderData['la2'] != null && widget.orderData['lo2'] != null) {
        _pickupLocation = LatLng(
          double.parse(widget.orderData['la2'].toString()),
          double.parse(widget.orderData['lo2'].toString()),
        );
      }

      if (widget.orderData['la3'] != null && widget.orderData['lo3'] != null) {
        _destinationLocation = LatLng(
          double.parse(widget.orderData['la3'].toString()),
          double.parse(widget.orderData['lo3'].toString()),
        );
      }

      // الموقع الحالي للسائق (افتراضي - يمكن تحديثه لاحقاً)
      _driverLocation = _pickupLocation ?? const LatLng(33.3152, 44.3661);

      setState(() {
        _isLoading = false;
      });

      // تحريك الخريطة لتظهر جميع المواقع
      _fitMapToBounds();
    } catch (e) {
      print('خطأ في تهيئة المواقع: $e');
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
      // يمكن استخدام GPS أو موقع محدد من الخريطة
      print('تحديث موقع السائق...');
    } catch (e) {
      print('خطأ في تحديث موقع السائق: $e');
    }
  }

  void _fitMapToBounds() {
    if (_mapController != null && _pickupLocation != null && _destinationLocation != null) {
      // حساب المركز المتوسط بين النقطتين
      final centerLat = (_pickupLocation!.latitude + _destinationLocation!.latitude) / 2;
      final centerLng = (_pickupLocation!.longitude + _destinationLocation!.longitude) / 2;
      
      // حساب المسافة بين النقطتين لتحديد مستوى التكبير
      final latDiff = (_pickupLocation!.latitude - _destinationLocation!.latitude).abs();
      final lngDiff = (_pickupLocation!.longitude - _destinationLocation!.longitude).abs();
      final maxDiff = latDiff > lngDiff ? latDiff : lngDiff;
      
      // تحديد مستوى التكبير بناءً على المسافة
      double zoom = 13.0;
      if (maxDiff > 0.1) {
        zoom = 10.0;
      } else if (maxDiff > 0.05) zoom = 11.0;
      else if (maxDiff > 0.01) zoom = 12.0;
      else zoom = 14.0;
      
      // تحريك الخريطة إلى المركز مع مستوى التكبير المناسب
      _mapController!.move(
        LatLng(centerLat, centerLng),
        zoom,
      );
    }
  }

  Future<void> _openWazeToPickup() async {
    if (_pickupLocation != null) {
      final url = 'waze://?ll=${_pickupLocation!.latitude},${_pickupLocation!.longitude}&navigate=yes';
      final fallbackUrl = 'https://waze.com/ul?ll=${_pickupLocation!.latitude},${_pickupLocation!.longitude}&navigate=yes';
      
      try {
        if (await canLaunchUrl(Uri.parse(url))) {
          await launchUrl(Uri.parse(url));
        } else if (await canLaunchUrl(Uri.parse(fallbackUrl))) {
          await launchUrl(Uri.parse(fallbackUrl));
        } else {
          _showSnackBar('تطبيق Waze غير مثبت', Colors.orange);
        }
      } catch (e) {
        _showSnackBar('خطأ في فتح Waze', Colors.red);
      }
    }
  }

  Future<void> _openWazeToDestination() async {
    if (_destinationLocation != null) {
      final url = 'waze://?ll=${_destinationLocation!.latitude},${_destinationLocation!.longitude}&navigate=yes';
      final fallbackUrl = 'https://waze.com/ul?ll=${_destinationLocation!.latitude},${_destinationLocation!.longitude}&navigate=yes';
      
      try {
        if (await canLaunchUrl(Uri.parse(url))) {
          await launchUrl(Uri.parse(url));
        } else if (await canLaunchUrl(Uri.parse(fallbackUrl))) {
          await launchUrl(Uri.parse(fallbackUrl));
        } else {
          _showSnackBar('تطبيق Waze غير مثبت', Colors.orange);
        }
      } catch (e) {
        _showSnackBar('خطأ في فتح Waze', Colors.red);
      }
    }
  }

  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _completeOrder() async {
    // الانتقال إلى صفحة إكمال الطلب وانتظار النتيجة
    final completed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => CompleteOrderScreen(
          orderId: widget.orderId,
          orderData: widget.orderData,
        ),
      ),
    );
    
    // إذا تم إكمال الطلب بنجاح، العودة للصفحة السابقة وتحديث القائمة
    if (completed == true) {
      if (mounted) {
        // إظهار رسالة نجاح
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم إكمال الطلب بنجاح!'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
        // العودة للصفحة السابقة بعد تأخير بسيط
        await Future.delayed(const Duration(milliseconds: 500));
        if (mounted) {
          Navigator.pop(context, true); // إرجاع true لإعلام الصفحة السابقة بتحديث القائمة
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('طلب مقبول'),
        backgroundColor: Colors.green[700],
        foregroundColor: Colors.white,
        centerTitle: true,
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
                  color: Colors.green[50],
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.check_circle, color: Colors.green[700], size: 24),
                          const SizedBox(width: 8),
                          Text(
                            'طلب مقبول #${widget.orderId}',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.green[700],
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
                          // استخدام مزود خرائط محسن
                          TileLayer(
                            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                            userAgentPackageName: 'com.wasil.iraq.app',
                            // تحسينات الأداء
                            tileProvider: NetworkTileProvider(),
                            maxZoom: 18,
                            minZoom: 8,
                          ),
                          
                                                     // موقع السائق
                           if (_driverLocation != null)
                             MarkerLayer(
                               markers: [
                                 Marker(
                                   point: _driverLocation!,
                                   width: 32, // تقليل الحجم لتحسين الأداء
                                   height: 32,
                                   child: Container(
                                     decoration: BoxDecoration(
                                       color: Colors.blue,
                                       shape: BoxShape.circle,
                                       border: Border.all(color: Colors.white, width: 1), // تقليل العرض
                                     ),
                                     child: const Icon(
                                       Icons.directions_car,
                                       color: Colors.white,
                                       size: 16, // تقليل الحجم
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
                                   width: 32, // تقليل الحجم
                                   height: 32,
                                   child: Container(
                                     decoration: BoxDecoration(
                                       color: Colors.orange,
                                       shape: BoxShape.circle,
                                       border: Border.all(color: Colors.white, width: 1),
                                     ),
                                     child: const Icon(
                                       Icons.location_on,
                                       color: Colors.white,
                                       size: 16,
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
                                   width: 32, // تقليل الحجم
                                   height: 32,
                                   child: Container(
                                     decoration: BoxDecoration(
                                       color: Colors.red,
                                       shape: BoxShape.circle,
                                       border: Border.all(color: Colors.white, width: 1),
                                     ),
                                     child: const Icon(
                                       Icons.flag,
                                       color: Colors.white,
                                       size: 16,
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
                
                // أزرار التنقل
                Container(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      // صف أزرار Waze
                      Row(
                        children: [
                          // زر الذهاب إلى نقطة الانطلاق
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: _openWazeToPickup,
                              icon: const Icon(Icons.location_on, color: Colors.white),
                              label: const Text(
                                'اذهب للعميل',
                                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.orange,
                                padding: const EdgeInsets.symmetric(vertical: 16),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                          
                          const SizedBox(width: 12),
                          
                          // زر الذهاب إلى الوجهة
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: _openWazeToDestination,
                              icon: const Icon(Icons.flag, color: Colors.white),
                              label: const Text(
                                'اذهب للوجهة',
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
                      ),
                      
                      const SizedBox(height: 16),
                      
                      // زر إكمال الطلب
                      SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: ElevatedButton.icon(
                          onPressed: () => _completeOrder(),
                          icon: const Icon(Icons.check_circle, color: Colors.white, size: 24),
                          label: const Text(
                            'إكمال الطلب',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green[700],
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
                ),
                
                // معلومات إضافية
                Container(
                  padding: const EdgeInsets.all(16),
                  margin: const EdgeInsets.all(16),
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
                          'اضغط على الأزرار أعلاه للانتقال إلى Waze مع الإحداثيات المحددة',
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
