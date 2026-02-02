import 'package:cloud_firestore/cloud_firestore.dart'; // (インポート追加)
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../module/firestore_service.dart'; // 相対パスに変更

class CreateGoodsPostScreen extends StatefulWidget {
  // ▼▼▼ 編集モード用に、既存のデータを受け取れるようにする ▼▼▼
  final DocumentSnapshot? existingGoodsPost;

  const CreateGoodsPostScreen({
    super.key,
    this.existingGoodsPost, // コンストラクタを修正
  });
  // ▲▲▲ 修正完了 ▲▲▲

  @override
  State<CreateGoodsPostScreen> createState() => _CreateGoodsPostScreenState();
}

class _CreateGoodsPostScreenState extends State<CreateGoodsPostScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final ImagePicker _picker = ImagePicker();
  File? _pickedImage;
  String? _existingImageUrl;

  final TextEditingController _venueController = TextEditingController();
  final TextEditingController _giveNameController = TextEditingController();
  final TextEditingController _giveTypeController = TextEditingController();
  final TextEditingController _getNameController = TextEditingController();
  final TextEditingController _getTypeController = TextEditingController();

  bool _isLoading = false;
  bool _isEditMode = false; // 編集モードかどうか

  @override
  void initState() {
    super.initState();

    // ▼▼▼ 編集モードか新規モードかで初期動作を変更 ▼▼▼
    if (widget.existingGoodsPost != null) {
      // --- 編集モード ---
      _isEditMode = true;
      var data = widget.existingGoodsPost!.data() as Map<String, dynamic>;

      // 既存のデータでフォームを埋める
      _venueController.text = data['venueName'] ?? '';
      _giveNameController.text = data['giveItemName'] ?? '';
      _giveTypeController.text = data['giveItemType'] ?? '';
      _getNameController.text = data['getItemName'] ?? '';
      _getTypeController.text = data['getItemType'] ?? '';
      // 既存画像があれば保持
      _existingImageUrl = data['imageUrl'] ?? null;
    } else {
      // --- 新規作成モード ---
      _isEditMode = false;
    }
    // ▲▲▲ 修正完了 ▲▲▲
  }

  @override
  void dispose() {
    _venueController.dispose();
    _giveNameController.dispose();
    _giveTypeController.dispose();
    _getNameController.dispose();
    _getTypeController.dispose();
    super.dispose();
  }

  Future<void> _submitPost() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    setState(() {
      _isLoading = true;
    });

    String result;
    String? uploadedImageUrl;

    // 画像が選択されていれば先にアップロード
    if (_pickedImage != null) {
      try {
        final path = 'goods_posts/${_firestoreService.currentUserId}/${DateTime.now().millisecondsSinceEpoch}.jpg';
        uploadedImageUrl = await _firestoreService.uploadImage(_pickedImage!, path);
      } catch (e) {
        setState(() { _isLoading = false; });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('画像アップロードに失敗しました')),
          );
        }
        return;
      }
    }

    // ▼▼▼ 編集モードかどうかの分岐を追加 ▼▼▼
    if (_isEditMode) {
      // --- 更新処理 ---
      result = await _firestoreService.updateGoodsPost(
        postId: widget.existingGoodsPost!.id,
        venueName: _venueController.text,
        giveItemName: _giveNameController.text,
        giveItemType: _giveTypeController.text,
        getItemName: _getNameController.text,
        getItemType: _getTypeController.text,
        imageUrl: uploadedImageUrl ?? _existingImageUrl,
      );
    } else {
      // --- 新規作成処理 ---
      result = await _firestoreService.addGoodsPost(
        venueName: _venueController.text,
        giveItemName: _giveNameController.text,
        giveItemType: _giveTypeController.text,
        getItemName: _getNameController.text,
        getItemType: _getTypeController.text,
        imageUrl: uploadedImageUrl ?? _existingImageUrl,
      );
    }
    // ▲▲▲ 修正完了 ▲▲▲

    setState(() {
      _isLoading = false;
    });

    if (mounted) {
      if (result == "success") {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_isEditMode ? '投稿を更新しました！' : 'グッズ交換を投稿しました！'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context); // 成功したら前の画面に戻る
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('エラー: $result'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF29282D),
      appBar: AppBar(
        // ▼▼▼ タイトルを分岐 ▼▼▼
        title: Text(_isEditMode ? '投稿を編集' : 'グッズ交換を投稿'),
        backgroundColor: const Color(0xFF29282D),
        elevation: 0,
        actions: [
          // 投稿(更新)ボタン
          _isLoading
              ? const Padding(
                padding: EdgeInsets.all(16.0),
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                ),
              )
              : IconButton(
                // ▼▼▼ アイコンを分岐 ▼▼▼
                icon: Icon(_isEditMode ? Icons.save_outlined : Icons.check),
                onPressed: _submitPost,
              ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 会場
              _buildTextField(
                controller: _venueController,
                label: '会場名',
                icon: Icons.location_on_outlined,
                validator:
                    (value) =>
                        (value == null || value.isEmpty) ? '必須項目です' : null,
              ),
              const Divider(height: 32, color: Colors.grey),

              // 譲るもの
              Text(
                '譲るもの',
                style: TextStyle(
                  color: Colors.orangeAccent,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              // 画像ピッカー
              _buildImagePicker(),
              const SizedBox(height: 12),
              _buildTextField(
                controller: _giveNameController,
                label: 'グッズ名',
                icon: Icons.card_giftcard_outlined,
                validator:
                    (value) =>
                        (value == null || value.isEmpty) ? '必須項目です' : null,
              ),
              const SizedBox(height: 16),
              _buildTextField(
                controller: _giveTypeController,
                label: '種類（例: 〇〇ver, メンバー名など）',
                icon: Icons.category_outlined,
                validator:
                    (value) =>
                        (value == null || value.isEmpty) ? '必須項目です' : null,
              ),

              const Divider(height: 32, color: Colors.grey),

              // 求めるもの
              Text(
                '求めるもの',
                style: TextStyle(
                  color: Colors.cyanAccent,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              _buildTextField(
                controller: _getNameController,
                label: 'グッズ名',
                icon: Icons.search_outlined,
                validator:
                    (value) =>
                        (value == null || value.isEmpty) ? '必須項目です' : null,
              ),
              const SizedBox(height: 16),
              _buildTextField(
                controller: _getTypeController,
                label: '種類（例: 〇〇ver, メンバー名など）',
                icon: Icons.category_outlined,
                validator:
                    (value) =>
                        (value == null || value.isEmpty) ? '必須項目です' : null,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // フォーム用テキストフィールド (共通)
  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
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

  // 画像ピッカー UI
  Widget _buildImagePicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_pickedImage != null)
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.file(
              _pickedImage!,
              width: double.infinity,
              height: 180,
              fit: BoxFit.cover,
            ),
          )
        else if (_existingImageUrl != null && _existingImageUrl!.isNotEmpty)
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.network(
              _existingImageUrl!,
              width: double.infinity,
              height: 180,
              fit: BoxFit.cover,
            ),
          )
        else
          Container(
            width: double.infinity,
            height: 180,
            decoration: BoxDecoration(
              color: Colors.grey[800],
              borderRadius: BorderRadius.circular(8),
            ),
            child: Center(
              child: Text(
                '画像を追加できます',
                style: TextStyle(color: Colors.grey[400]),
              ),
            ),
          ),
        const SizedBox(height: 8),
        Row(
          children: [
            ElevatedButton.icon(
              onPressed: _pickImage,
              icon: Icon(Icons.photo_library_outlined),
              label: Text('画像を選択'),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.grey[700]),
            ),
            const SizedBox(width: 8),
            if (_pickedImage != null || (_existingImageUrl != null && _existingImageUrl!.isNotEmpty))
              TextButton(
                onPressed: () {
                  setState(() {
                    _pickedImage = null;
                    _existingImageUrl = null;
                  });
                },
                child: Text('削除', style: TextStyle(color: Colors.redAccent)),
              ),
          ],
        ),
      ],
    );
  }

  Future<void> _pickImage() async {
    try {
      final XFile? picked = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 80,
      );
      if (picked != null) {
        setState(() {
          _pickedImage = File(picked.path);
          // 新しく選んだら既存画像はクリアする
          _existingImageUrl = null;
        });
      }
    } catch (e) {
      // ピック失敗は軽く無視
    }
  }
}
