import 'package:flutter/material.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  // フォームの入力を管理するためのコントローラー
  late TextEditingController _usernameController;
  late TextEditingController _profileTextController;
  late TextEditingController _xLinkController;
  late TextEditingController _instaLinkController;
  late TextEditingController _spotifyLinkController;
  late TextEditingController _favoriteSongController;

  @override
  void initState() {
    super.initState();
    // 既存のデータをダミーで初期化
    _usernameController = TextEditingController(text: '江藤 真和');
    _profileTextController = TextEditingController(
      text: '福岡情報ITクリエイター専門学校 3年。\nFlutterとFirebaseでアプリ開発してます📱',
    );
    _xLinkController = TextEditingController();
    _instaLinkController = TextEditingController();
    _spotifyLinkController = TextEditingController();
    _favoriteSongController = TextEditingController(text: 'Inferno');
  }

  @override
  void dispose() {
    // コントローラーを破棄
    _usernameController.dispose();
    _profileTextController.dispose();
    _xLinkController.dispose();
    _instaLinkController.dispose();
    _spotifyLinkController.dispose();
    _favoriteSongController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF29282D),
      appBar: AppBar(
        backgroundColor: const Color(0xFF29282D),
        elevation: 0,
        leading: TextButton(
          onPressed: () {
            Navigator.pop(context); // 閉じる
          },
          child: Text('キャンセル', style: TextStyle(color: Colors.white)),
        ),
        leadingWidth: 100, // 'キャンセル'テキストのため幅を広げる
        title: Text('プロフィールを編集', style: TextStyle(fontSize: 18)),
        centerTitle: true,
        actions: [
          TextButton(
            onPressed: () {
              // TODO: 保存処理を実装
              Navigator.pop(context); // 保存して閉じる
            },
            child: const Text(
              '保存',
              style: TextStyle(
                color: Colors.orangeAccent, // 保存ボタンを強調
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16.0),
        child: Column(
          children: [
            // 1. ヘッダーとアイコンの編集
            _buildImageEditors(context),
            const SizedBox(height: 24),

            // 2. フォーム (Columnでまとめる)
            _buildEditForm(),
          ],
        ),
      ),
    );
  }

  // ヘッダーとアイコンの編集エリア
  Widget _buildImageEditors(BuildContext context) {
    return SizedBox(
      height: 200, // スタック全体の高さ
      child: Stack(
        clipBehavior: Clip.none, // アイコンがはみ出るのを許可
        alignment: Alignment.bottomLeft,
        children: [
          // ヘッダー画像エリア
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 150,
            child: Stack(
              fit: StackFit.expand,
              children: [
                // 既存のヘッダー画像
                Container(
                  decoration: BoxDecoration(
                    color: Colors.grey[800],
                    image: const DecorationImage(
                      image: NetworkImage('https://picsum.photos/800/400'),
                      fit: BoxFit.cover,
                      opacity: 0.7, // 編集ボタンを目立たせるため少し暗く
                    ),
                  ),
                ),
                // ヘッダー編集ボタン
                Center(
                  child: IconButton(
                    icon: const Icon(Icons.camera_alt_outlined, size: 30),
                    color: Colors.white,
                    onPressed: () {
                      // TODO: ヘッダー画像ピッカーを起動
                    },
                  ),
                ),
              ],
            ),
          ),
          // アイコン画像エリア
          Positioned(
            bottom: 0,
            left: 16, // 左端からの距離
            child: Stack(
              alignment: Alignment.center,
              children: [
                // アイコンの背景枠
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    color: Color(0xFF29282D),
                    shape: BoxShape.circle,
                  ),
                  child: const CircleAvatar(
                    radius: 40,
                    backgroundColor: Colors.orangeAccent,
                    child: Icon(Icons.person, size: 40, color: Colors.white),
                  ),
                ),
                // アイコン編集ボタン
                CircleAvatar(
                  radius: 44, // 枠より少し大きく
                  backgroundColor: Colors.black.withOpacity(0.4),
                  child: IconButton(
                    icon: const Icon(Icons.camera_alt_outlined, size: 24),
                    color: Colors.white,
                    onPressed: () {
                      // TODO: アイコン画像ピッカーを起動
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // フォームセクション
  Widget _buildEditForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ユーザー名
        _buildTextField(controller: _usernameController, label: 'ユーザー名'),
        const SizedBox(height: 16),
        // プロフィール文
        _buildTextField(
          controller: _profileTextController,
          label: 'プロフィール文',
          maxLines: 5, // 複数行
        ),
        const SizedBox(height: 24),
        // SNSリンク
        Text('アカウントリンク', style: TextStyle(color: Colors.grey[400])),
        const SizedBox(height: 8),
        _buildSocialLinkField(
          controller: _xLinkController,
          label: 'X (Twitter)',
          icon: Icons.alternate_email,
        ),
        _buildSocialLinkField(
          controller: _instaLinkController,
          label: 'Instagram',
          icon: Icons.camera_alt_outlined,
        ),
        _buildSocialLinkField(
          controller: _spotifyLinkController,
          label: 'Spotify',
          icon: Icons.music_note_outlined,
        ),
        const SizedBox(height: 24),
        // お気に入りの楽曲
        Text('お気に入りの楽曲', style: TextStyle(color: Colors.grey[400])),
        const SizedBox(height: 8),
        _buildTextField(
          controller: _favoriteSongController,
          label: '楽曲名',
          hint: '（将来的にSpotifyから検索）',
        ),
        const SizedBox(height: 40), // 下部の余白
      ],
    );
  }

  // 汎用的なテキストフィールド
  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    String? hint,
    int maxLines = 1,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: Colors.grey[400]),
        hintText: hint,
        hintStyle: TextStyle(color: Colors.grey[600]),
        filled: true,
        fillColor: Colors.grey[850],
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  // SNSリンク用のテキストフィールド
  Widget _buildSocialLinkField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: TextFormField(
        controller: controller,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          prefixIcon: Icon(icon, color: Colors.grey[400]),
          labelText: label,
          labelStyle: TextStyle(color: Colors.grey[400]),
          filled: true,
          fillColor: Colors.grey[850],
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }
}
