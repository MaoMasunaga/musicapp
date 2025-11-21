import 'package:flutter/material.dart';
import 'schedule_hub_screen.dart';
import 'setlist_hub_screen.dart';
import 'goods_market_hub_screen.dart';
import 'companion_hub_screen.dart'; // 追加
import 'live_report_hub_screen.dart'; // 追加
import 'photo_album_hub_screen.dart'; // 追加

class EventScreen extends StatelessWidget {
  const EventScreen({super.key});

  final List<Map<String, dynamic>> eventFeatures = const [
    // ライブイベント情報はまだ未実装なのでそのまま
    {
      'id': 'live_info',
      'title': 'ライブイベント情報',
      'icon': Icons.music_note_outlined,
    },
    {
      'id': 'goods_market_hub',
      'title': 'グッズ交換マーケット',
      'icon': Icons.swap_horiz_outlined,
    },
    {'id': 'setlist_hub', 'title': 'セットリスト共有', 'icon': Icons.list_alt_outlined},
    // ▼▼▼ 新機能のID ▼▼▼
    {
      'id': 'companion_hub',
      'title': '同行募集掲示板',
      'icon': Icons.group_add_outlined,
    },
    {
      'id': 'live_report_hub',
      'title': 'ライブ体験記',
      'icon': Icons.rate_review_outlined,
    },
    {
      'id': 'photo_album_hub',
      'title': 'フォトアルバム',
      'icon': Icons.photo_album_outlined,
    },
    // ▲▲▲ ---------------- ▲▲▲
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

  Widget _buildEventTile({
    required BuildContext context,
    required String id,
    required String title,
    required IconData icon,
  }) {
    return InkWell(
      onTap: () {
        if (id == 'register_schedule') {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const ScheduleHubScreen()),
          );
        } else if (id == 'setlist_hub') {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const SetlistHubScreen()),
          );
        } else if (id == 'goods_market_hub') {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const GoodsMarketHubScreen(),
            ),
          );
        }
        // ▼▼▼ 新機能への遷移 ▼▼▼
        else if (id == 'companion_hub') {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const CompanionHubScreen()),
          );
        } else if (id == 'live_report_hub') {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const LiveReportHubScreen(),
            ),
          );
        } else if (id == 'photo_album_hub') {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const PhotoAlbumHubScreen(),
            ),
          );
        }
        // ▲▲▲ ---------------- ▲▲▲
        else {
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
