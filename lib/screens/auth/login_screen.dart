import 'package:flutter/material.dart';

// importパスを相対パスに変更
import '../../module/firestore_service.dart';
import '../../module/notification_service.dart';
import 'signup_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _isLoading = false;
  String _errorMessage = '';

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    // 処理開始時は画面が確実に存在するのでチェック不要
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      // 1. ログイン実行（非同期処理）
      String result = await _firestoreService.signInWithEmail(
        email: _emailController.text,
        password: _passwordController.text,
      );

      // ★重要修正ポイント★
      // awaitの間に、AuthGateが画面を切り替えてしまっている可能性があります。
      // もし画面が破棄(dispose)されていたら、ここで処理を中断します。
      if (!mounted) return;

      // 2. 画面が存在する場合のみ、ローディングを解除
      setState(() {
        _isLoading = false;
      });

      if (result == "success") {
        // ログイン成功時の処理
        
        // FCMトークンの保存（これはバックグラウンド処理なので画面更新は伴わないが、念のためmountedチェック後に実行）
        // ※AuthGateを使っている場合、ここでNavigator.pushなどは不要です
        try {
          String? token = await NotificationService().getToken();
          if (token != null) {
            await _firestoreService.saveFCMToken(token);
          }
        } catch (e) {
          print("Token save error: $e");
        }
        
      } else {
        // ログイン失敗時（画面はまだあるはずだが、念のためmountedチェック）
        if (mounted) {
          setState(() {
            _errorMessage = result;
          });
        }
      }
    } catch (e) {
      // 予期せぬエラーが発生した場合
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = "エラーが発生しました: $e";
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF29282D),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'ログイン',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 40),

              _buildTextField(
                controller: _emailController,
                label: 'Eメール',
                icon: Icons.email_outlined,
              ),
              const SizedBox(height: 16),

              _buildTextField(
                controller: _passwordController,
                label: 'パスワード',
                icon: Icons.lock_outlined,
                obscureText: true,
              ),
              const SizedBox(height: 24),

              if (_errorMessage.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16.0),
                  child: Text(
                    _errorMessage,
                    style: const TextStyle(
                      color: Colors.redAccent,
                      fontSize: 14,
                    ),
                  ),
                ),

              _isLoading
                  ? const CircularProgressIndicator()
                  : SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _signIn,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.orangeAccent,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        child: const Text(
                          'ログイン',
                          style: TextStyle(fontSize: 18, color: Colors.white),
                        ),
                      ),
                    ),
              const SizedBox(height: 24),

              TextButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const SignUpScreen(),
                    ),
                  );
                },
                child: Text(
                  'アカウントをお持ちでないですか？ 新規登録',
                  style: TextStyle(color: Colors.grey[400]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool obscureText = false,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: Colors.grey[400]),
        prefixIcon: Icon(icon, color: Colors.grey[400]),
        filled: true,
        fillColor: Colors.grey[850],
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}