import 'package:flutter/material.dart';
// 作成したタブファイルをインポート
import 'personal_dm_tab.dart';
import 'group_dm_tab.dart';

class MessageScreen extends StatelessWidget {
  const MessageScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // 1. DefaultTabControllerでラップする
    return DefaultTabController(
      length: 2, // タブの数 (個人DM, グループDM)
      child: Scaffold(
        backgroundColor: const Color(0xFF29282D),
        appBar: AppBar(
          title: const Text('メッセージ'),
          backgroundColor: const Color(0xFF29282D),
          elevation: 0,
          // 2. AppBarの 'bottom' に TabBar を設置
          bottom: TabBar(
            tabs: const [
              Tab(text: '個人DM'), // タブ1
              Tab(text: 'グループDM'), // タブ2
            ],
            // タブのインジケーター（下線）の色
            indicatorColor: Colors.orangeAccent,
            // タブのテキスト色
            labelColor: Colors.white,
            unselectedLabelColor: Colors.grey[500],
          ),
        ),
        // 3. body に TabBarView を設置
        body: const TabBarView(
          children: [
            // 1番目のタブ (個人DM) の中身
            PersonalDmTab(),
            // 2番目のタブ (グループDM) の中身
            GroupDmTab(),
          ],
        ),
      ),
    );
  }
}
