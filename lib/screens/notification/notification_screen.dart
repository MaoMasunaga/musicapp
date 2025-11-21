import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../../module/firestore_service.dart';
import 'package:intl/intl.dart';
import '../home/post_detail_screen.dart'; // 投稿詳細へ遷移するため
import '../profile/profile_screen.dart'; // プロフィールへ遷移するため

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  final FirestoreService _firestoreService = FirestoreService();

  String _formatDate(Timestamp? timestamp) {
    if (timestamp == null) return '';
    final now = DateTime.now();
    final date = timestamp.toDate();
    final diff = now.difference(date);

    if (diff.inDays > 0) {
      return DateFormat('MM/dd').format(date);
    } else if (diff.inHours > 0) {
      return '${diff.inHours}時間前';
    } else if (diff.inMinutes > 0) {
      return '${diff.inMinutes}分前';
    } else {
      return '今';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF29282D),
      appBar: AppBar(
        title: const Text('通知'),
        backgroundColor: const Color(0xFF29282D),
        elevation: 0,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _firestoreService.getNotificationsStream(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.notifications_none,
                    size: 80,
                    color: Colors.grey[700],
                  ),
                  const SizedBox(height: 16),
                  Text('通知はまだありません', style: TextStyle(color: Colors.grey[500])),
                ],
              ),
            );
          }

          return ListView.builder(
            itemCount: snapshot.data!.docs.length,
            itemBuilder: (context, index) {
              var doc = snapshot.data!.docs[index];
              var data = doc.data() as Map<String, dynamic>;

              String type = data['type'];
              String senderUid = data['senderUid'] ?? '';
              String senderName = data['senderName'] ?? '不明なユーザー';
              String? senderIconUrl = data['senderIconUrl'];
              String? postId = data['postId'];
              String? text = data['text'];

              // 通知の種類によってアイコンとメッセージを変える
              IconData typeIcon;
              Color typeColor;
              String message;
              Widget? subtitle;

              switch (type) {
                case 'like':
                  typeIcon = Icons.favorite;
                  typeColor = Colors.pink;
                  message = 'さんがあなたの投稿にいいねしました';
                  break;
                case 'reply':
                  typeIcon = Icons.chat_bubble;
                  typeColor = Colors.blue;
                  message = 'さんが返信しました';
                  subtitle = Text(
                    text ?? '',
                    style: TextStyle(color: Colors.grey[400]),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  );
                  break;
                case 'follow':
                  typeIcon = Icons.person_add;
                  typeColor = Colors.green;
                  message = 'さんがあなたをフォローしました';
                  break;
                default:
                  typeIcon = Icons.notifications;
                  typeColor = Colors.grey;
                  message = 'さんからの通知';
              }

              return ListTile(
                leading: Stack(
                  children: [
                    // ユーザーアイコン
                    CircleAvatar(
                      backgroundColor: Colors.grey[700],
                      backgroundImage:
                          (senderIconUrl != null && senderIconUrl.isNotEmpty)
                              ? NetworkImage(senderIconUrl)
                              : null,
                      child:
                          (senderIconUrl == null || senderIconUrl.isEmpty)
                              ? const Icon(Icons.person, color: Colors.white)
                              : null,
                    ),
                    // 右下のタイプアイコンバッジ
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: const BoxDecoration(
                          color: Color(0xFF29282D),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(typeIcon, size: 14, color: typeColor),
                      ),
                    ),
                  ],
                ),
                title: RichText(
                  text: TextSpan(
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                    children: [
                      TextSpan(
                        text: senderName,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      TextSpan(text: "\n$message"),
                    ],
                  ),
                ),
                subtitle: subtitle,
                trailing: Text(
                  _formatDate(data['createdAt']),
                  style: TextStyle(color: Colors.grey[600], fontSize: 12),
                ),
                onTap: () async {
                  // タップ時の遷移
                  if (type == 'follow') {
                    // プロフィールへ
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => ProfileScreen(userId: senderUid),
                      ),
                    );
                  } else if (postId != null) {
                    // 投稿詳細へ (データ取得が必要)
                    // 簡易的に空データで遷移させ、詳細画面で再取得させるのが一般的だが、
                    // 今回は詳細画面が postData を要求するため、Firestoreから取得してから遷移
                    try {
                      var postSnapshot =
                          await FirebaseFirestore.instance
                              .collection('posts')
                              .doc(postId)
                              .get();
                      if (postSnapshot.exists && mounted) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder:
                                (context) => PostDetailScreen(
                                  postId: postId,
                                  postData:
                                      postSnapshot.data()
                                          as Map<String, dynamic>,
                                ),
                          ),
                        );
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('投稿が見つかりません')),
                        );
                      }
                    } catch (e) {
                      // エラー処理
                    }
                  }
                },
              );
            },
          );
        },
      ),
    );
  }
}
