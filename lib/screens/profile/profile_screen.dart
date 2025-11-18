import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../module/firestore_service.dart';
import 'edit_profile_screen.dart';
import 'following_list_screen.dart';
import 'followers_list_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final FirestoreService _firestoreService = FirestoreService();

  String _formatDate(Timestamp timestamp) {
    return DateFormat('yyyy.MM.dd').format(timestamp.toDate());
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 5,
      child: Scaffold(
        backgroundColor: const Color(0xFF29282D),

        body: StreamBuilder<DocumentSnapshot>(
          stream: _firestoreService.getCurrentUserStream(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (!snapshot.hasData || !snapshot.data!.exists) {
              return const Center(
                child: Text(
                  "プロフィールを読み込めません",
                  style: TextStyle(color: Colors.white),
                ),
              );
            }

            var data = snapshot.data!.data() as Map<String, dynamic>;
            String displayName = data['displayName'] ?? '名前未設定';
            String username = data['username'] ?? '@id_not_set';
            String bio = data['bio'] ?? 'プロフィールがありません';
            String headerUrl = data['headerUrl'] ?? '';
            String iconUrl = data['iconUrl'] ?? '';
            String followingCount = (data['followingCount'] ?? 0).toString();
            String followerCount = (data['followerCount'] ?? 0).toString();
            var favoriteSong = (data['favoriteSong'] as Map<String, dynamic>);
            String songName = favoriteSong['trackName'] ?? '未設定';

            return NestedScrollView(
              headerSliverBuilder: (
                BuildContext context,
                bool innerBoxIsScrolled,
              ) {
                return <Widget>[
                  SliverAppBar(
                    backgroundColor: const Color(0xFF29282D),
                    leading: const BackButton(color: Colors.white),
                    pinned: true,
                    elevation: 0,
                    actions: [
                      Padding(
                        padding: const EdgeInsets.only(right: 16.0),
                        child: Center(
                          child: OutlinedButton(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder:
                                      (context) => const EditProfileScreen(),
                                ),
                              );
                            },
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: Colors.grey),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 4,
                              ),
                            ),
                            child: const Text(
                              '編集',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildHeaderAndIcon(
                          context,
                          headerUrl,
                          iconUrl,
                          songName,
                        ),

                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 16),
                              Text(
                                displayName,
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              Text(
                                username,
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey[500],
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                bio,
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 16),
                              _buildSocialIcons(),
                              const SizedBox(height: 24),

                              Row(
                                children: [
                                  InkWell(
                                    onTap: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder:
                                              (context) =>
                                                  const FollowingListScreen(),
                                        ),
                                      );
                                    },
                                    child: _buildStatItem(
                                      followingCount,
                                      "フォロー",
                                    ),
                                  ),
                                  const SizedBox(width: 24),
                                  InkWell(
                                    onTap: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder:
                                              (context) =>
                                                  const FollowersListScreen(),
                                        ),
                                      );
                                    },
                                    child: _buildStatItem(
                                      followerCount,
                                      "フォロワー",
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 32),
                            ],
                          ),
                        ),
                        const Divider(color: Colors.grey),
                        const SizedBox(height: 16),
                        _buildScheduledLivesSection(context),
                        const SizedBox(height: 16),
                      ],
                    ),
                  ),
                  SliverPersistentHeader(
                    delegate: _SliverAppBarDelegate(
                      TabBar(
                        tabs: const [
                          Tab(text: '投稿'),
                          Tab(text: '返信'),
                          Tab(text: 'いいね'),
                          Tab(text: 'アルバム'),
                          Tab(text: '体験記'),
                        ],
                        indicatorColor: Colors.orangeAccent,
                        labelColor: Colors.white,
                        unselectedLabelColor: Colors.grey[500],
                        isScrollable: true,
                      ),
                    ),
                    pinned: true,
                  ),
                ];
              },
              body: TabBarView(
                children: [
                  Center(
                    child: Text(
                      '投稿 (未実装)',
                      style: TextStyle(color: Colors.grey[500]),
                    ),
                  ),
                  Center(
                    child: Text(
                      '返信 (未実装)',
                      style: TextStyle(color: Colors.grey[500]),
                    ),
                  ),
                  Center(
                    child: Text(
                      'いいね (未実装)',
                      style: TextStyle(color: Colors.grey[500]),
                    ),
                  ),
                  Center(
                    child: Text(
                      'アルバム (未実装)',
                      style: TextStyle(color: Colors.grey[500]),
                    ),
                  ),
                  Center(
                    child: Text(
                      '体験記 (未実装)',
                      style: TextStyle(color: Colors.grey[500]),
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

  // ヘッダー画像とアイコン
  Widget _buildHeaderAndIcon(
    BuildContext context,
    String headerUrl,
    String iconUrl,
    String songName,
  ) {
    return SizedBox(
      height: 200,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.bottomLeft,
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 150,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.grey[800],
                image:
                    headerUrl.isNotEmpty
                        ? DecorationImage(
                          image: NetworkImage(headerUrl),
                          fit: BoxFit.cover,
                        )
                        : null,
              ),
            ),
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
                backgroundColor: Colors.orangeAccent,
                backgroundImage:
                    iconUrl.isNotEmpty ? NetworkImage(iconUrl) : null,
                child:
                    iconUrl.isEmpty
                        ? const Icon(
                          Icons.person,
                          size: 40,
                          color: Colors.white,
                        )
                        : null,
              ),
            ),
          ),
          Positioned(
            bottom: 16,
            right: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.5),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.music_note_outlined,
                    color: Colors.white,
                    size: 16,
                  ),
                  SizedBox(width: 8),
                  Text(
                    "お気に入りの楽曲: $songName",
                    style: TextStyle(color: Colors.white, fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // フォロー・フォロワー数
  Widget _buildStatItem(String count, String label) {
    return Row(
      children: [
        Text(
          count,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(color: Colors.grey[500], fontSize: 14)),
      ],
    );
  }

  // SNSアイコン
  Widget _buildSocialIcons() {
    return Row(
      children: [
        _buildSocialIcon(Icons.alternate_email, "X"),
        const SizedBox(width: 16),
        _buildSocialIcon(Icons.camera_alt_outlined, "Instagram"),
        const SizedBox(width: 16),
        _buildSocialIcon(Icons.music_note, "Spotify"),
      ],
    );
  }

  Widget _buildSocialIcon(IconData icon, String label) {
    return InkWell(
      onTap: () {},
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.grey[800],
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: Colors.grey[300], size: 20),
      ),
    );
  }

  // 参加予定ライブセクション (StreamBuilderを使用)
  Widget _buildScheduledLivesSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16.0),
          child: Text(
            "参加予定のライブ",
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
        ),
        const SizedBox(height: 12),

        SizedBox(
          height: 120,
          child: StreamBuilder<QuerySnapshot>(
            stream: _firestoreService.getScheduledLivesStream(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return Center(
                  child: Text(
                    "参加予定のライブはありません",
                    style: TextStyle(color: Colors.grey[500]),
                  ),
                );
              }

              return ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: snapshot.data!.docs.length,
                itemBuilder: (context, index) {
                  var doc = snapshot.data!.docs[index];
                  var data = doc.data() as Map<String, dynamic>;

                  // ▼▼▼ 修正: _buildLiveCard を呼び出す ▼▼▼
                  return _buildLiveCard(
                    date: _formatDate(data['eventDate']),
                    title: data['eventName'] ?? 'N/A',
                    location: data['venueName'] ?? 'N/A',
                    color: Colors.blueAccent,
                  );
                  // ▲▲▲ 修正完了 ▲▲▲
                },
              );
            },
          ),
        ),
      ],
    );
  }

  // ▼▼▼ 修正: 欠落していた _buildLiveCard メソッド ▼▼▼
  Widget _buildLiveCard({
    required String date,
    required String title,
    required String location,
    required Color color,
  }) {
    return Container(
      width: 160,
      margin: const EdgeInsets.only(right: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF333333),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[800]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: color.withOpacity(0.2),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              date,
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 15,
            ),
          ),
          const Spacer(),
          Row(
            children: [
              Icon(Icons.location_on, size: 12, color: Colors.grey[500]),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  location,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Colors.grey[500], fontSize: 12),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ▲▲▲ 修正完了 ▲▲▲
} // <-- 修正: 欠落していた `_ProfileScreenState` の閉じ括弧

// ▼▼▼ 修正: 欠落していた `_SliverAppBarDelegate` クラス ▼▼▼
class _SliverAppBarDelegate extends SliverPersistentHeaderDelegate {
  _SliverAppBarDelegate(this._tabBar);

  final TabBar _tabBar;

  @override
  double get minExtent => _tabBar.preferredSize.height;
  @override
  double get maxExtent => _tabBar.preferredSize.height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Container(
      color: const Color(0xFF29282D), // タブバーの背景色
      child: _tabBar,
    );
  }

  @override
  bool shouldRebuild(_SliverAppBarDelegate oldDelegate) {
    return false;
  }
}
// ▲▲▲ 修正完了 ▲▲▲