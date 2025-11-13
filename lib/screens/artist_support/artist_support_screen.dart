import 'package:flutter/material.dart';

class ArtistSupportScreen extends StatelessWidget {
  const ArtistSupportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // アーティスト支援機能のアイコンとして 'campaign' (メガホン) を使用
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.campaign_outlined, size: 80, color: Colors.grey[700]),
          const SizedBox(height: 16),
          Text(
            'アーティスト支援',
            style: TextStyle(color: Colors.grey[500], fontSize: 22),
          ),
          const SizedBox(height: 8),
          Text(
            'アーティストのサポート機能がここに表示されます',
            style: TextStyle(color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }
}
