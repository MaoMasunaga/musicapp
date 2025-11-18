import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../module/firestore_service.dart';
import '../setting/setting_screen.dart';
// import '../spotify_alignment/spotify_alignment_screen.dart'; // (Spotifyは一旦除外)

class MyDrawer extends StatefulWidget {
  const MyDrawer({super.key});

  @override
  State<MyDrawer> createState() => _MyDrawerState();
}

class _MyDrawerState extends State<MyDrawer> {
  // サービスは State 内でインスタンス化
  final FirestoreService _firestoreService = FirestoreService();

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: const Color(0xFF29282D),
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          // ▼▼▼ 修正: DrawerHeader を StreamBuilder でラップ ▼▼▼
          StreamBuilder<DocumentSnapshot>(
            stream: _firestoreService.getCurrentUserStream(),
            builder: (context, snapshot) {
              String displayName = "読み込み中...";
              String username = "@loading...";

              if (snapshot.hasData && snapshot.data!.exists) {
                // データが存在する場合
                var data = snapshot.data!.data() as Map<String, dynamic>;
                displayName = data['displayName'] ?? '（名前未設定）';
                username = data['username'] ?? '（ID未設定）';
              } else if (snapshot.hasError) {
                // エラーの場合
                displayName = "エラー";
                username = "@error";
              } else if (!snapshot.hasData) {
                // データが (ログアウトなどで) ない場合
                displayName = "ゲスト";
                username = "@guest";
              }

              return DrawerHeader(
                decoration: BoxDecoration(color: Colors.grey[850]),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    const Icon(
                      Icons.account_circle,
                      size: 60,
                      color: Colors.white,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      displayName, // データベースから取得した表示名
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      username, // データベースから取得した@ID
                      style: TextStyle(color: Colors.grey[400], fontSize: 14),
                    ),
                  ],
                ),
              );
            },
          ),
          // ▲▲▲ 修正完了 ▲▲▲

          // (Spotify連携は一旦コメントアウト)
          // ListTile(
          //   leading: Icon(Icons.link_outlined, color: Colors.green[400]),
          //   title: const Text('Spotify連携', style: TextStyle(color: Colors.white)),
          //   onTap: () {
          //     Navigator.pop(context);
          //     Navigator.push(
          //       context,
          //       MaterialPageRoute(builder: (context) => const SpotifyAlignmentScreen()),
          //     );
          //   },
          // ),
          ListTile(
            leading: const Icon(Icons.settings_outlined, color: Colors.white),
            title: const Text('設定', style: TextStyle(color: Colors.white)),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SettingScreen()),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.info_outline, color: Colors.white),
            title: const Text('アプリについて', style: TextStyle(color: Colors.white)),
            onTap: () {
              Navigator.pop(context);
            },
          ),
          const Divider(color: Colors.grey),

          // ログアウト処理
          ListTile(
            leading: Icon(Icons.logout_outlined, color: Colors.grey[600]),
            title: Text('ログアウト', style: TextStyle(color: Colors.grey[600])),
            onTap: () async {
              Navigator.pop(context); // 最初にドロワーを閉じる
              await _firestoreService.signOut();
              // AuthGateが自動でログイン画面に遷移させる
            },
          ),
        ],
      ),
    );
  }
}
