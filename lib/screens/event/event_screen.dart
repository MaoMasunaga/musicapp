import 'package:flutter/material.dart';
import 'schedule_hub_screen.dart'; // 参加予定ハブ画面
import 'setlist_hub_screen.dart'; // セットリストハブ画面
import 'goods_market_hub_screen.dart'; // (新規) グッズ交換ハブ画面

class EventScreen extends StatelessWidget {
  const EventScreen({super.key});

  // 機能タイルのデータ
  final List<Map<String, dynamic>> eventFeatures = const [
    {
      'id': 'live_info',
      'title': 'ライブイベント情報',
      'icon': Icons.music_note_outlined,
    },
    // ▼▼▼ IDを変更 ▼▼▼
    {
      'id': 'goods_market_hub',
      'title': 'グッズ交換マーケット',
      'icon': Icons.swap_horiz_outlined,
    },
    {'id': 'setlist_hub', 'title': 'セットリスト共有', 'icon': Icons.list_alt_outlined},
    // ▲▲▲ 変更完了 ▲▲▲
    {
      'id': 'find_companion',
      'title': '同行募集掲示板',
      'icon': Icons.group_add_outlined,
    },
    {
      'id': 'live_report',
      'title': 'ライブ体験記',
      'icon': Icons.rate_review_outlined,
    },
    {
      'id': 'photo_album',
      'title': 'フォトアルバム',
      'icon': Icons.photo_album_outlined,
    },
    {
      'id': 'register_schedule',
      'title': '参加予定登録',
      'icon': Icons.event_available_outlined,
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: GridView.builder(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 16.0,
          mainAxisSpacing: 16.0,
          childAspectRatio: 1.1,
        ),
        itemCount: eventFeatures.length,
        itemBuilder: (context, index) {
          final feature = eventFeatures[index];
          return _buildEventTile(
            context: context,
            id: feature['id'],
            title: feature['title'],
            icon: feature['icon'],
          );
        },
      ),
    );
  }

  // イベント機能のタイル
  Widget _buildEventTile({
    required BuildContext context,
    required String id,
    required String title,
    required IconData icon,
  }) {
    return InkWell(
      onTap: () {
        // IDに応じて遷移先を振り分ける
        if (id == 'register_schedule') {
          // 「参加予定登録」タイル
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const ScheduleHubScreen()),
          );
        } else if (id == 'setlist_hub') {
          // 「セットリスト共有」タイル
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const SetlistHubScreen()),
          );
        } else if (id == 'goods_market_hub') {
          // ▼▼▼ 遷移先を追加 ▼▼▼
          // 「グッズ交換」タイル
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const GoodsMarketHubScreen(),
            ),
          );
          // ▲▲▲ 追加完了 ▲▲▲
        } else {
          // 他
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('$title が選択されました（未実装）'),
              backgroundColor: Colors.grey[800],
              duration: const Duration(seconds: 1),
            ),
          );
        }
      },
      borderRadius: BorderRadius.circular(12.0),
      child: Card(
        color: const Color(0xFF333333),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12.0),
        ),
        elevation: 0,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Icon(icon, size: 40, color: Colors.grey[400]),
              const SizedBox(height: 12),
              Text(
                title,
                textAlign: TextAlign.center,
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
