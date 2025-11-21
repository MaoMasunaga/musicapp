import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../module/firestore_service.dart';

// ==========================================
// 1. ハブ画面 (一覧)
// ==========================================
class CompanionHubScreen extends StatelessWidget {
  const CompanionHubScreen({super.key});

  String _formatDate(Timestamp timestamp) {
    return DateFormat('yyyy/MM/dd').format(timestamp.toDate());
  }

  @override
  Widget build(BuildContext context) {
    final FirestoreService firestoreService = FirestoreService();

    return Scaffold(
      backgroundColor: const Color(0xFF29282D),
      appBar: AppBar(
        title: const Text('同行者募集掲示板'),
        backgroundColor: const Color(0xFF29282D),
        elevation: 0,
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const CreateCompanionScreen(),
            ),
          );
        },
        backgroundColor: Colors.orangeAccent,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: firestoreService.getCompanionPostsStream(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Text("募集中の投稿はありません", style: TextStyle(color: Colors.grey)),
            );
          }

          return ListView.builder(
            itemCount: snapshot.data!.docs.length,
            itemBuilder: (context, index) {
              var data =
                  snapshot.data!.docs[index].data() as Map<String, dynamic>;
              return Card(
                color: const Color(0xFF333333),
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 16,
                            backgroundImage:
                                (data['creatorIconUrl'] != null &&
                                        data['creatorIconUrl'] != "")
                                    ? NetworkImage(data['creatorIconUrl'])
                                    : null,
                            child:
                                (data['creatorIconUrl'] == null ||
                                        data['creatorIconUrl'] == "")
                                    ? const Icon(Icons.person, size: 20)
                                    : null,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            data['creatorName'] ?? '名無し',
                            style: const TextStyle(color: Colors.grey),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.orangeAccent.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              _formatDate(data['eventDate']),
                              style: const TextStyle(
                                color: Colors.orangeAccent,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        "${data['artistName']} - ${data['eventName']}",
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        "@ ${data['venueName']}",
                        style: TextStyle(color: Colors.grey[400], fontSize: 14),
                      ),
                      const Divider(color: Colors.grey),
                      Text(
                        data['comment'] ?? '',
                        style: const TextStyle(color: Colors.white),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

// ==========================================
// 2. 投稿画面
// ==========================================
class CreateCompanionScreen extends StatefulWidget {
  const CreateCompanionScreen({super.key});

  @override
  State<CreateCompanionScreen> createState() => _CreateCompanionScreenState();
}

class _CreateCompanionScreenState extends State<CreateCompanionScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TextEditingController _artistController = TextEditingController();
  final TextEditingController _eventController = TextEditingController();
  final TextEditingController _venueController = TextEditingController();
  final TextEditingController _commentController = TextEditingController();
  DateTime? _selectedDate;
  bool _isLoading = false;

  Future<void> _submit() async {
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
    setState(() => _isLoading = true);

    String result = await _firestoreService.addCompanionPost(
      artistName: _artistController.text,
      eventName: _eventController.text,
      venueName: _venueController.text,
      eventDate: _selectedDate!,
      comment: _commentController.text,
    );

    setState(() => _isLoading = false);

    if (mounted) {
      if (result == "success") {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('募集を投稿しました'),
            backgroundColor: Colors.green,
          ),
        );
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
        title: const Text('同行者を募集'),
        backgroundColor: const Color(0xFF29282D),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              _buildTextField(_artistController, 'アーティスト名', Icons.person),
              const SizedBox(height: 16),
              _buildTextField(_eventController, '公演名', Icons.music_note),
              const SizedBox(height: 16),
              _buildTextField(_venueController, '会場名', Icons.location_on),
              const SizedBox(height: 16),
              ListTile(
                tileColor: Colors.grey[850],
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                leading: const Icon(Icons.calendar_today, color: Colors.grey),
                title: Text(
                  _selectedDate == null
                      ? '日程を選択'
                      : DateFormat('yyyy/MM/dd').format(_selectedDate!),
                  style: const TextStyle(color: Colors.white),
                ),
                onTap: () async {
                  final d = await showDatePicker(
                    context: context,
                    initialDate: DateTime.now(),
                    firstDate: DateTime.now(),
                    lastDate: DateTime(2100),
                  );
                  if (d != null) setState(() => _selectedDate = d);
                },
              ),
              const SizedBox(height: 16),
              _buildTextField(
                _commentController,
                'コメント (条件など)',
                Icons.comment,
                maxLines: 3,
              ),
              const SizedBox(height: 32),
              _isLoading
                  ? const CircularProgressIndicator()
                  : SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orangeAccent,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: const Text(
                        '募集する',
                        style: TextStyle(color: Colors.white, fontSize: 18),
                      ),
                    ),
                  ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(
    TextEditingController ctrl,
    String label,
    IconData icon, {
    int maxLines = 1,
  }) {
    return TextFormField(
      controller: ctrl,
      maxLines: maxLines,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.grey),
        prefixIcon: Icon(icon, color: Colors.grey),
        filled: true,
        fillColor: Colors.grey[850],
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide.none,
        ),
      ),
      validator: (v) => (v == null || v.isEmpty) ? '必須項目です' : null,
    );
  }
}
