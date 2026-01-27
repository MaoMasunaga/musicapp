import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../module/firestore_service.dart'; // パスを確認してください
import 'post_card.dart'; // PostCardをインポート
import '../profile/profile_screen.dart'; // プロフィール画面をインポート

class PostDetailScreen extends StatefulWidget {
  final String postId;
  final Map<String, dynamic> postData; // 親投稿のデータ

  const PostDetailScreen({
    super.key,
    required this.postId,
    required this.postData,
  });

  @override
  State<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends State<PostDetailScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final TextEditingController _replyController = TextEditingController();

  // 返信送信処理
  void _sendReply() {
    if (_replyController.text.trim().isEmpty) return;

    _firestoreService.addReply(
      postId: widget.postId,
      text: _replyController.text,
    );

    _replyController.clear();
    FocusScope.of(context).unfocus(); // キーボードを閉じる
  }

  String _formatDate(Timestamp? timestamp) {
    if (timestamp == null) return '';
    return DateFormat('MM/dd HH:mm').format(timestamp.toDate());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF29282D),
      appBar: AppBar(
        title: const Text('ポスト'),
        backgroundColor: const Color(0xFF29282D),
        elevation: 0,
      ),
      body: Column(
        children: [
          // 1. 投稿内容と返信一覧 (スクロール可能エリア)
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  // 親投稿 (PostCardを再利用、isDetail: true にする)
                  PostCard(
                    postId: widget.postId,
                    data: widget.postData,
                    isDetail: true,
                  ),
                  const Divider(color: Colors.grey),

                  // 返信一覧
                  StreamBuilder<QuerySnapshot>(
                    stream: _firestoreService.getRepliesStream(widget.postId),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      var replies = snapshot.data!.docs;

                      if (replies.isEmpty) {
                        return const Padding(
                          padding: EdgeInsets.all(20.0),
                          child: Text(
                            "まだ返信はありません",
                            style: TextStyle(color: Colors.grey),
                          ),
                        );
                      }

                      return ListView.builder(
                        shrinkWrap: true, // SingleChildScrollView内なので必須
                        physics:
                            const NeverScrollableScrollPhysics(), // スクロールは親に任せる
                        itemCount: replies.length,
                        itemBuilder: (context, index) {
                          var data =
                              replies[index].data() as Map<String, dynamic>;
                          String uid = data['creatorUid'] ?? '';
                          return StreamBuilder<DocumentSnapshot>(
                            stream: _firestoreService.getUserStream(uid),
                            builder: (context, userSnapshot) {
                              String iconUrl = '';
                              if (userSnapshot.hasData && userSnapshot.data!.exists) {
                                var userData = userSnapshot.data!.data() as Map<String, dynamic>;
                                iconUrl = userData['iconUrl'] ?? '';
                              }
                              return ListTile(
                                leading: GestureDetector(
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) => ProfileScreen(userId: uid),
                                      ),
                                    );
                                  },
                                  child: CircleAvatar(
                                    backgroundImage: iconUrl.isNotEmpty ? NetworkImage(iconUrl) : null,
                                    child: iconUrl.isEmpty ? const Icon(Icons.person) : null,
                                  ),
                                ),
                                title: Row(
                                  children: [
                                    Text(
                                      data['creatorName'] ?? '名無し',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      data['creatorUsername'] ?? '',
                                      style: TextStyle(
                                        color: Colors.grey[500],
                                        fontSize: 12,
                                      ),
                                    ),
                                    const Spacer(),
                                    Text(
                                      _formatDate(data['createdAt']),
                                      style: TextStyle(
                                        color: Colors.grey[600],
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                                subtitle: Text(
                                  data['text'] ?? '',
                                  style: const TextStyle(color: Colors.white),
                                ),
                              );
                            },
                          );
                        },
                      );
                    },
                  ),
                ],
              ),
            ),
          ),

          // 2. 返信入力欄 (画面下部に固定)
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 8.0,
              vertical: 12.0,
            ),
            decoration: BoxDecoration(
              color: Colors.grey[850],
              border: Border(top: BorderSide(color: Colors.grey[700]!)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _replyController,
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(
                      hintText: '返信をポスト',
                      hintStyle: TextStyle(color: Colors.grey),
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(horizontal: 16),
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.send, color: Colors.orangeAccent),
                  onPressed: _sendReply,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
