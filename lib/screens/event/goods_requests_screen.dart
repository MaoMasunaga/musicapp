import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../../module/firestore_service.dart'; // FirestoreServiceをインポート
import '../message/chat_screen.dart'; // (新規) ChatScreenをインポート

class GoodsRequestsScreen extends StatefulWidget {
  final String postId;

  const GoodsRequestsScreen({super.key, required this.postId});

  @override
  State<GoodsRequestsScreen> createState() => _GoodsRequestsScreenState();
}

class _GoodsRequestsScreenState extends State<GoodsRequestsScreen> {
  final FirestoreService _firestoreService = FirestoreService();

  Future<void> _approveRequest(
    String requesterUid,
    String requesterName,
  ) async {
    // 承認処理を実行
    String result = await _firestoreService.approveGoodsMatch(
      widget.postId,
      requesterUid,
    );

    if (mounted) {
      if (!result.startsWith("error:")) {
        // 成功した場合、result には chatRoomId が入っている
        String chatRoomId = result;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('マッチングが成立しました！ DMに移動します。'),
            backgroundColor: Colors.green,
          ),
        );

        // 1. まず一覧画面（Hub）に戻る
        Navigator.pop(context);

        // 2. 次にDM画面（ChatScreen）に遷移
        Navigator.push(
          context,
          MaterialPageRoute(
            builder:
                (context) => ChatScreen(
                  chatRoomId: chatRoomId,
                  receiverName: requesterName, // 相手の名前を渡す
                ),
          ),
        );
      } else {
        // 失敗した場合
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
        title: const Text('マッチング希望者'),
        backgroundColor: const Color(0xFF29282D),
        elevation: 0,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _firestoreService.getGoodsMatchRequestsStream(widget.postId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Center(
              child: Text(
                'マッチング希望者はまだいません',
                style: TextStyle(color: Colors.grey[500]),
              ),
            );
          }

          return ListView.builder(
            itemCount: snapshot.data!.docs.length,
            itemBuilder: (context, index) {
              var doc = snapshot.data!.docs[index];
              var data = doc.data() as Map<String, dynamic>;
              String requesterUsername = data['requesterUsername'] ?? '不明';
              String requesterUid = doc.id; // 希望者のUID

              return ListTile(
                leading: Icon(Icons.person_outline, color: Colors.grey[400]),
                title: Text(
                  requesterUsername,
                  style: const TextStyle(color: Colors.white),
                ),
                trailing: ElevatedButton(
                  onPressed: () {
                    // 承認処理 (名前も渡す)
                    _approveRequest(requesterUid, requesterUsername);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blueAccent,
                  ),
                  child: const Text(
                    '承認する',
                    style: TextStyle(color: Colors.white),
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
