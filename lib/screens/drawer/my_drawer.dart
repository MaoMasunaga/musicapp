import 'package:flutter/material.dart';

// importパスを相対パスに変更
import '../../module/firestore_service.dart';
import '../setting/setting_screen.dart';
// import '../spotify_alignment/spotify_alignment_screen.dart'; // Spotifyを削除したためコメントアウト

class MyDrawer extends StatelessWidget {
  const MyDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    // サービスをインスタンス化
    final FirestoreService _firestoreService = FirestoreService();

    return Drawer(
      backgroundColor: const Color(0xFF29282D),
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: BoxDecoration(color: Colors.grey[850]),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.account_circle, size: 60, color: Colors.white),
                SizedBox(height: 10),
                Text(
                  'User_0010', // ユーザー名
                  style: TextStyle(color: Colors.white, fontSize: 18),
                ),
              ],
            ),
          ),
          // ListTile( // Spotifyを削除したためコメントアウト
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
