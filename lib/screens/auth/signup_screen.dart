import 'package:flutter/material.dart';

// importパスを相対パスに変更
import '../../module/firestore_service.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _displayNameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();
  final TextEditingController _bioController = TextEditingController();

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  bool _isLoading = false;
  String _errorMessage = '';
  String _usernameMessage = '';

  @override
  void initState() {
    super.initState();
    // ユーザーID入力時に@を先頭に自動で付ける
    _usernameController.addListener(() {
      String text = _usernameController.text;
      if (text.isNotEmpty && !text.startsWith('@')) {
        _usernameController.text = '@$text';
        // カーソル位置を末尾に移動
        _usernameController.selection = TextSelection.fromPosition(
          TextPosition(offset: _usernameController.text.length),
        );
      }
    });
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _displayNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  Future<void> _checkUsername() async {
    if (_usernameController.text.isEmpty) return;

    if (!_usernameController.text.startsWith('@')) {
      setState(() {
        _usernameMessage = 'ユーザーIDは@で始めてください';
      });
      return;
    }

    bool isAvailable = await _firestoreService.isUsernameAvailable(
      _usernameController.text,
    );
    setState(() {
      _usernameMessage = isAvailable ? 'このIDは利用可能です' : 'このIDは既に使用されています';
    });
  }

  Future<void> _signUp() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    bool isUsernameAvailable = await _firestoreService.isUsernameAvailable(
      _usernameController.text,
    );
    if (!isUsernameAvailable) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'このユーザーIDは既に使用されています';
      });
      return;
    }

    String result = await _firestoreService.createUserAccount(
      email: _emailController.text,
      password: _passwordController.text,
      username: _usernameController.text,
      displayName: _displayNameController.text,
      bio: _bioController.text,
    );

    setState(() {
      _isLoading = false;
    });

    if (result == "success") {
      if (mounted) Navigator.pop(context);
    } else {
      setState(() {
        _errorMessage = result;
      });
    }
  } // <-- おそらく、ここの '}' が欠けていたのがエラーの原因です

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // <-- エラーが指摘していた line 97
      backgroundColor: const Color(0xFF29282D),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32.0),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '新規登録',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 40),

                TextFormField(
                  controller: _usernameController,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'ユーザーID（@から始まるID）',
                    labelStyle: TextStyle(color: Colors.grey[400]),
                    prefixIcon: Icon(
                      Icons.alternate_email,
                      color: Colors.grey[400],
                    ),
                    filled: true,
                    fillColor: Colors.grey[850],
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide.none,
                    ),
                    suffixIcon: TextButton(
                      onPressed: _checkUsername,
                      child: Text(
                        'チェック',
                        style: TextStyle(color: Colors.orangeAccent),
                      ),
                    ),
                  ),
                  validator: (value) {
                    if (value == null ||
                        value.isEmpty ||
                        !value.startsWith('@')) {
                      return '@で始まるIDを入力してください';
                    }
                    return null;
                  },
                ),
                if (_usernameMessage.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8.0),
                    child: Text(
                      _usernameMessage,
                      style: TextStyle(
                        color:
                            _usernameMessage == 'このIDは利用可能です'
                                ? Colors.greenAccent
                                : Colors.redAccent,
                      ),
                    ),
                  ),
                const SizedBox(height: 16),

                _buildTextField(
                  controller: _displayNameController,
                  label: 'ユーザー名（表示名）',
                  icon: Icons.person_outline,
                  validator:
                      (value) =>
                          (value == null || value.isEmpty)
                              ? '表示名を入力してください'
                              : null,
                ),
                const SizedBox(height: 16),

                _buildTextField(
                  controller: _emailController,
                  label: 'Eメール',
                  icon: Icons.email_outlined,
                  validator:
                      (value) =>
                          (value == null ||
                                  value.isEmpty ||
                                  !value.contains('@'))
                              ? '有効なEメールを入力してください'
                              : null,
                ),
                const SizedBox(height: 16),

                _buildTextField(
                  controller: _bioController,
                  label: 'プロフィール（任意）',
                  icon: Icons.article_outlined,
                  maxLines: 3,
                ),
                const SizedBox(height: 16),

                _buildTextField(
                  controller: _passwordController,
                  label: 'パスワード',
                  icon: Icons.lock_outlined,
                  obscureText: true,
                  validator:
                      (value) =>
                          (value == null || value.length < 6)
                              ? '6文字以上のパスワードを入力してください'
                              : null,
                ),
                const SizedBox(height: 16),

                _buildTextField(
                  controller: _confirmPasswordController,
                  label: 'パスワード（確認用）',
                  icon: Icons.lock_outlined,
                  obscureText: true,
                  validator: (value) {
                    if (value != _passwordController.text) {
                      return 'パスワードが一致しません';
                    }
                    return null;
                  },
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
                        onPressed: _signUp,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.orangeAccent,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        child: const Text(
                          '登録する',
                          style: TextStyle(fontSize: 18, color: Colors.white),
                        ),
                      ),
                    ),
                const SizedBox(height: 24),

                TextButton(
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  child: Text(
                    '既にアカウントをお持ちですか？ ログイン',
                    style: TextStyle(color: Colors.grey[400]),
                  ),
                ),
              ],
            ),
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
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      maxLines: maxLines,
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
      validator: validator,
    );
  }
}
