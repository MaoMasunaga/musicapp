import 'package:flutter/material.dart';

class EventScreen extends StatelessWidget {
  const EventScreen({super.key});

  // 1. 機能タイルのデータリストを修正
  final List<Map<String, dynamic>> eventFeatures = const [
    {'title': 'ライブイベント情報', 'icon': Icons.music_note_outlined},
    {'title': 'グッズ交換マーケット', 'icon': Icons.swap_horiz_outlined},
    {'title': 'セットリスト共有', 'icon': Icons.list_alt_outlined},
    {'title': '同行募集掲示板', 'icon': Icons.group_add_outlined},
    {'title': 'ライブ体験記', 'icon': Icons.rate_review_outlined},
    // ▼▼▼ ここに「フォトアルバム」を追加 ▼▼▼
    {'title': 'フォトアルバム', 'icon': Icons.photo_album_outlined},
    // ▲▲▲ 追加完了 ▲▲▲
    {'title': '参加予定登録', 'icon': Icons.event_available_outlined},
  ];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0), // グリッド全体に余白
      child: GridView.builder(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2, // 横に2つのタイルを並べる
          crossAxisSpacing: 16.0, // タイル間の横方向のスペース
          mainAxisSpacing: 16.0, // タイル間の縦方向のスペース
          childAspectRatio: 1.1, // タイルの縦横比
        ),
        // 2. itemCountはリストの長さを自動で反映するため変更不要
        itemCount: eventFeatures.length, 
        itemBuilder: (context, index) {
          final feature = eventFeatures[index];
          return _buildEventTile(
            context: context,
            title: feature['title'],
            icon: feature['icon'],
          );
        },
      ),
    );
  }

  // イベント機能のタイル（ボタン）を作成するヘルパーメソッド
  Widget _buildEventTile({
    required BuildContext context,
    required String title,
    required IconData icon,
  }) {
    return InkWell( 
      onTap: () {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('$title が選択されました'),
            backgroundColor: Colors.grey[800],
            duration: const Duration(seconds: 1),
          ),
        );
      },
      borderRadius: BorderRadius.circular(12.0),
      child: Card(
        color: const Color(0xFF333333), // カードの色
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12.0), // カードの角丸
        ),
        elevation: 0,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center, // アイコンとテキストを中央に
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Icon(icon, size: 40, color: Colors.grey[400]), // 機能アイコン
              const SizedBox(height: 12),
              Text(
                title,
                textAlign: TextAlign.center, // テキストも中央揃え
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}