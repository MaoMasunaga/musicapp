import 'package:flutter/material.dart';

class SettingScreen extends StatelessWidget {
  const SettingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF29282D), // テーマの背景色
      appBar: AppBar(
        title: const Text('設定'),
        backgroundColor: const Color(0xFF29282D),
        elevation: 0, // 影を消す
      ),
      // 1. 以前のCenterウィジェットの代わりにListViewを使用
      body: ListView(
        children: [
          // 2. 各項目をListTileで作成
          _buildSettingItem(
            context: context,
            title: 'アカウント管理',
            icon: Icons.account_circle_outlined,
          ),
          _buildSettingItem(
            context: context,
            title: 'プロフィール設定',
            icon: Icons.person_outline,
          ),
          _buildSettingItem(
            context: context,
            title: 'プライバシーとセキュリティ',
            icon: Icons.security_outlined,
          ),
          _buildSettingItem(
            context: context,
            title: '通知設定',
            icon: Icons.notifications_outlined,
          ),
          _buildSettingItem(
            context: context,
            title: 'アプリの表示',
            icon: Icons.palette_outlined, // 'palette' (パレット) アイコン
          ),
          _buildSettingItem(
            context: context,
            title: 'サポート・情報',
            icon: Icons.help_outline_outlined, // 'help' アイコン
          ),
        ],
      ),
    );
  }

  // 3. 設定項目（ListTile）を作成するヘルパーメソッド
  Widget _buildSettingItem({
    required BuildContext context,
    required String title,
    required IconData icon,
  }) {
    return ListTile(
      leading: Icon(icon, color: Colors.grey[400]), // 左側のアイコン
      title: Text(
        title,
        style: const TextStyle(color: Colors.white, fontSize: 16), // テキスト
      ),
      trailing: Icon(Icons.chevron_right, color: Colors.grey[600]), // 右側の矢印
      onTap: () {
        // 4. タップされたら、デモとしてスナックバーを表示
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('$title が選択されました'),
            backgroundColor: Colors.grey[800],
            duration: const Duration(seconds: 1),
          ),
        );
        // 今後、ここに各機能の専用ページへの遷移処理 (Navigator.push) を追加します
      },
    );
  }
}
