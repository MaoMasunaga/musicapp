import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../../module/firestore_service.dart'; // 相対パスに変更
import 'create_goods_post_screen.dart'; // 登録フォーム画面
import 'goods_requests_screen.dart'; // 希望者一覧画面
import 'goods_detail_screen.dart'; // 詳細画面

class GoodsMarketHubScreen extends StatefulWidget {
  const GoodsMarketHubScreen({super.key});

  @override
  State<GoodsMarketHubScreen> createState() => _GoodsMarketHubScreenState();
}

class _GoodsMarketHubScreenState extends State<GoodsMarketHubScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final TextEditingController _searchController = TextEditingController();

  String _searchTerm = "";
  // ▼▼▼ 状態を管理する変数を追加 ▼▼▼
  bool _showMyPosts = false;
  // ▲▲▲ 追加完了 ▲▲▲

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() {
        _searchTerm = _searchController.text.trim();
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// マッチング希望ボタンが押された時の処理
  Future<void> _requestMatch(String postId) async {
    String result = await _firestoreService.requestGoodsMatch(postId);
    if (mounted) {
      if (result == "success") {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('マッチング希望を送信しました'),
            backgroundColor: Colors.blueAccent,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('エラー: $result'), backgroundColor: Colors.red),
        );
      }
    }
  }

  /// 削除処理
  void _deletePost(String docId, String itemName) {
    showDialog(
      context: context,
      builder:
          (dialogContext) => AlertDialog(
            title: const Text('削除の確認'),
            content: Text('「$itemName」の投稿を削除しますか？'),
            actions: [
              TextButton(
                child: const Text('キャンセル'),
                onPressed: () => Navigator.pop(dialogContext),
              ),
              TextButton(
                child: const Text('削除', style: TextStyle(color: Colors.red)),
                onPressed: () async {
                  Navigator.pop(dialogContext);
                  await _firestoreService.deleteGoodsPost(docId);
                },
              ),
            ],
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final String? currentUserId = _firestoreService.currentUserId;

    return Scaffold(
      backgroundColor: const Color(0xFF29282D),
      appBar: AppBar(
        title: const Text('グッズ交換マーケット'),
        backgroundColor: const Color(0xFF29282D),
        elevation: 0,
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const CreateGoodsPostScreen(),
            ),
          );
        },
        backgroundColor: Colors.orangeAccent,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: Column(
        children: [
          // 1. 会場検索バー
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: TextField(
              controller: _searchController,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: '会場名で検索...',
                hintStyle: TextStyle(color: Colors.grey[500]),
                prefixIcon: Icon(
                  Icons.location_on_outlined,
                  color: Colors.grey[500],
                ),
                filled: true,
                fillColor: Colors.grey[850],
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(25.0),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
              ),
            ),
          ),

          // 2. ▼▼▼ 「自分の投稿」切り替えボタン ▼▼▼
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 8.0,
            ),
            child: ToggleButtons(
              isSelected: [!_showMyPosts, _showMyPosts],
              onPressed: (index) {
                setState(() {
                  _showMyPosts = (index == 1);
                });
              },
              borderRadius: BorderRadius.circular(20),
              selectedColor: Colors.black,
              color: Colors.white,
              fillColor: Colors.orangeAccent,
              borderColor: Colors.grey[700],
              selectedBorderColor: Colors.orangeAccent,
              constraints: BoxConstraints(
                minWidth: (MediaQuery.of(context).size.width - 36) / 2,
                minHeight: 40,
              ),
              children: const [Text('会場で検索'), Text('自分の投稿')],
            ),
          ),
          // ▲▲▲ 追加完了 ▲▲▲

          // 3. 投稿一覧
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              // ▼▼▼ ストリームを動的に切り替え ▼▼▼
              stream:
                  _showMyPosts
                      ? _firestoreService.getMyGoodsPostsStream()
                      : _firestoreService.getGoodsPostsStream(_searchTerm),
              // ▲▲▲ 修正完了 ▲▲▲
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                String message = 'エラーが発生しました';
                if (_showMyPosts) {
                  message = '自分の投稿はまだありません';
                } else if (_searchTerm.isEmpty) {
                  message = '会場名で検索してください';
                } else {
                  message = '投稿が見つかりません';
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return Center(
                    child: Text(
                      message,
                      style: TextStyle(color: Colors.grey[500]),
                    ),
                  );
                }

                return ListView.builder(
                  itemCount: snapshot.data!.docs.length,
                  itemBuilder: (context, index) {
                    var doc = snapshot.data!.docs[index];
                    var data = doc.data() as Map<String, dynamic>;

                    bool isFulfilled = (data['status'] == 'fulfilled');
                    bool isMyPost =
                        (currentUserId != null &&
                            data['creatorUid'] == currentUserId);

                    return Opacity(
                      opacity: isFulfilled ? 0.5 : 1.0,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => GoodsDetailScreen(goodsDoc: doc),
                            ),
                          );
                        },
                        child: Card(
                          color: const Color(0xFF333333),
                          margin: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 0,
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // 成立済みバッジ
                                if (isFulfilled)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.grey[700],
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      '成立',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                if (isFulfilled) const SizedBox(height: 8),

                                Text(
                                  '【譲】${data['giveItemName']} (${data['giveItemType']})',
                                  style: const TextStyle(
                                    color: Colors.orangeAccent,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  '【求】${data['getItemName']} (${data['getItemType']})',
                                  style: const TextStyle(
                                    color: Colors.cyanAccent,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                const Divider(height: 24, color: Colors.grey),

                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      "投稿者: ${data['creatorUsername'] ?? 'N/A'}",
                                      style: TextStyle(
                                        color: Colors.grey[500],
                                        fontSize: 12,
                                      ),
                                    ),

                                    // ▼▼▼ ボタンのロジックを修正 ▼▼▼
                                    if (isFulfilled)
                                      // 成立済み
                                      const SizedBox.shrink()
                                    else if (_showMyPosts)
                                      // 「自分の投稿」タブの場合
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          IconButton(
                                            icon: Icon(
                                              Icons.edit_outlined,
                                              color: Colors.grey[600],
                                            ),
                                            onPressed: () {
                                              // 編集画面へ
                                              Navigator.push(
                                                context,
                                                MaterialPageRoute(
                                                  builder:
                                                      (context) =>
                                                          CreateGoodsPostScreen(
                                                            existingGoodsPost:
                                                                doc,
                                                          ),
                                                ),
                                              );
                                            },
                                          ),
                                          IconButton(
                                            icon: Icon(
                                              Icons.delete_outline,
                                              color: Colors.grey[600],
                                            ),
                                            onPressed:
                                                () => _deletePost(
                                                  doc.id,
                                                  data['giveItemName'],
                                                ),
                                          ),
                                          ElevatedButton(
                                            onPressed: () {
                                              Navigator.push(
                                                context,
                                                MaterialPageRoute(
                                                  builder:
                                                      (context) =>
                                                          GoodsRequestsScreen(
                                                            postId: doc.id,
                                                          ),
                                                ),
                                              );
                                            },
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: Colors.grey[700],
                                            ),
                                            child: const Text(
                                              '希望者',
                                              style: TextStyle(
                                                color: Colors.white,
                                              ),
                                            ),
                                          ),
                                        ],
                                      )
                                    else if (isMyPost)
                                      // 「検索」タブで、自分の投稿の場合
                                      ElevatedButton(
                                        onPressed: () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder:
                                                  (context) =>
                                                      GoodsRequestsScreen(
                                                        postId: doc.id,
                                                      ),
                                            ),
                                          );
                                        },
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.grey[700],
                                        ),
                                        child: const Text(
                                          '希望者一覧を見る',
                                          style: TextStyle(color: Colors.white),
                                        ),
                                      )
                                    else
                                      // 「検索」タブで、他人の投稿の場合
                                      ElevatedButton(
                                        onPressed: () {
                                          _requestMatch(doc.id);
                                        },
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.blueAccent,
                                        ),
                                        child: const Text(
                                          'マッチング希望',
                                          style: TextStyle(color: Colors.white),
                                        ),
                                      ),
                                    // ▲▲▲ 修正完了 ▲▲▲
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
