import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class PricingScreen extends StatelessWidget {
  const PricingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'تفاصيل الاشتراك',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        centerTitle: true,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            borderRadius: BorderRadius.only(
              bottomLeft: Radius.circular(
                25,
              ), // Change the value to adjust the curve
              bottomRight: Radius.circular(
                25,
              ), // Change the value to adjust the curve
            ),
            gradient: LinearGradient(
              colors: [Color(0xFF4FC3F7), Color(0xFF039BE5), Color(0xFF0277BD)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        elevation: 4,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.asset('assets/images/app_logo.png'),
            ),
            const SizedBox(height: 25),
            const Text(
              'اتعهد بانني ساعمل بجد ولن ازعج الراكب اثناء القيادة واتعهد بنظافة مركبتي وعدم التدخين والكلام مع الراكب اثناء القيادة وبخلاف ذلك سيتم انهاء الاشتراك',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 25),
            Container(
              width: double.infinity, // Full width
              height: 50, // Height of 50
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFF4FC3F7),
                    Color(0xFF039BE5),
                    Color(0xFF0277BD),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(12), // Rounded corners
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.2),
                    blurRadius: 8,
                    offset: const Offset(2, 4), // Shadow effect
                  ),
                ],
              ),
              child: ElevatedButton(
                onPressed: () {
                  launchUrl(
                    Uri.parse(
                      'https://api.whatsapp.com/send/?phone=9647843399984&text&type=phone_number&app_absent=0',
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                      Colors.transparent, // Set to transparent to show gradient
                  shadowColor: Colors.transparent, // Remove default shadow
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(
                      12,
                    ), // Match container radius
                  ),
                ),
                child: const Text(
                  'الموافقة وطلب الالتحاق',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

}
