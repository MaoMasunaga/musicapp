import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../../module/firestore_service.dart';
import '../profile/profile_screen.dart';
import '../home/post_card.dart';

class SearchScreen extends StatefulWidget {
  final Function(String title, Widget content)? onStock; // コールバック

  const SearchScreen({super.key, this.onStock});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final TextEditingController _searchController = TextEditingController();
  String _searchTerm = "";

  @override
  void initState() {
    super.initState();
    _searchController.addListener(
      () => setState(() => _searchTerm = _searchController.text.trim()),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: const Color(0xFF29282D),
        appBar: AppBar(
          backgroundColor: const Color(0xFF29282D),
          elevation: 0,
          title: Container(
            height: 40,
            decoration: BoxDecoration(
              color: Colors.grey[850],
              borderRadius: BorderRadius.circular(20),
            ),
            child: TextField(
              controller: _searchController,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'キーワード検索',
                hintStyle: TextStyle(color: Colors.grey[500]),
                prefixIcon: Icon(Icons.search, color: Colors.grey[500]),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 8),
                suffixIcon:
                    _searchTerm.isNotEmpty
                        ? IconButton(
                          icon: const Icon(Icons.clear, size: 20),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchTerm = "");
                          },
                        )
                        : null,
              ),
            ),
          ),
          actions: [
            // ストックボタン
            if (_searchTerm.isNotEmpty && widget.onStock != null)
              IconButton(
                icon: const Icon(Icons.add_to_photos_outlined),
                tooltip: 'ホームにタブ追加',
                onPressed: () {
                  // 現在の検索結果画面をウィジェットとして保存
                  Widget content = DefaultTabController(
                    length: 2,
                    child: Column(
                      children: [
                        const TabBar(
                          tabs: [Tab(text: 'ユーザー'), Tab(text: '投稿')],
                          indicatorColor: Colors.orangeAccent,
                          labelColor: Colors.white,
                        ),
                        Expanded(
                          child: TabBarView(
                            children: [
                              _buildUserSearchResults(_searchTerm),
                              _buildPostSearchResults(_searchTerm),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                  widget.onStock!("検索: $_searchTerm", content);
                },
              ),
          ],
          bottom: const TabBar(
            indicatorColor: Colors.orangeAccent,
            labelColor: Colors.white,
            tabs: [Tab(text: 'ユーザー'), Tab(text: '投稿')],
          ),
        ),
        body: TabBarView(
          children: [
            _buildUserSearchResults(_searchTerm),
            _buildPostSearchResults(_searchTerm),
          ],
        ),
      ),
    );
  }

  Widget _buildUserSearchResults(String query) {
    if (query.isEmpty)
      return const Center(
        child: Text("検索ワードを入力してください", style: TextStyle(color: Colors.grey)),
      );
    return StreamBuilder<QuerySnapshot>(
      stream: _firestoreService.searchUsersStream(query),
      builder: (context, snapshot) {
        if (!snapshot.hasData)
          return const Center(child: CircularProgressIndicator());
        if (snapshot.data!.docs.isEmpty)
          return const Center(
            child: Text("ユーザーが見つかりません", style: TextStyle(color: Colors.grey)),
          );
        return ListView.builder(
          itemCount: snapshot.data!.docs.length,
          itemBuilder: (context, index) {
            var data =
                snapshot.data!.docs[index].data() as Map<String, dynamic>;
            String? iconUrl = data['iconUrl'];
            return ListTile(
              leading: CircleAvatar(
                backgroundImage:
                    (iconUrl != null && iconUrl.isNotEmpty)
                        ? NetworkImage(iconUrl)
                        : null,
                child:
                    (iconUrl == null || iconUrl.isEmpty)
                        ? const Icon(Icons.person)
                        : null,
              ),
              title: Text(
                data['displayName'] ?? '名無し',
                style: const TextStyle(color: Colors.white),
              ),
              subtitle: Text(
                data['username'] ?? '',
                style: TextStyle(color: Colors.grey),
              ),
              onTap:
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => ProfileScreen(userId: data['uid']),
                    ),
                  ),
            );
          },
        );
      },
    );
  }

  Widget _buildPostSearchResults(String query) {
    if (query.isEmpty)
      return const Center(
        child: Text("検索ワードを入力してください", style: TextStyle(color: Colors.grey)),
      );
    return StreamBuilder<QuerySnapshot>(
      stream: _firestoreService.searchPostsStream(query),
      builder: (context, snapshot) {
        if (!snapshot.hasData)
          return const Center(child: CircularProgressIndicator());
        if (snapshot.data!.docs.isEmpty)
          return const Center(
            child: Text("投稿が見つかりません", style: TextStyle(color: Colors.grey)),
          );
        return ListView.builder(
          itemCount: snapshot.data!.docs.length,
          itemBuilder: (context, index) {
            return PostCard(
              postId: snapshot.data!.docs[index].id,
              data: snapshot.data!.docs[index].data() as Map<String, dynamic>,
            );
          },
        );
      },
    );
  }
}
