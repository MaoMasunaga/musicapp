import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../../module/firestore_service.dart';
import 'goods_requests_screen.dart';

class GoodsDetailScreen extends StatelessWidget {
  final DocumentSnapshot goodsDoc;

  const GoodsDetailScreen({super.key, required this.goodsDoc});

  @override
  Widget build(BuildContext context) {
    final data = goodsDoc.data() as Map<String, dynamic>;
    final FirestoreService _firestoreService = FirestoreService();
    final String postId = goodsDoc.id;
    final String? currentUserId = _firestoreService.currentUserId;

    return Scaffold(
      backgroundColor: const Color(0xFF29282D),
      appBar: AppBar(
        title: const Text('取引の詳細'),
        backgroundColor: const Color(0xFF29282D),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 画像
            if ((data['imageUrl'] ?? '').toString().isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  data['imageUrl'],
                  width: double.infinity,
                  height: 220,
                  fit: BoxFit.cover,
                ),
              )
            else
              Container(
                width: double.infinity,
                height: 220,
                decoration: BoxDecoration(
                  color: Colors.grey[800],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Text('画像なし', style: TextStyle(color: Colors.grey[400])),
                ),
              ),

            const SizedBox(height: 16),

            Text(
              '【譲】 ${data['giveItemName'] ?? ''} (${data['giveItemType'] ?? ''})',
              style: const TextStyle(
                color: Colors.orangeAccent,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '【求】 ${data['getItemName'] ?? ''} (${data['getItemType'] ?? ''})',
              style: const TextStyle(
                color: Colors.cyanAccent,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),

            const Divider(height: 28, color: Colors.grey),

            Text(
              '会場: ${data['venueName'] ?? ''}',
              style: TextStyle(color: Colors.grey[300]),
            ),
            const SizedBox(height: 8),
            Text(
              '投稿者: ${data['creatorUsername'] ?? 'N/A'}',
              style: TextStyle(color: Colors.grey[300]),
            ),

            const SizedBox(height: 16),

            // マッチング希望者数の表示 (ストリーム)
            StreamBuilder<QuerySnapshot>(
              stream: _firestoreService.getGoodsMatchRequestsStream(postId),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return Text('マッチング希望: 読み込み中...', style: TextStyle(color: Colors.grey[300]));
                }
                final count = snapshot.data!.docs.length;

                // 自分が既に希望しているかチェック
                final bool hasRequested = currentUserId != null && snapshot.data!.docs.any((d) => d.id == currentUserId);
                final bool isCreator = currentUserId != null && currentUserId == (data['creatorUid'] ?? '');

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('マッチング希望: $count 人', style: TextStyle(color: Colors.grey[300], fontSize: 16)),
                        if (isCreator)
                          ElevatedButton(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => GoodsRequestsScreen(postId: postId),
                                ),
                              );
                            },
                            style: ElevatedButton.styleFrom(backgroundColor: Colors.grey[700]),
                            child: const Text('希望者一覧', style: TextStyle(color: Colors.white)),
                          )
                        else if (hasRequested)
                          ElevatedButton(
                            onPressed: null,
                            style: ElevatedButton.styleFrom(backgroundColor: Colors.grey[700]),
                            child: const Text('マッチング希望済み', style: TextStyle(color: Colors.white)),
                          )
                        else
                          ElevatedButton(
                            onPressed: () async {
                              String res = await _firestoreService.requestGoodsMatch(postId);
                              if (res == 'success') {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('マッチング希望を送信しました'), backgroundColor: Colors.blueAccent),
                                );
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('エラー: $res'), backgroundColor: Colors.red),
                                );
                              }
                            },
                            style: ElevatedButton.styleFrom(backgroundColor: Colors.blueAccent),
                            child: const Text('マッチング希望', style: TextStyle(color: Colors.white)),
                          ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
