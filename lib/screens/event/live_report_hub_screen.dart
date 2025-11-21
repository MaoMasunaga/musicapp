import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../../module/firestore_service.dart';

// ==========================================
// 1. ハブ画面 (一覧)
// ==========================================
class LiveReportHubScreen extends StatelessWidget {
  const LiveReportHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final FirestoreService firestoreService = FirestoreService();

    return Scaffold(
      backgroundColor: const Color(0xFF29282D),
      appBar: AppBar(
        title: const Text('ライブ体験記'),
        backgroundColor: const Color(0xFF29282D),
        elevation: 0,
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const CreateLiveReportScreen(),
            ),
          );
        },
        backgroundColor: Colors.orangeAccent,
        child: const Icon(Icons.edit, color: Colors.white),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: firestoreService.getLiveReportsStream(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting)
            return const Center(child: CircularProgressIndicator());
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty)
            return const Center(
              child: Text("投稿はありません", style: TextStyle(color: Colors.grey)),
            );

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
                            radius: 12,
                            backgroundImage:
                                (data['creatorIconUrl'] != null &&
                                        data['creatorIconUrl'] != "")
                                    ? NetworkImage(data['creatorIconUrl'])
                                    : null,
                            child:
                                (data['creatorIconUrl'] == null ||
                                        data['creatorIconUrl'] == "")
                                    ? const Icon(Icons.person, size: 16)
                                    : null,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            data['creatorName'] ?? '名無し',
                            style: const TextStyle(
                              color: Colors.grey,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        "${data['artistName']} - ${data['eventName']}",
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const Divider(color: Colors.grey),
                      Text(
                        data['report'] ?? '',
                        style: const TextStyle(color: Colors.white),
                        maxLines: 5,
                        overflow: TextOverflow.ellipsis,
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
class CreateLiveReportScreen extends StatefulWidget {
  const CreateLiveReportScreen({super.key});

  @override
  State<CreateLiveReportScreen> createState() => _CreateLiveReportScreenState();
}

class _CreateLiveReportScreenState extends State<CreateLiveReportScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TextEditingController _artistController = TextEditingController();
  final TextEditingController _eventController = TextEditingController();
  final TextEditingController _reportController = TextEditingController();
  bool _isLoading = false;

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    String result = await _firestoreService.addLiveReport(
      artistName: _artistController.text,
      eventName: _eventController.text,
      report: _reportController.text,
    );

    setState(() => _isLoading = false);

    if (mounted) {
      if (result == "success") {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('体験記を投稿しました'),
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
        title: const Text('体験記を書く'),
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
              _buildTextField(
                _reportController,
                '感想・レポート',
                Icons.article,
                maxLines: 10,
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
                        '投稿する',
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
        prefixIcon: maxLines == 1 ? Icon(icon, color: Colors.grey) : null,
        filled: true,
        fillColor: Colors.grey[850],
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide.none,
        ),
        alignLabelWithHint: true,
      ),
      validator: (v) => (v == null || v.isEmpty) ? '必須項目です' : null,
    );
  }
}
