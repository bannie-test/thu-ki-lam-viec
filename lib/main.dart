import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app.dart';
import 'data/store.dart';
import 'services/ai_service.dart';
import 'services/notifications.dart';
import 'services/sounds.dart';
import 'services/speech.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = AppStore(await SharedPreferences.getInstance());
  final reminders = PhoneReminders();
  // Draw the app right away; notifications finish starting in the background
  // (reminders wait for it themselves).
  reminders.init().catchError((Object e) {
    debugPrint('Không khởi tạo được thông báo: $e');
  });
  store.onSaved = () => reminders.rebuild(store);
  runApp(
    SoViecApp(
      store: store,
      reminders: reminders,
      ai: AiService(),
      voice: PhoneVoice(),
      sounds: PhoneSoundPreview(),
    ),
  );
}
