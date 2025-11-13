import 'package:flutter/material.dart';
// 新しいデモページをインポート
import '../setting/setting_screen.dart';
import '../spotify_alignment/spotify_alignment_screen.dart';

class MyDrawer extends StatelessWidget {
  const MyDrawer({super.key});

  @override
  Widget build(BuildContext context) {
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
                  'User_0010',
                  style: TextStyle(color: Colors.white, fontSize: 18),
                ),
              ],
            ),
          ),

          // ▼▼▼ Spotify連携項目を追加 ▼▼▼
          ListTile(
            leading: Icon(
              Icons.link_outlined,
              color: Colors.green[400],
            ), // Spotify風のアイコン
            title: const Text(
              'Spotify連携',
              style: TextStyle(color: Colors.white),
            ),
            onTap: () {
              Navigator.pop(context); // ドロワーを閉じる
              // Spotify連携ページへ遷移
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const SpotifyAlignmentScreen(),
                ),
              );
            },
          ),
          // ▲▲▲ ここまで追加 ▲▲▲

          // ▼▼▼ 設定項目のonTapを修正 ▼▼▼
          ListTile(
            leading: const Icon(Icons.settings_outlined, color: Colors.white),
            title: const Text('設定', style: TextStyle(color: Colors.white)),
            onTap: () {
              Navigator.pop(context); // ドロワーを閉じる
              // 設定ページへ遷移
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SettingScreen()),
              );
            },
          ),

          // ▲▲▲ ここまで修正 ▲▲▲
          ListTile(
            leading: const Icon(Icons.info_outline, color: Colors.white),
            title: const Text('アプリについて', style: TextStyle(color: Colors.white)),
            onTap: () {
              Navigator.pop(context); // ドロワーを閉じる
            },
          ),
          const Divider(color: Colors.grey),
          ListTile(
            leading: Icon(Icons.logout_outlined, color: Colors.grey[600]),
            title: Text('ログアウト', style: TextStyle(color: Colors.grey[600])),
            onTap: () {
              Navigator.pop(context); // ドロワーを閉じる
            },
          ),
        ],
      ),
    );
  }
}
