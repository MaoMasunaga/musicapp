import 'dart:io'; // File型
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart'; // 画像選択
import 'package:image_cropper/image_cropper.dart'; // トリミング
import '../../module/firestore_service.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final ImagePicker _picker = ImagePicker();

  // コントローラー
  late TextEditingController _usernameController;
  late TextEditingController _displayNameController;
  late TextEditingController _bioController;
  late TextEditingController _favoriteSongController;

  // 画像管理
  File? _newIconFile;
  File? _newHeaderFile;
  String? _currentIconUrl;
  String? _currentHeaderUrl;

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _usernameController = TextEditingController();
    _displayNameController = TextEditingController();
    _bioController = TextEditingController();
    _favoriteSongController = TextEditingController();

    _loadCurrentUser();
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _displayNameController.dispose();
    _bioController.dispose();
    _favoriteSongController.dispose();
    super.dispose();
  }

  Future<void> _loadCurrentUser() async {
    final uid = _firestoreService.currentUserId;
    if (uid == null) return;

    var snapshot = await _firestoreService.getCurrentUserStream().first;
    if (snapshot.exists) {
      var data = snapshot.data() as Map<String, dynamic>;
      setState(() {
        _usernameController.text = data['username'] ?? '';
        _displayNameController.text = data['displayName'] ?? '';
        _bioController.text = data['bio'] ?? '';
        _currentIconUrl = data['iconUrl'];
        _currentHeaderUrl = data['headerUrl'];

        var favSong = data['favoriteSong'] as Map<String, dynamic>?;
        _favoriteSongController.text = favSong?['trackName'] ?? '';
      });
    }
  }

  // 画像を選択してトリミングするメソッド
  Future<void> _pickImage(bool isHeader) async {
    final XFile? pickedFile = await _picker.pickImage(
      source: ImageSource.gallery,
    );
    if (pickedFile != null) {
      // トリミング処理
      CroppedFile? croppedFile = await ImageCropper().cropImage(
        sourcePath: pickedFile.path,
        aspectRatio:
            isHeader
                ? const CropAspectRatio(ratioX: 3, ratioY: 1) // ヘッダーは横長
                : const CropAspectRatio(ratioX: 1, ratioY: 1), // アイコンは正方形
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: '編集',
            toolbarColor: Colors.black,
            toolbarWidgetColor: Colors.white,
            initAspectRatio: CropAspectRatioPreset.original,
            lockAspectRatio: true,
          ),
          IOSUiSettings(title: '編集'),
        ],
      );

      if (croppedFile != null) {
        setState(() {
          if (isHeader) {
            _newHeaderFile = File(croppedFile.path);
          } else {
            _newIconFile = File(croppedFile.path);
          }
        });
      }
    }
  }

  // 保存処理
  Future<void> _saveProfile() async {
    setState(() {
      _isLoading = true;
    });

    try {
      String? iconUrl = _currentIconUrl;
      String? headerUrl = _currentHeaderUrl;
      String uid = _firestoreService.currentUserId!;

      // 1. 新しいアイコンがあればアップロード
      if (_newIconFile != null) {
        iconUrl = await _firestoreService.uploadImage(
          _newIconFile!,
          'user_icons/$uid.jpg',
        );
      }

      // 2. 新しいヘッダーがあればアップロード
      if (_newHeaderFile != null) {
        headerUrl = await _firestoreService.uploadImage(
          _newHeaderFile!,
          'user_headers/$uid.jpg',
        );
      }

      // 3. Firestoreを更新
      String result = await _firestoreService.updateUserProfile(
        displayName: _displayNameController.text,
        bio: _bioController.text,
        iconUrl: iconUrl,
        headerUrl: headerUrl,
        favoriteSong: _favoriteSongController.text,
      );

      if (result == "success") {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('プロフィールを更新しました')));
          Navigator.pop(context); // 戻る
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('エラー: $result'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('エラーが発生しました: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted)
        setState(() {
          _isLoading = false;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF29282D),
      appBar: AppBar(
        backgroundColor: const Color(0xFF29282D),
        elevation: 0,
        leading: TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('キャンセル', style: TextStyle(color: Colors.white)),
        ),
        leadingWidth: 100,
        title: const Text('プロフィールを編集', style: TextStyle(fontSize: 16)),
        centerTitle: true,
        actions: [
          _isLoading
              ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(16.0),
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.orangeAccent,
                    ),
                  ),
                ),
              )
              : TextButton(
                onPressed: _saveProfile,
                child: const Text(
                  '保存',
                  style: TextStyle(
                    color: Colors.orangeAccent,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // 1. ヘッダーとアイコンの編集エリア
            SizedBox(
              height: 200,
              child: Stack(
                alignment: Alignment.bottomLeft,
                children: [
                  // ヘッダー画像
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: 150,
                    child: GestureDetector(
                      onTap: () => _pickImage(true), // ヘッダー選択
                      child: Container(
                        color: Colors.grey[800],
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            if (_newHeaderFile != null)
                              Image.file(_newHeaderFile!, fit: BoxFit.cover)
                            else if (_currentHeaderUrl != null &&
                                _currentHeaderUrl!.isNotEmpty)
                              Image.network(
                                _currentHeaderUrl!,
                                fit: BoxFit.cover,
                              )
                            else
                              const Icon(
                                Icons.camera_alt,
                                color: Colors.white54,
                              ),

                            Container(
                              color: Colors.black26,
                              child: const Center(
                                child: Icon(
                                  Icons.camera_alt_outlined,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  // アイコン画像
                  Positioned(
                    bottom: 0,
                    left: 16,
                    child: GestureDetector(
                      onTap: () => _pickImage(false), // アイコン選択
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: Color(0xFF29282D),
                          shape: BoxShape.circle,
                        ),
                        child: CircleAvatar(
                          radius: 40,
                          backgroundColor: Colors.grey[700],
                          backgroundImage:
                              _newIconFile != null
                                  ? FileImage(_newIconFile!)
                                  : (_currentIconUrl != null &&
                                      _currentIconUrl!.isNotEmpty)
                                  ? NetworkImage(_currentIconUrl!)
                                      as ImageProvider
                                  : null,
                          child:
                              (_newIconFile == null &&
                                      (_currentIconUrl == null ||
                                          _currentIconUrl!.isEmpty))
                                  ? const Icon(
                                    Icons.camera_alt_outlined,
                                    color: Colors.white,
                                  )
                                  : null,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // 2. 入力フォーム
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Column(
                children: [
                  _buildTextField(
                    controller: _displayNameController,
                    label: '名前（表示名）',
                  ),
                  const SizedBox(height: 16),
                  _buildTextField(
                    controller: _bioController,
                    label: '自己紹介',
                    maxLines: 3,
                  ),
                  const SizedBox(height: 16),
                  _buildTextField(
                    controller: _favoriteSongController,
                    label: 'お気に入りの楽曲',
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _usernameController,
                    enabled: false,
                    style: const TextStyle(color: Colors.grey),
                    decoration: InputDecoration(
                      labelText: 'ユーザーID',
                      labelStyle: const TextStyle(color: Colors.grey),
                      filled: true,
                      fillColor: Colors.black26,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    int maxLines = 1,
  }) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: Colors.grey[400]),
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
