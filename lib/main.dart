import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

// 認証状態を監視する AuthGate をインポート
import 'screens/auth/auth_gate.dart';
import 'module/notification_service.dart';

// バックグラウンドメッセージハンドラ
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(message) async {
  await Firebase.initializeApp();
  await NotificationService().handleBackgroundMessage(message);
}

void main() async {
  // Flutterアプリ起動前にFirebaseを初期化する
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  
  // バックグラウンドメッセージハンドラを登録
  await NotificationService().registerBackgroundHandler(_firebaseMessagingBackgroundHandler);
  
  // 通知サービスを初期化
  await NotificationService().initialize();
  
  runApp(const SnsApp());
}

class SnsApp extends StatelessWidget {
  const SnsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF29282D),
        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          backgroundColor: Color(0xFF29282D),
        ),
      ),
      debugShowCheckedModeBanner: false,

      // アプリの開始地点を AuthGate に設定
      home: const AuthGate(),
    );
  }
}
