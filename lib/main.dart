import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

// 認証状態を監視する AuthGate をインポート
import 'screens/auth/auth_gate.dart';

void main() async {
  // Flutterアプリ起動前にFirebaseを初期化する
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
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
