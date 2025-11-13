import 'package:flutter/material.dart';

class SpotifyAlignmentScreen extends StatelessWidget {
  const SpotifyAlignmentScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF29282D), // テーマの背景色
      appBar: AppBar(
        title: const Text('Spotify 連携'),
        backgroundColor: const Color(0xFF29282D),
        elevation: 0, // 影を消す
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Spotifyロゴの代わりに音楽とリンクのアイコンを使用
            Icon(Icons.link_outlined, size: 80, color: Colors.green[400]),
            const SizedBox(height: 16),
            Text(
              'Spotify 連携ページ',
              style: TextStyle(color: Colors.grey[500], fontSize: 22),
            ),
            const SizedBox(height: 8),
            Text(
              'Spotifyアカウントとの連携設定がここに表示されます',
              style: TextStyle(color: Colors.grey[600]),
            ),
          ],
        ),
      ),
    );
  }
}
