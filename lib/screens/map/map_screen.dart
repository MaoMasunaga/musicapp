import 'package:flutter/material.dart';

class MapScreen extends StatelessWidget {
  const MapScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // 1. Scaffoldを追加し、AppBarを設置
    return Scaffold(
      backgroundColor: const Color(0xFF29282D), // テーマの背景色
      appBar: AppBar(
        // Mapページには専用のAppBarがあった方が自然なため、
        // main.dartのAppBarとは別にタイトルを表示
        title: const Text('マップ'),
        backgroundColor: const Color(0xFF29282D),
        elevation: 0,
        // main.dartのAppBarと競合するため、ここではleading(戻るボタン)は非表示
        automaticallyImplyLeading: false,
      ),
      // 2. 以前のCenterウィジェットの代わりにColumnを使用
      body: Column(
        children: [
          // 3. マップのプレースホルダー
          Container(
            height: MediaQuery.of(context).size.height * 0.5, // 画面の半分をマップエリアに
            color: Colors.grey[800], // マップのダミー背景色
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.map_outlined, size: 80, color: Colors.grey[600]),
                  const SizedBox(height: 16),
                  Text(
                    'マップがここに表示されます',
                    style: TextStyle(color: Colors.grey[500]),
                  ),
                ],
              ),
            ),
          ),

          // 4. マップ機能のリスト
          Expanded(
            child: ListView(
              children: [
                _buildMapFeatureItem(
                  context: context,
                  title: '会場周辺情報',
                  icon: Icons.info_outline,
                ),
                _buildMapFeatureItem(
                  context: context,
                  title: 'チェックイン設定',
                  icon: Icons.check_circle_outline,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // 5. 機能項目（ListTile）を作成するヘルパーメソッド
  Widget _buildMapFeatureItem({
    required BuildContext context,
    required String title,
    required IconData icon,
  }) {
    return ListTile(
      leading: Icon(icon, color: Colors.grey[400]),
      title: Text(
        title,
        style: const TextStyle(color: Colors.white, fontSize: 16),
      ),
      trailing: Icon(Icons.chevron_right, color: Colors.grey[600]),
      onTap: () {
        // 6. タップされたら、デモとしてスナックバーを表示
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
