import 'package:flutter/material.dart';
// ▼▼▼ ここの import パスを修正しました ▼▼▼
import '../../module/firestore_service.dart'; // FirestoreServiceをインポート
// ▲▲▲ 修正完了 ▲▲▲

class RegisterScheduleScreen extends StatefulWidget {
  const RegisterScheduleScreen({super.key});

  @override
  State<RegisterScheduleScreen> createState() => _RegisterScheduleScreenState();
}

class _RegisterScheduleScreenState extends State<RegisterScheduleScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TextEditingController _artistNameController = TextEditingController();
  final TextEditingController _eventNameController = TextEditingController();
  final TextEditingController _venueNameController = TextEditingController();
  DateTime? _selectedDate;

  bool _isLoading = false;

  @override
  void dispose() {
    _artistNameController.dispose();
    _eventNameController.dispose();
    _venueNameController.dispose();
    super.dispose();
  }

  /// 日付選択ピッカーを表示する
  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime(2101),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  /// フォームを送信してライブを登録する
  Future<void> _submitForm() async {
    if (_formKey.currentState!.validate() && _selectedDate != null) {
      setState(() { _isLoading = true; });

      String result = await _firestoreService.addScheduledLive(
        artistName: _artistNameController.text,
        eventName: _eventNameController.text,
        venueName: _venueNameController.text,
        eventDate: _selectedDate!,
      );

      setState(() { _isLoading = false; });

      if (mounted) {
        if (result == "success") {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('参加予定ライブを登録しました！'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context); // 成功したら前の画面（イベントページ）に戻る
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('エラー: $result'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } else if (_selectedDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('日程を選択してください'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF29282D),
      appBar: AppBar(
        title: const Text('参戦ライブを登録'),
        backgroundColor: const Color(0xFF29282D),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              // アーティスト名
              _buildTextField(
                controller: _artistNameController,
                label: 'アーティスト名',
                icon: Icons.person_outline,
                validator: (value) => (value == null || value.isEmpty) ? '必須項目です' : null,
              ),
              const SizedBox(height: 16),
              
              // 公演名
              _buildTextField(
                controller: _eventNameController,
                label: '公演名',
                icon: Icons.music_note_outlined,
                validator: (value) => (value == null || value.isEmpty) ? '必須項目です' : null,
              ),
              const SizedBox(height: 16),

              // 会場名 (任意)
              _buildTextField(
                controller: _venueNameController,
                label: '公演会場（任意）',
                icon: Icons.location_on_outlined,
              ),
              const SizedBox(height: 16),

              // 日程選択
              ListTile(
                tileColor: Colors.grey[850],
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                leading: Icon(Icons.calendar_today_outlined, color: Colors.grey[400]),
                title: Text(
                  _selectedDate == null
                      ? '日程を選択'
                      : "${_selectedDate!.year}/${_selectedDate!.month}/${_selectedDate!.day}",
                  style: TextStyle(color: Colors.white),
                ),
                onTap: () => _selectDate(context),
              ),
              const SizedBox(height: 32),

              // 登録ボタン
              _isLoading
                  ? const CircularProgressIndicator()
                  : SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _submitForm,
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
            ],
          ),
        ),
      ),
    );
  }

  // フォーム用テキストフィールド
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
}