// このファイルの中身すべてを置き換えてください

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../../module/firestore_service.dart'; // FirestoreServiceをインポート
import 'package:intl/intl.dart';
import 'chat_screen.dart'; // ChatScreenをインポート
import 'create_group_screen.dart'; // グループ作成画面をインポート

class GroupDmTab extends StatelessWidget {
  final FirestoreService firestoreService;

  const GroupDmTab({super.key, required this.firestoreService});

  // 日付をフォーマットするヘルパー
  String _formatDate(Timestamp timestamp) {
    return DateFormat('MM/dd HH:mm').format(timestamp.toDate());
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      // 1. 自分のチャットルーム一覧を取得 (個人DMと同じ)
      stream: firestoreService.getChatRoomsStream(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        List<QueryDocumentSnapshot> groupDocs = [];
        if (snapshot.hasData) {
          // 2. 取得したリストから isGroup == true のものだけを抽出
          groupDocs =
              snapshot.data!.docs
                  .where(
                    (doc) =>
                        (doc.data() as Map<String, dynamic>)['isGroup'] == true,
                  )
                  .toList();
        }

        return Column(
          children: [
            // 3. グループを作成 項目
            ListTile(
              leading: Icon(Icons.group_add_outlined, color: Colors.grey[400]),
              title: Text(
                '新しいグループを作成',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              onTap: () {
                // グループ作成画面への遷移処理
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const CreateGroupScreen(),
                  ),
                );
              },
            ),
            const Divider(color: Colors.grey),

            // 4. グループDM一覧
            if (groupDocs.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 50.0),
                child: Center(
                  child: Text(
                    'グループチャットはありません',
                    style: TextStyle(color: Colors.grey[500]),
                  ),
                ),
              )
            else
              Expanded(
                child: ListView.builder(
                  itemCount: groupDocs.length,
                  itemBuilder: (context, index) {
                    var doc = groupDocs[index];
                    var data = doc.data() as Map<String, dynamic>;

                    return ListTile(
                      leading: const CircleAvatar(
                        child: Icon(Icons.groups_outlined),
                      ),
                      title: Text(
                        data['groupName'] ?? '（グループ名なし）',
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
                        // タップでチャット画面に遷移
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder:
                                (context) => ChatScreen(
                                  chatRoomId: doc.id,
                                  receiverName: data['groupName'] ?? 'グループ',
                                ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
          ],
        );
      },
    );
  }
}
