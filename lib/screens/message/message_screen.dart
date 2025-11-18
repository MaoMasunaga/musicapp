import 'package:flutter/material.dart';
import '../../module/firestore_service.dart';

// 作成したタブファイルをインポート
import 'personal_dm_tab.dart';
import 'group_dm_tab.dart';

class MessageScreen extends StatefulWidget {
  const MessageScreen({super.key});

  @override
  State<MessageScreen> createState() => _MessageScreenState();
}

class _MessageScreenState extends State<MessageScreen> {
  // FirestoreServiceのインスタンスを作成
  final FirestoreService _firestoreService = FirestoreService();

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2, // タブの数 (個人DM, グループDM)
      child: Scaffold(
        backgroundColor: const Color(0xFF29282D),
        appBar: AppBar(
          title: const Text('メッセージ'),
          backgroundColor: const Color(0xFF29282D),
          elevation: 0,
          bottom: TabBar(
            tabs: const [
              Tab(text: '個人DM'), // タブ1
              Tab(text: 'グループDM'), // タブ2
            ],
            indicatorColor: Colors.orangeAccent,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.grey[500],
          ),
        ),
        body: TabBarView(
          children: [
            // 1番目のタブ (個人DM) にサービスを渡す
            PersonalDmTab(firestoreService: _firestoreService),

            // 2番目のタブ (グループDM) にサービスを渡す
            GroupDmTab(firestoreService: _firestoreService),
          ],
        ),
      ),
    );
  }
}
