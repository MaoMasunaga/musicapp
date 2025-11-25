import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../module/firestore_service.dart';
import '../message/chat_screen.dart'; // DM遷移用

// ==========================================
// 1. ハブ画面 (一覧)
// ==========================================
class CompanionHubScreen extends StatefulWidget {
  const CompanionHubScreen({super.key});
  @override
  State<CompanionHubScreen> createState() => _CompanionHubScreenState();
}

class _CompanionHubScreenState extends State<CompanionHubScreen> {
  final FirestoreService _service = FirestoreService();
  bool _showMyPosts = false;

  String _formatDate(Timestamp timestamp) =>
      DateFormat('yyyy/MM/dd').format(timestamp.toDate());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF29282D),
      appBar: AppBar(
        title: const Text('同行者募集掲示板'),
        backgroundColor: const Color(0xFF29282D),
        elevation: 0,
      ),
      floatingActionButton: FloatingActionButton(
        onPressed:
            () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CreateCompanionScreen()),
            ),
        backgroundColor: Colors.orangeAccent,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: Column(
        children: [
          // トグルボタン
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: ToggleButtons(
              isSelected: [!_showMyPosts, _showMyPosts],
              onPressed: (index) => setState(() => _showMyPosts = index == 1),
              borderRadius: BorderRadius.circular(20),
              fillColor: Colors.orangeAccent,
              selectedColor: Colors.black,
              color: Colors.white,
              borderColor: Colors.grey,
              selectedBorderColor: Colors.orangeAccent,
              children: const [
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20),
                  child: Text("募集中の一覧"),
                ),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20),
                  child: Text("自分の投稿"),
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream:
                  _showMyPosts
                      ? _service.getMyCompanionPostsStream()
                      : _service.getCompanionPostsStream(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting)
                  return const Center(child: CircularProgressIndicator());
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty)
                  return const Center(
                    child: Text(
                      "投稿はありません",
                      style: TextStyle(color: Colors.grey),
                    ),
                  );

                return ListView.builder(
                  itemCount: snapshot.data!.docs.length,
                  itemBuilder: (context, index) {
                    var doc = snapshot.data!.docs[index];
                    var data = doc.data() as Map<String, dynamic>;
                    bool isMyPost =
                        data['creatorUid'] == _service.currentUserId;
                    bool isFulfilled = data['status'] == 'fulfilled';

                    return Opacity(
                      opacity: isFulfilled ? 0.5 : 1.0,
                      child: Card(
                        color: const Color(0xFF333333),
                        margin: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (isFulfilled)
                                const Chip(
                                  label: Text(
                                    "成立済み",
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              Text(
                                "${data['artistName']} - ${data['eventName']}",
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              Text(
                                "${_formatDate(data['eventDate'])} @ ${data['venueName']}",
                                style: TextStyle(color: Colors.grey[400]),
                              ),
                              const Divider(color: Colors.grey),
                              Text(
                                data['comment'] ?? '',
                                style: const TextStyle(color: Colors.white),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  if (isMyPost) ...[
                                    // 自分の投稿: 編集・削除・希望者確認
                                    IconButton(
                                      icon: const Icon(
                                        Icons.edit,
                                        color: Colors.grey,
                                      ),
                                      onPressed: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder:
                                                (_) => CreateCompanionScreen(
                                                  existingDoc: doc,
                                                ),
                                          ),
                                        );
                                      },
                                    ),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.delete,
                                        color: Colors.red,
                                      ),
                                      onPressed: () async {
                                        await _service.deleteCompanionPost(
                                          doc.id,
                                        );
                                      },
                                    ),
                                    const SizedBox(width: 8),
                                    ElevatedButton(
                                      onPressed:
                                          () => Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder:
                                                  (_) =>
                                                      CompanionRequestsScreen(
                                                        postId: doc.id,
                                                      ),
                                            ),
                                          ),
                                      child: const Text("希望者を確認"),
                                    ),
                                  ] else if (!isFulfilled) ...[
                                    // 他人の投稿: マッチング希望
                                    ElevatedButton(
                                      onPressed: () async {
                                        await _service.requestCompanionMatch(
                                          doc.id,
                                        );
                                        if (mounted)
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            const SnackBar(
                                              content: Text("マッチングを希望しました"),
                                            ),
                                          );
                                      },
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.blue,
                                      ),
                                      child: const Text(
                                        "マッチング希望",
                                        style: TextStyle(color: Colors.white),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ==========================================
// 2. 投稿・編集画面
// ==========================================
class CreateCompanionScreen extends StatefulWidget {
  final DocumentSnapshot? existingDoc;
  const CreateCompanionScreen({super.key, this.existingDoc});
  @override
  State<CreateCompanionScreen> createState() => _CreateCompanionScreenState();
}

class _CreateCompanionScreenState extends State<CreateCompanionScreen> {
  final FirestoreService _service = FirestoreService();
  final _formKey = GlobalKey<FormState>();
  final _artistCtrl = TextEditingController();
  final _eventCtrl = TextEditingController();
  final _venueCtrl = TextEditingController();
  final _commentCtrl = TextEditingController();
  DateTime? _date;

  @override
  void initState() {
    super.initState();
    if (widget.existingDoc != null) {
      var data = widget.existingDoc!.data() as Map<String, dynamic>;
      _artistCtrl.text = data['artistName'];
      _eventCtrl.text = data['eventName'];
      _venueCtrl.text = data['venueName'];
      _commentCtrl.text = data['comment'];
      _date = (data['eventDate'] as Timestamp).toDate();
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _date == null) return;
    String res;
    if (widget.existingDoc != null) {
      res = await _service.updateCompanionPost(
        postId: widget.existingDoc!.id,
        artistName: _artistCtrl.text,
        eventName: _eventCtrl.text,
        venueName: _venueCtrl.text,
        eventDate: _date!,
        comment: _commentCtrl.text,
      );
    } else {
      res = await _service.addCompanionPost(
        artistName: _artistCtrl.text,
        eventName: _eventCtrl.text,
        venueName: _venueCtrl.text,
        eventDate: _date!,
        comment: _commentCtrl.text,
      );
    }
    if (mounted && res == "success") Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF29282D),
      appBar: AppBar(
        title: Text(widget.existingDoc != null ? '募集を編集' : '同行者を募集'),
        backgroundColor: const Color(0xFF29282D),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              _tf(_artistCtrl, 'アーティスト名'),
              const SizedBox(height: 10),
              _tf(_eventCtrl, '公演名'),
              const SizedBox(height: 10),
              _tf(_venueCtrl, '会場名'),
              const SizedBox(height: 10),
              ListTile(
                title: Text(
                  _date == null
                      ? "日程を選択"
                      : DateFormat('yyyy/MM/dd').format(_date!),
                  style: const TextStyle(color: Colors.white),
                ),
                tileColor: Colors.grey[800],
                onTap: () async {
                  final d = await showDatePicker(
                    context: context,
                    initialDate: DateTime.now(),
                    firstDate: DateTime.now(),
                    lastDate: DateTime(2100),
                  );
                  if (d != null) setState(() => _date = d);
                },
              ),
              const SizedBox(height: 10),
              _tf(_commentCtrl, 'コメント', maxLines: 3),
              const SizedBox(height: 20),
              ElevatedButton(onPressed: _submit, child: const Text("保存")),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tf(TextEditingController c, String l, {int maxLines = 1}) =>
      TextFormField(
        controller: c,
        maxLines: maxLines,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          labelText: l,
          filled: true,
          fillColor: Colors.grey[850],
        ),
      );
}

// ==========================================
// 3. 申請一覧 & 承認画面
// ==========================================
class CompanionRequestsScreen extends StatelessWidget {
  final String postId;
  const CompanionRequestsScreen({super.key, required this.postId});

  @override
  Widget build(BuildContext context) {
    final FirestoreService _service = FirestoreService();
    return Scaffold(
      backgroundColor: const Color(0xFF29282D),
      appBar: AppBar(
        title: const Text('マッチング希望者'),
        backgroundColor: const Color(0xFF29282D),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _service.getCompanionRequestsStream(postId),
        builder: (context, snapshot) {
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty)
            return const Center(
              child: Text("希望者はまだいません", style: TextStyle(color: Colors.grey)),
            );

          return ListView.builder(
            itemCount: snapshot.data!.docs.length,
            itemBuilder: (context, index) {
              var doc = snapshot.data!.docs[index];
              var data = doc.data() as Map<String, dynamic>;
              return ListTile(
                title: Text(
                  data['requesterName'] ?? '名無し',
                  style: const TextStyle(color: Colors.white),
                ),
                subtitle: Text(
                  "Status: ${data['status']}",
                  style: const TextStyle(color: Colors.grey),
                ),
                trailing:
                    data['status'] == 'pending'
                        ? ElevatedButton(
                          onPressed: () async {
                            String res = await _service.approveCompanionMatch(
                              postId,
                              data['requesterUid'],
                            );
                            if (!res.startsWith('error') && context.mounted) {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder:
                                      (_) => ChatScreen(
                                        chatRoomId: res,
                                        receiverName: data['requesterName'],
                                      ),
                                ),
                              );
                            }
                          },
                          child: const Text("承認してDM"),
                        )
                        : const Icon(Icons.check, color: Colors.green),
              );
            },
          );
        },
      ),
    );
  }
}
