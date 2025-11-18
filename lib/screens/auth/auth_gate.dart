import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

// importパスを相対パスに変更
import 'login_screen.dart';
import '../main_screen.dart'; // SnsScreen をインポート

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StreamBuilder<User?>(
        // 認証状態のストリームを監視
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          // 接続待機中はローディング
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          // ログインしている場合 (snapshotにUserデータがある)
          if (snapshot.hasData) {
            // SnsScreen (メインアプリ画面) を表示
            return const SnsScreen();
          }

          // ログインしていない場合
          // LoginScreen (ログイン画面) を表示
          return const LoginScreen();
        },
      ),
    );
  }
}
