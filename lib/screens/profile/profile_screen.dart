import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../module/firestore_service.dart';
import '../home/post_card.dart'; // 投稿カード利用
import 'edit_profile_screen.dart';
import 'following_list_screen.dart';
import 'followers_list_screen.dart';
import '../home/post_detail_screen.dart'; // 返信元の詳細へ飛ぶため

class ProfileScreen extends StatefulWidget {
  final String? userId;
  const ProfileScreen({super.key, this.userId});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  late String targetUserId;
  bool isMe = false;

  @override
  void initState() {
    super.initState();
    targetUserId = widget.userId ?? _firestoreService.currentUserId ?? '';
    isMe = (targetUserId == _firestoreService.currentUserId);
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 5,
      child: Scaffold(
        backgroundColor: const Color(0xFF29282D),
        body: StreamBuilder<DocumentSnapshot>(
          stream: _firestoreService.getUserStream(targetUserId),
          builder: (context, snapshot) {
            if (!snapshot.hasData)
              return const Center(child: CircularProgressIndicator());
            if (!snapshot.data!.exists)
              return const Center(child: Text("ユーザーが見つかりません"));

            var data = snapshot.data!.data() as Map<String, dynamic>;
            String displayName = data['displayName'] ?? '名無し';
            String username = data['username'] ?? '';
            String bio = data['bio'] ?? '';
            String headerUrl = data['headerUrl'] ?? '';
            String iconUrl = data['iconUrl'] ?? '';
            String following = (data['followingCount'] ?? 0).toString();
            String followers = (data['followerCount'] ?? 0).toString();
            var favSong = (data['favoriteSong'] as Map<String, dynamic>?);

            return NestedScrollView(
              headerSliverBuilder: (context, innerBoxIsScrolled) {
                return [
                  SliverAppBar(
                    backgroundColor: const Color(0xFF29282D),
                    pinned: true,
                    expandedHeight: 250, // ヘッダーの高さを確保
                    flexibleSpace: FlexibleSpaceBar(
                      background: _buildHeaderAndIcon(
                        headerUrl,
                        iconUrl,
                        favSong?['trackName'] ?? '',
                      ),
                    ),
                    actions: [
                      if (isMe)
                        TextButton(
                          onPressed:
                              () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const EditProfileScreen(),
                                ),
                              ),
                          child: const Text('編集'),
                        )
                      else
                        StreamBuilder<bool>(
                          stream: _firestoreService.isFollowingStream(
                            targetUserId,
                          ),
                          builder:
                              (context, s) => ElevatedButton(
                                onPressed:
                                    () => _firestoreService.toggleFollow(
                                      targetUserId,
                                    ),
                                child: Text(s.data == true ? 'フォロー中' : 'フォロー'),
                              ),
                        ),
                    ],
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            displayName,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            username,
                            style: const TextStyle(color: Colors.grey),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            bio,
                            style: const TextStyle(color: Colors.white),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              GestureDetector(
                                onTap:
                                    () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder:
                                            (_) => FollowingListScreen(
                                              userId: targetUserId,
                                            ),
                                      ),
                                    ),
                                child: Row(
                                  children: [
                                    Text(
                                      following,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const Text(
                                      " フォロー ",
                                      style: TextStyle(color: Colors.grey),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 16),
                              GestureDetector(
                                onTap:
                                    () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder:
                                            (_) => FollowersListScreen(
                                              userId: targetUserId,
                                            ),
                                      ),
                                    ),
                                child: Row(
                                  children: [
                                    Text(
                                      followers,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const Text(
                                      " フォロワー",
                                      style: TextStyle(color: Colors.grey),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  SliverPersistentHeader(
                    delegate: _SliverAppBarDelegate(
                      const TabBar(
                        tabs: [
                          Tab(text: '投稿'),
                          Tab(text: '返信'),
                          Tab(text: 'いいね'),
                          Tab(text: 'アルバム'),
                          Tab(text: '体験記'),
                        ],
                        isScrollable: true,
                        indicatorColor: Colors.orangeAccent,
                      ),
                    ),
                    pinned: true,
                  ),
                ];
              },
              body: TabBarView(
                children: [
                  _buildPostList(
                    _firestoreService.getUserPostsStream(targetUserId),
                  ),
                  _buildReplyList(
                    _firestoreService.getUserRepliesStream(targetUserId),
                  ),
                  _buildPostList(
                    _firestoreService.getLikedPostsStream(targetUserId),
                  ),
                  // アルバムと体験記は本来ユーザーでフィルタリングする必要がありますが、今回は既存の全件ストリームを仮配置
                  // ※本来はFirestoreServiceにユーザーID指定のメソッドを追加推奨
                  const Center(
                    child: Text(
                      "ユーザーごとのアルバム機能はハブからアクセスしてください",
                      style: TextStyle(color: Colors.grey),
                    ),
                  ),
                  const Center(
                    child: Text(
                      "ユーザーごとの体験記機能はハブからアクセスしてください",
                      style: TextStyle(color: Colors.grey),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildPostList(Stream<QuerySnapshot> stream) {
    return StreamBuilder<QuerySnapshot>(
      stream: stream,
      builder: (context, snapshot) {
        if (!snapshot.hasData)
          return const Center(child: CircularProgressIndicator());
        if (snapshot.data!.docs.isEmpty)
          return const Center(
            child: Text("データがありません", style: TextStyle(color: Colors.grey)),
          );
        return ListView.builder(
          itemCount: snapshot.data!.docs.length,
          itemBuilder:
              (context, index) => PostCard(
                postId: snapshot.data!.docs[index].id,
                data: snapshot.data!.docs[index].data() as Map<String, dynamic>,
              ),
        );
      },
    );
  }

  Widget _buildReplyList(Stream<QuerySnapshot> stream) {
    return StreamBuilder<QuerySnapshot>(
      stream: stream,
      builder: (context, snapshot) {
        if (!snapshot.hasData)
          return const Center(child: CircularProgressIndicator());
        if (snapshot.data!.docs.isEmpty)
          return const Center(
            child: Text("返信がありません", style: TextStyle(color: Colors.grey)),
          );

        return ListView.builder(
          itemCount: snapshot.data!.docs.length,
          itemBuilder: (context, index) {
            var doc = snapshot.data!.docs[index];
            var data = doc.data() as Map<String, dynamic>;
            // 親の投稿IDは subcollection の親を参照する必要があるが、
            // collectionGroupクエリの結果から直接親IDを取るのは少し複雑。
            // ここでは簡易表示にとどめるか、設計を見直す必要がある。
            // 今回はテキストと日付のみ表示
            return ListTile(
              title: Text(
                data['text'] ?? '',
                style: const TextStyle(color: Colors.white),
              ),
              subtitle: Text(
                _formatDate(data['createdAt'] ?? Timestamp.now()),
                style: const TextStyle(color: Colors.grey),
              ),
              tileColor: Colors.grey[900],
            );
          },
        );
      },
    );
  }

  String _formatDate(Timestamp? timestamp) {
    if (timestamp == null) return '';
    final now = DateTime.now();
    final date = timestamp.toDate();
    final diff = now.difference(date);

    if (diff.inDays > 0) {
      return DateFormat('MM/dd').format(date);
    } else if (diff.inHours > 0) {
      return '${diff.inHours}時間前';
    } else if (diff.inMinutes > 0) {
      return '${diff.inMinutes}分前';
    } else {
      return '今';
    }
  }

  Widget _buildHeaderAndIcon(String headerUrl, String iconUrl, String song) {
    return SizedBox(
      height: 250,
      child: Stack(
        alignment: Alignment.bottomLeft,
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 200,
            child:
                headerUrl.isNotEmpty
                    ? Image.network(headerUrl, fit: BoxFit.cover)
                    : Container(color: Colors.grey[800]),
          ),
          Positioned(
            bottom: 0,
            left: 16,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: const BoxDecoration(
                color: Color(0xFF29282D),
                shape: BoxShape.circle,
              ),
              child: CircleAvatar(
                radius: 40,
                backgroundImage:
                    iconUrl.isNotEmpty ? NetworkImage(iconUrl) : null,
                child:
                    iconUrl.isEmpty ? const Icon(Icons.person, size: 40) : null,
              ),
            ),
          ),
          if (song.isNotEmpty)
            Positioned(
              bottom: 60,
              right: 16,
              child: Chip(
                label: Text("🎵 $song"),
                backgroundColor: Colors.black54,
                labelStyle: const TextStyle(color: Colors.white),
              ),
            ),
        ],
      ),
    );
  }
}

class _SliverAppBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar _tabBar;
  _SliverAppBarDelegate(this._tabBar);
  @override
  double get minExtent => _tabBar.preferredSize.height;
  @override
  double get maxExtent => _tabBar.preferredSize.height;
  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) => Container(color: const Color(0xFF29282D), child: _tabBar);
  @override
  bool shouldRebuild(_SliverAppBarDelegate oldDelegate) => false;
}
