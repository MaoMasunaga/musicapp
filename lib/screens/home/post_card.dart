import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../module/firestore_service.dart';
import '../profile/profile_screen.dart';
import 'post_detail_screen.dart';

class PostCard extends StatelessWidget {
  final String postId;
  final Map<String, dynamic> data;
  final bool isDetail;

  const PostCard({
    super.key,
    required this.postId,
    required this.data,
    this.isDetail = false,
  });

  @override
  Widget build(BuildContext context) {
    final FirestoreService firestoreService = FirestoreService();

    String uid = data['creatorUid'] ?? '';
    String name = data['creatorName'] ?? '名無し';
    String username = data['creatorUsername'] ?? '';
    String text = data['text'] ?? '';
    int likeCount = data['likeCount'] ?? 0;
    int replyCount = data['replyCount'] ?? 0;
    int repostCount = data['repostCount'] ?? 0; // リツイート数

    // 自分の投稿かどうか
    bool isMe = (uid == firestoreService.currentUserId);

    return GestureDetector(
      onTap:
          isDetail
              ? null
              : () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder:
                        (context) =>
                            PostDetailScreen(postId: postId, postData: data),
                  ),
                );
              },
      child: Card(
        color: const Color(0xFF333333),
        margin:
            isDetail
                ? EdgeInsets.zero
                : const EdgeInsets.symmetric(vertical: 4),
        shape:
            isDetail
                ? const RoundedRectangleBorder()
                : RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12.0),
                  side: BorderSide(color: Colors.grey[700]!, width: 0.5),
                ),
        elevation: 0,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  StreamBuilder<DocumentSnapshot>(
                    stream: firestoreService.getUserStream(uid),
                    builder: (context, userSnapshot) {
                      String iconUrl = '';
                      if (userSnapshot.hasData && userSnapshot.data!.exists) {
                        var userData = userSnapshot.data!.data() as Map<String, dynamic>;
                        iconUrl = userData['iconUrl'] ?? '';
                      }
                      return GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => ProfileScreen(userId: uid),
                            ),
                          );
                        },
                        child: CircleAvatar(
                          radius: 20,
                          backgroundImage: iconUrl.isNotEmpty ? NetworkImage(iconUrl) : null,
                          child: iconUrl.isEmpty ? const Icon(Icons.person, size: 24) : null,
                        ),
                      );
                    },
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          username,
                          style: TextStyle(
                            color: Colors.grey[500],
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // ▼▼▼ メニューボタン (ブロック機能など) ▼▼▼
                  if (!isMe) // 自分以外の投稿にのみ表示
                    PopupMenuButton<String>(
                      icon: Icon(Icons.more_vert, color: Colors.grey[500]),
                      color: Colors.grey[800],
                      onSelected: (value) {
                        if (value == 'block') {
                          // ブロック処理
                          firestoreService.toggleBlock(uid);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('$name をブロックしました')),
                          );
                        }
                      },
                      itemBuilder:
                          (BuildContext context) => <PopupMenuEntry<String>>[
                            const PopupMenuItem<String>(
                              value: 'block',
                              child: Text(
                                'このユーザーをブロック',
                                style: TextStyle(color: Colors.white),
                              ),
                            ),
                            const PopupMenuItem<String>(
                              value: 'mute',
                              child: Text(
                                'このユーザーをミュート(未実装)',
                                style: TextStyle(color: Colors.white),
                              ),
                            ),
                          ],
                    ),
                  // ▲▲▲ 追加完了 ▲▲▲
                ],
              ),
              const SizedBox(height: 12),
              Text(
                text,
                style: TextStyle(color: Colors.grey[300], fontSize: 16),
              ),
              const SizedBox(height: 16),

              // アクションボタン
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  // 返信
                  _buildIconLabel(
                    icon: Icons.chat_bubble_outline,
                    count: replyCount,
                    color: Colors.grey[400]!,
                    onTap: () {
                      if (!isDetail) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder:
                                (context) => PostDetailScreen(
                                  postId: postId,
                                  postData: data,
                                ),
                          ),
                        );
                      }
                    },
                  ),

                  // ▼▼▼ リツイートボタン ▼▼▼
                  StreamBuilder<bool>(
                    stream: firestoreService.isPostRetweetedStream(postId),
                    builder: (context, snapshot) {
                      bool isRetweeted = snapshot.data ?? false;
                      return _buildIconLabel(
                        icon:
                            isRetweeted
                                ? Icons.repeat_on
                                : Icons.repeat, // アイコン変化
                        count: repostCount,
                        color:
                            isRetweeted
                                ? Colors.green
                                : Colors.grey[400]!, // 色変化
                        onTap: () => firestoreService.toggleRetweet(postId),
                      );
                    },
                  ),
                  // ▲▲▲ 追加完了 ▲▲▲

                  // いいね
                  StreamBuilder<bool>(
                    stream: firestoreService.isPostLikedStream(postId),
                    builder: (context, snapshot) {
                      bool isLiked = snapshot.data ?? false;
                      return _buildIconLabel(
                        icon: isLiked ? Icons.favorite : Icons.favorite_border,
                        count: likeCount,
                        color: isLiked ? Colors.pink : Colors.grey[400]!,
                        onTap: () => firestoreService.togglePostLike(postId),
                      );
                    },
                  ),

                  // シェア
                  _buildIconLabel(
                    icon: Icons.share,
                    count: 0,
                    color: Colors.grey[400]!,
                    onTap: () {},
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildIconLabel({
    required IconData icon,
    required int count,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Row(
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 4),
          if (count > 0)
            Text('$count', style: TextStyle(color: color, fontSize: 14)),
        ],
      ),
    );
  }
}
