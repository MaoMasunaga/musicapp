import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../../module/firestore_service.dart'; // FirestoreServiceをインポート
import 'chat_screen.dart'; // ChatScreenをインポート
import 'package:intl/intl.dart'; // 日付フォーマット用
import '../profile/profile_screen.dart'; // プロフィール画面をインポート

class PersonalDmTab extends StatelessWidget {
  final FirestoreService firestoreService;

  const PersonalDmTab({super.key, required this.firestoreService});

  String _formatDate(Timestamp timestamp) {
    return DateFormat('MM/dd HH:mm').format(timestamp.toDate());
  }

  @override
  Widget build(BuildContext context) {
    final String currentUserId = firestoreService.currentUserId ?? '';

    return StreamBuilder<QuerySnapshot>(
      stream: firestoreService.getChatRoomsStream(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        List<QueryDocumentSnapshot> personalDocs = [];
        if (snapshot.hasData) {
          // 1対1 DM (isGroup == false) のものだけを抽出
          personalDocs =
              snapshot.data!.docs.where((doc) {
                var data = doc.data() as Map<String, dynamic>;
                // isGroup が存在しない (古いデータ) か、false の場合
                return data['isGroup'] == null || data['isGroup'] == false;
              }).toList();
        }

        if (personalDocs.isEmpty) {
          return Center(
            child: Text(
              'まだチャットはありません',
              style: TextStyle(color: Colors.grey[500]),
            ),
          );
        }

        return ListView.builder(
          itemCount: personalDocs.length,
          itemBuilder: (context, index) {
            var doc = personalDocs[index];
            var data = doc.data() as Map<String, dynamic>;

            // ▼▼▼ 相手の名前を取得するロジックを修正 ▼▼▼
            List<String> members = List<String>.from(data['members']);
            List<String> memberNames = List<String>.from(data['memberNames']);

            // 自分のUIDに対応するインデックスを取得
            int myIndex = members.indexOf(currentUserId);
            // 相手のインデックス (0なら1, 1なら0)
            int otherIndex = 1 - myIndex;

            // 安全に名前を取得
            String otherUserName =
                (otherIndex >= 0 && otherIndex < memberNames.length)
                    ? memberNames[otherIndex]
                    : '不明な相手';
            
            // 相手のUIDを取得
            String otherUserId = (otherIndex >= 0 && otherIndex < members.length)
                ? members[otherIndex]
                : '';
            // ▲▲▲ 修正完了 ▲▲▲

            return StreamBuilder<DocumentSnapshot>(
              stream: firestoreService.getUserStream(otherUserId),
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
                          builder: (context) => ProfileScreen(userId: otherUserId),
                        ),
                      );
                    },
                    child: CircleAvatar(
                      backgroundImage: iconUrl.isNotEmpty ? NetworkImage(iconUrl) : null,
                      child: iconUrl.isEmpty ? const Icon(Icons.person_outline) : null,
                    ),
                  ),
                  title: Text(
                    otherUserName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  subtitle: Text(
                    data['lastMessage'] ?? '',
                    style: TextStyle(color: Colors.grey[400]),
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: Text(
                    data['lastMessageAt'] != null
                        ? _formatDate(data['lastMessageAt'])
                        : '',
                    style: TextStyle(color: Colors.grey[500], fontSize: 12),
                  ),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder:
                            (context) => ChatScreen(
                              chatRoomId: doc.id,
                              receiverName: otherUserName,
                            ),
                      ),
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }
}
