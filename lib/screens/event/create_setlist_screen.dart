import 'package:cloud_firestore/cloud_firestore.dart'; // (インポート追加)
import 'package:flutter/material.dart';
import '../../module/firestore_service.dart'; // 相対パスに変更
import 'package:intl/intl.dart';

class CreateSetlistScreen extends StatefulWidget {
  // ▼▼▼ 編集モード用に、既存のデータを受け取れるようにする ▼▼▼
  final DocumentSnapshot? existingSetlist;

  const CreateSetlistScreen({
    super.key,
    this.existingSetlist, // コンストラクタを修正
  });
  // ▲▲▲ 修正完了 ▲▲▲

  @override
  State<CreateSetlistScreen> createState() => _CreateSetlistScreenState();
}

class _CreateSetlistScreenState extends State<CreateSetlistScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TextEditingController _artistController = TextEditingController();
  final TextEditingController _eventNameController = TextEditingController();
  final TextEditingController _venueController = TextEditingController();
  DateTime? _selectedDate;

  List<TextEditingController> _songControllers = [];
  bool _isLoading = false;
  bool _isEditMode = false; // 編集モードかどうか

  @override
  void initState() {
    super.initState();

    // ▼▼▼ 編集モードか新規モードかで初期動作を変更 ▼▼▼
    if (widget.existingSetlist != null) {
      // --- 編集モード ---
      _isEditMode = true;
      var data = widget.existingSetlist!.data() as Map<String, dynamic>;

      // 既存のデータでフォームを埋める
      _artistController.text = data['artistName'] ?? '';
      _eventNameController.text = data['eventName'] ?? '';
      _venueController.text = data['venueName'] ?? '';
      _selectedDate = (data['eventDate'] as Timestamp).toDate();

      // 曲リストを復元
      var songs = List<String>.from(data['songs'] ?? []);
      _songControllers =
          songs.map((song) => TextEditingController(text: song)).toList();
    } else {
      // --- 新規作成モード ---
      _isEditMode = false;
      // 最初の5つの空フォームを用意
      for (int i = 0; i < 5; i++) {
        _songControllers.add(TextEditingController());
      }
    }
    // ▲▲▲ 修正完了 ▲▲▲
  }

  @override
  void dispose() {
    _artistController.dispose();
    _eventNameController.dispose();
    _venueController.dispose();
    for (var controller in _songControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _addSongField() {
    setState(() {
      _songControllers.add(TextEditingController());
    });
  }

  void _removeSongField(int index) {
    setState(() {
      _songControllers[index].dispose();
      _songControllers.removeAt(index);
    });
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  /// セットリストを投稿（または更新）
  Future<void> _submitSetlist() async {
    if (!_formKey.currentState!.validate() || _selectedDate == null) {
      if (_selectedDate == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('日程を選択してください'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    setState(() {
      _isLoading = true;
    });

    final List<String> songs =
        _songControllers
            .map((controller) => controller.text.trim())
            .where((song) => song.isNotEmpty)
            .toList();

    if (songs.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('1曲以上入力してください'),
          backgroundColor: Colors.red,
        ),
      );
      setState(() {
        _isLoading = false;
      });
      return;
    }

    String result;

    // ▼▼▼ 編集モードかどうかの分岐を追加 ▼▼▼
    if (_isEditMode) {
      // --- 更新処理 ---
      result = await _firestoreService.updateSetlist(
        setlistId: widget.existingSetlist!.id, // ドキュメントIDを渡す
        artistName: _artistController.text,
        eventName: _eventNameController.text,
        venueName: _venueController.text,
        eventDate: _selectedDate!,
        songs: songs,
      );
    } else {
      // --- 新規作成処理 ---
      result = await _firestoreService.addSetlist(
        artistName: _artistController.text,
        eventName: _eventNameController.text,
        venueName: _venueController.text,
        eventDate: _selectedDate!,
        songs: songs,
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
            // ▼▼▼ メッセージを分岐 ▼▼▼
            content: Text(_isEditMode ? 'セットリストを更新しました！' : 'セットリストを共有しました！'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context); // 成功したら前の画面（ハブ）に戻る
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
        title: Text(_isEditMode ? 'セットリストを編集' : 'セットリストを共有'),
        backgroundColor: const Color(0xFF29282D),
        elevation: 0,
        actions: [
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
                icon: Icon(
                  _isEditMode ? Icons.save_outlined : Icons.send_outlined,
                ),
                onPressed: _submitSetlist,
              ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              // アーティスト名
              _buildTextField(
                controller: _artistController,
                label: 'アーティスト名',
                icon: Icons.person_outline,
                validator:
                    (value) =>
                        (value == null || value.isEmpty) ? '必須項目です' : null,
              ),
              const SizedBox(height: 16),

              // 公演名
              _buildTextField(
                controller: _eventNameController,
                label: '公演名（ツアー名など）',
                icon: Icons.music_note_outlined,
                validator:
                    (value) =>
                        (value == null || value.isEmpty) ? '必須項目です' : null,
              ),
              const SizedBox(height: 16),

              // 公演会場
              _buildTextField(
                controller: _venueController,
                label: '公演会場',
                icon: Icons.location_on_outlined,
                validator:
                    (value) =>
                        (value == null || value.isEmpty) ? '必須項目です' : null,
              ),
              const SizedBox(height: 16),

              // 日程選択
              ListTile(
                tileColor: Colors.grey[850],
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                leading: Icon(
                  Icons.calendar_today_outlined,
                  color: Colors.grey[400],
                ),
                title: Text(
                  _selectedDate == null
                      ? '日程を選択'
                      : DateFormat('yyyy/MM/dd').format(_selectedDate!),
                  style: TextStyle(color: Colors.white),
                ),
                onTap: () => _selectDate(context),
              ),
              const Divider(height: 32, color: Colors.grey),

              // 曲入力フォーム (動的リスト)
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _songControllers.length,
                itemBuilder: (context, index) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8.0),
                    child: Row(
                      children: [
                        Text(
                          "${index + 1}.",
                          style: TextStyle(
                            color: Colors.grey[400],
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildSongField(
                            controller: _songControllers[index],
                            label: '曲名',
                          ),
                        ),
                        IconButton(
                          icon: Icon(
                            Icons.remove_circle_outline,
                            color: Colors.grey[600],
                          ),
                          onPressed: () => _removeSongField(index),
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),

              // 曲数を追加するボタン
              TextButton.icon(
                onPressed: _addSongField,
                icon: const Icon(Icons.add, color: Colors.orangeAccent),
                label: const Text(
                  '曲を追加',
                  style: TextStyle(color: Colors.orangeAccent),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ( _buildTextField と _buildSongField は変更なし)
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

  Widget _buildSongField({
    required TextEditingController controller,
    required String label,
  }) {
    return TextFormField(
      controller: controller,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: Colors.grey[500]),
        filled: true,
        fillColor: Colors.grey[850],
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
      ),
    );
  }
}
