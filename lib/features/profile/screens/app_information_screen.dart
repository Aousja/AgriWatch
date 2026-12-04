import 'package:flutter/material.dart';
import '../../../core/design/app_design.dart';

enum AppInformation { help, about, privacy, notifications }

class AppInformationScreen extends StatelessWidget {
  const AppInformationScreen({super.key, required this.section});
  final AppInformation section;

  @override
  Widget build(BuildContext context) {
    final (title, body) = switch (section) {
      AppInformation.about => (
        AppCopy.text('About AgriWatch', 'ایگری واچ کے بارے میں'),
        AppCopy.text(
          'AgriWatch is a Final Year Project for agricultural and drought monitoring. Monitoring models are under development. Unavailable readings are not estimates of safe conditions.',
          'ایگری واچ زراعت اور خشک سالی کی نگرانی کا فائنل ایئر پروجیکٹ ہے۔ نگرانی کے ماڈلز زیر تیاری ہیں۔ معلومات دستیاب نہ ہونے کا مطلب محفوظ حالات نہیں۔',
        ),
      ),
      AppInformation.help => (
        AppCopy.text('Help', 'مدد'),
        AppCopy.text(
          'Use Home to open Farming advisory or Explore. Submit drought situations from Reports and open a report to check its recorded status. Farmers can manage temporary fields and manual watering plans. These records are cleared when the app restarts. Help requests cannot currently be sent from this app.',
          'ہوم سے زرعی مشورہ یا نقشہ کھولیں۔ رپورٹس سے خشک سالی کی صورتحال جمع کریں اور درج شدہ حیثیت دیکھیں۔ کسان عارضی کھیت اور آبپاشی کے منصوبے بنا سکتے ہیں۔ یہ ریکارڈ ایپ دوبارہ شروع کرنے پر ختم ہوتے ہیں۔ مدد کی درخواست فی الحال ایپ سے نہیں بھیجی جا سکتی۔',
        ),
      ),
      AppInformation.privacy => (
        AppCopy.text('Privacy & Security', 'رازداری اور حفاظت'),
        AppCopy.text(
          'Use Linked accounts in Settings to manage supported sign-in methods. Never share verification codes. Reports and profile changes use your signed-in account. This information page is not a published privacy policy; account deletion and privacy-request processing are not available here.',
          'ترتیبات میں منسلک اکاؤنٹس سے دستیاب سائن اِن طریقے دیکھیں۔ تصدیقی کوڈ کسی سے شیئر نہ کریں۔ رپورٹس اور پروفائل تبدیلیاں آپ کے سائن اِن اکاؤنٹ سے ہوتی ہیں۔ یہ شائع شدہ رازداری پالیسی نہیں؛ اکاؤنٹ حذف کرنے کی سہولت یہاں دستیاب نہیں۔',
        ),
      ),
      AppInformation.notifications => (
        AppCopy.text('Notifications', 'اطلاعات'),
        AppCopy.text(
          'Live drought alerts and push notifications are not connected. There are no delivery preferences to save yet. Open Reports to refresh the recorded status of your submissions. Missing alerts do not mean there is no local risk.',
          'خشک سالی کے براہ راست انتباہات اور پش اطلاعات منسلک نہیں۔ ابھی اطلاعات کی ترجیحات محفوظ نہیں کی جا سکتیں۔ اپنی رپورٹس کی حیثیت تازہ کرنے کے لیے رپورٹس کھولیں۔ انتباہ نہ ہونے کا مطلب خطرہ نہ ہونا نہیں۔',
        ),
      ),
    };
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: ListView(
        padding: AppDesign.pagePadding,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(body, style: Theme.of(context).textTheme.bodyLarge),
            ),
          ),
        ],
      ),
    );
  }
}
