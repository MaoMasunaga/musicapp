// ▼▼▼ ここの import ブロックを修正しました ▼▼▼
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart'; // 日付のフォーマットに使用
import '../../module/firestore_service.dart'; // 相対パスに変更
import 'register_schedule_screen.dart'; // 登録フォーム画面
// ▲▲▲ 修正完了 ▲▲▲

class ScheduleHubScreen extends StatefulWidget {
  const ScheduleHubScreen({super.key});

  @override
  State<ScheduleHubScreen> createState() => _ScheduleHubScreenState();
}

class _ScheduleHubScreenState extends State<ScheduleHubScreen> {
  final FirestoreService _firestoreService = FirestoreService();

  // 日付を「yyyy/MM/dd」形式に変換するヘルパー
  String _formatDate(Timestamp timestamp) {
    return DateFormat('yyyy/MM/dd').format(timestamp.toDate());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF29282D),
      appBar: AppBar(
        title: const Text('参加予定ライブ'),
        backgroundColor: const Color(0xFF29282D),
        elevation: 0,
      ),
      // フローティングアクションボタン（新規登録ボタン）
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          // 登録フォーム画面に遷移
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const RegisterScheduleScreen(),
            ),
          );
        },
        backgroundColor: Colors.orangeAccent,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: StreamBuilder<QuerySnapshot>(
        // 1. FirestoreService のメソッドを呼び出してデータを監視
        stream: _firestoreService.getScheduledLivesStream(),
        builder: (context, snapshot) {
          // 2. 読み込み中
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          // 3. データがない（または未登録）場合
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Center(
              child: Text(
                '登録されたライブはありません',
                style: TextStyle(color: Colors.grey[500]),
              ),
            );
          }
          // 4. データがある場合
          return ListView.builder(
            itemCount: snapshot.data!.docs.length,
            itemBuilder: (context, index) {
              // ドキュメントデータを取得
              var doc = snapshot.data!.docs[index];
              var data = doc.data() as Map<String, dynamic>;

              // データをListTileで表示
              return ListTile(
                title: Text(
                  data['eventName'] ?? '（公演名未設定）',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                subtitle: Text(
                  "${_formatDate(data['eventDate'])} - ${data['artistName'] ?? 'N/A'}",
                  style: TextStyle(color: Colors.grey[400]),
                ),
                trailing: IconButton(
                  icon: Icon(Icons.delete_outline, color: Colors.grey[600]),
                  onPressed: () {
                    // 削除確認ダイアログ
                    showDialog(
                      context: context,
                      builder:
                          (dialogContext) => AlertDialog(
                            title: const Text('削除の確認'),
                            content: Text('「${data['eventName']}」を削除しますか？'),
                            actions: [
                              TextButton(
                                child: const Text('キャンセル'),
                                onPressed: () => Navigator.pop(dialogContext),
                              ),
                              TextButton(
                                child: const Text(
                                  '削除',
                                  style: TextStyle(color: Colors.red),
                                ),
                                onPressed: () {
                                  _firestoreService.deleteScheduledLive(doc.id);
                                  Navigator.pop(dialogContext);
                                },
                              ),
                            ],
                          ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}
