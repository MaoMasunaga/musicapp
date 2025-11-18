import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../module/firestore_service.dart'; // 相対パスに変更
import 'create_setlist_screen.dart'; // 登録フォーム画面

class SetlistHubScreen extends StatefulWidget {
  const SetlistHubScreen({super.key});

  @override
  State<SetlistHubScreen> createState() => _SetlistHubScreenState();
}

class _SetlistHubScreenState extends State<SetlistHubScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final TextEditingController _searchController = TextEditingController();

  String _searchTerm = "";
  bool _showMySetlists = false; // 「自分の投稿」表示中かどうか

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

  String _formatDate(Timestamp timestamp) {
    return DateFormat('yyyy/MM/dd').format(timestamp.toDate());
  }

  /// 削除処理
  void _deleteSetlist(
    String docId,
    String eventName,
    BuildContext scaffoldContext,
  ) {
    showDialog(
      context: scaffoldContext,
      builder:
          (dialogContext) => AlertDialog(
            title: const Text('削除の確認'),
            content: Text('「$eventName」を削除しますか？'),
            actions: [
              TextButton(
                child: const Text('キャンセル'),
                onPressed: () => Navigator.pop(dialogContext),
              ),
              TextButton(
                child: const Text('削除', style: TextStyle(color: Colors.red)),
                onPressed: () async {
                  Navigator.pop(dialogContext);
                  String result = await _firestoreService.deleteSetlist(docId);
                  if (result != "success" && mounted) {
                    ScaffoldMessenger.of(scaffoldContext).showSnackBar(
                      SnackBar(
                        content: Text('削除失敗: $result'),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
                },
              ),
            ],
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // StreamBuilder の外側で ScaffoldContext を取得
    return Scaffold(
      backgroundColor: const Color(0xFF29282D),
      appBar: AppBar(
        title: const Text('セットリスト共有'),
        backgroundColor: const Color(0xFF29282D),
        elevation: 0,
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const CreateSetlistScreen(),
            ),
          );
        },
        backgroundColor: Colors.orangeAccent,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: Column(
        children: [
          // 1. 検索バー
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: TextField(
              controller: _searchController,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'アーティスト名で検索...',
                hintStyle: TextStyle(color: Colors.grey[500]),
                prefixIcon: Icon(Icons.search, color: Colors.grey[500]),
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

          // 2. 「自分の投稿」切り替えボタン
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 8.0,
            ),
            child: ToggleButtons(
              // ▼▼▼ 修正: [_!_showMySetlists] -> [!_showMySetlists] ▼▼▼
              isSelected: [!_showMySetlists, _showMySetlists],
              // ▲▲▲ 修正完了 ▲▲▲
              onPressed: (index) {
                setState(() {
                  _showMySetlists = (index == 1);
                });
              },
              borderRadius: BorderRadius.circular(20),
              selectedColor: Colors.black,
              color: Colors.white,
              fillColor: Colors.orangeAccent,
              borderColor: Colors.grey[700],
              selectedBorderColor: Colors.orangeAccent,
              constraints: BoxConstraints(
                minWidth:
                    (MediaQuery.of(context).size.width - 36) / 2, // 画面幅の半分
                minHeight: 40,
              ),
              children: const [Text('検索結果'), Text('自分の投稿')],
            ),
          ),

          // 3. セットリスト一覧
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream:
                  _showMySetlists
                      ? _firestoreService.getMySetlistsStream()
                      : _firestoreService.searchSetlistsStream(_searchTerm),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                String message = 'エラーが発生しました';
                if (_showMySetlists) {
                  message = '自分の投稿はまだありません';
                } else if (_searchTerm.isEmpty) {
                  message = 'アーティスト名で検索してください';
                } else {
                  message = '検索結果が見つかりません';
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return Center(
                    child: Text(
                      message,
                      style: TextStyle(color: Colors.grey[500]),
                    ),
                  );
                }

                // 4. UIを Card から ExpansionTile に変更
                return ListView.builder(
                  itemCount: snapshot.data!.docs.length,
                  itemBuilder: (context, index) {
                    var doc = snapshot.data!.docs[index];
                    var data = doc.data() as Map<String, dynamic>;
                    var songs = data['songs'] as List<dynamic>;
                    String eventName = data['eventName'] ?? '（公演名未設定）';

                    return ExpansionTile(
                      // (トグルヘッダー)
                      title: Text(
                        data['artistName'] ?? 'N/A',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                      subtitle: Text(
                        "$eventName - ${data['venueName'] ?? 'N/A'}\n${_formatDate(data['eventDate'])}",
                        style: TextStyle(color: Colors.grey[400]),
                      ),
                      // (isThreeLine: true は廃止されたため削除)

                      // (「自分の投稿」表示時のみ、削除ボタンと編集ボタンを表示)
                      trailing:
                          _showMySetlists
                              ? Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  // 編集ボタン
                                  IconButton(
                                    icon: Icon(
                                      Icons.edit_outlined,
                                      color: Colors.grey[600],
                                    ),
                                    onPressed: () {
                                      // 編集画面へ、既存のドキュメント(doc)を渡して遷移
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder:
                                              (context) => CreateSetlistScreen(
                                                existingSetlist: doc,
                                              ),
                                        ),
                                      );
                                    },
                                  ),
                                  // 削除ボタン
                                  IconButton(
                                    icon: Icon(
                                      Icons.delete_outline,
                                      color: Colors.grey[600],
                                    ),
                                    onPressed: () {
                                      _deleteSetlist(
                                        doc.id,
                                        eventName,
                                        context,
                                      );
                                    },
                                  ),
                                ],
                              )
                              : null,

                      // (トグルを開いた中身)
                      children: [
                        // ▼▼▼ 修正: 重複していたIconButtonの残骸を削除 ▼▼▼
                        Container(
                          color: Colors.grey[850], // 中身の背景色を少し変える
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 16,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // 曲リスト
                              ...List.generate(songs.length, (songIndex) {
                                return Padding(
                                  padding: const EdgeInsets.only(
                                    bottom: 6.0,
                                    left: 16.0,
                                  ),
                                  child: Text(
                                    "${songIndex + 1}. ${songs[songIndex]}",
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                    ),
                                  ),
                                );
                              }),
                              const SizedBox(height: 16),
                              Padding(
                                padding: const EdgeInsets.only(left: 16.0),
                                child: Text(
                                  "投稿者: ${data['creatorUsername'] ?? 'N/A'}",
                                  style: TextStyle(
                                    color: Colors.grey[500],
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        // ▲▲▲ 修正完了 ▲▲▲
                      ],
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
