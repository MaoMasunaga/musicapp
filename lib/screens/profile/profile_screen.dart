import 'package:flutter/material.dart';
import 'edit_profile_screen.dart';
import 'following_list_screen.dart';
import 'followers_list_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 5,
      child: Scaffold(
        backgroundColor: const Color(0xFF29282D),
        body: NestedScrollView(
          headerSliverBuilder: (BuildContext context, bool innerBoxIsScrolled) {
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
                          // 編集ページへ遷移
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const EditProfileScreen(),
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
              // 5. プロフィール情報（タブより上のすべて）
              SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ヘッダーとアイコン (お気に入り楽曲要素を追加)
                    _buildHeaderAndIcon(context),
                    // プロフィール情報
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 16), // アイコンと名前の間の余白
                          // ユーザー名
                          const Text(
                            '江藤 真和',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          // ID名
                          Text(
                            '@User_0010',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey[500],
                            ),
                          ),
                          const SizedBox(height: 16),
                          // プロフィール文
                          const Text(
                            '福岡情報ITクリエイター専門学校 3年。\nFlutterとFirebaseでアプリ開発してます📱\nMrs. GREEN APPLEが好き🍏',
                            style: TextStyle(fontSize: 14, color: Colors.white),
                          ),
                          const SizedBox(height: 16),
                          // SNSアイコン
                          Row(
                            children: [
                              _buildSocialIcon(Icons.alternate_email, "X"),
                              const SizedBox(width: 16),
                              _buildSocialIcon(
                                Icons.camera_alt_outlined,
                                "Instagram",
                              ),
                              const SizedBox(width: 16),
                              _buildSocialIcon(Icons.music_note, "Spotify"),
                            ],
                          ),
                          const SizedBox(height: 24),

                          // ▼▼▼ 修正済みのフォロー・フォロワー数 ▼▼▼
                          Row(
                            children: [
                              InkWell(
                                onTap: () {
                                  // フォロー中リストへ遷移
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder:
                                          (context) =>
                                              const FollowingListScreen(),
                                    ),
                                  );
                                },
                                child: _buildStatItem("120", "フォロー"),
                              ),
                              const SizedBox(width: 24),
                              InkWell(
                                onTap: () {
                                  // フォロワーリストへ遷移
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder:
                                          (context) =>
                                              const FollowersListScreen(),
                                    ),
                                  );
                                },
                                child: _buildStatItem("850", "フォロワー"),
                              ),
                            ],
                          ),
                          const SizedBox(height: 32),
                          // ▲▲▲ 重複していた不要なRowを削除しました ▲▲▲
                        ],
                      ),
                    ),
                    // 参加予定ライブ表示
                    const Divider(color: Colors.grey),
                    const SizedBox(height: 16),
                    _buildScheduledLivesSection(context),
                    const SizedBox(height: 16), // タブバーとの間の余白
                  ],
                ),
              ),
              // 6. スクロールで固定されるタブバー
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
                    isScrollable: true, // 5つあるためスクロール可能に
                  ),
                ),
                pinned: true, // 上部に固定
              ),
            ];
          },
          // 7. タブの中身
          body: TabBarView(
            children: [
              // 各タブのダミーページ
              Center(
                child: Text('投稿', style: TextStyle(color: Colors.grey[500])),
              ),
              Center(
                child: Text('返信', style: TextStyle(color: Colors.grey[500])),
              ),
              Center(
                child: Text('いいね', style: TextStyle(color: Colors.grey[500])),
              ),
              Center(
                child: Text('アルバム', style: TextStyle(color: Colors.grey[500])),
              ),
              Center(
                child: Text('体験記', style: TextStyle(color: Colors.grey[500])),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ヘッダー画像とアイコンを構築するメソッド (お気に入り楽曲を追加)
  Widget _buildHeaderAndIcon(BuildContext context) {
    return SizedBox(
      height: 200, // スタック全体の高さ
      child: Stack(
        clipBehavior: Clip.none, // アイコンがはみ出るのを許可
        alignment: Alignment.bottomLeft,
        children: [
          // ヘッダー画像エリア (上部)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 150,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.grey[800], // 画像がない場合の背景色
                image: const DecorationImage(
                  image: NetworkImage('https://picsum.photos/800/400'), // ダミー画像
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),
          // アイコン画像 (ヘッダーの下にはみ出させる)
          Positioned(
            bottom: 0,
            left: 16, // 左端からの距離
            child: Container(
              padding: const EdgeInsets.all(4), // 枠線の太さ
              decoration: const BoxDecoration(
                color: Color(0xFF29282D), // 背景色と同じにして「くり抜き」に見せる
                shape: BoxShape.circle,
              ),
              child: const CircleAvatar(
                radius: 40, // アイコンのサイズ
                backgroundColor: Colors.orangeAccent,
                child: Icon(Icons.person, size: 40, color: Colors.white),
              ),
            ),
          ),

          // ▼▼▼ お気に入り楽曲の要素を追加 ▼▼▼
          Positioned(
            bottom: 16, // アイコンの少し上
            right: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.5), // 半透明の黒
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
                    "お気に入りの楽曲: Inferno", // ダミーテキスト
                    style: TextStyle(color: Colors.white, fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
          // ▲▲▲ ここまで追加 ▲▲▲
        ],
      ),
    );
  }

  // フォロー・フォロワー数を表示するメソッド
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

  // SNSアイコンを表示するメソッド
  Widget _buildSocialIcon(IconData icon, String label) {
    return InkWell(
      onTap: () {
        // URLスキームを使ってアプリを開く処理などをここに記述
      },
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

  // 参加予定ライブセクション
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
        // 横スクロールのリスト
        SizedBox(
          height: 120, // 横スクロールリストの高さを指定
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16), // リストの左右に余白
            children: [
              _buildLiveCard(
                date: "2025.11.20",
                title: "Atlantis",
                location: "横浜アリーナ",
                color: Colors.blueAccent,
              ),
              const SizedBox(width: 12),
              _buildLiveCard(
                date: "2025.12.15",
                title: "The White Lounge",
                location: "東京国際フォーラム",
                color: Colors.purpleAccent,
              ),
              const SizedBox(width: 12),
              _buildLiveCard(
                date: "2026.01.05",
                title: "New Year Party",
                location: "Zepp Fukuoka",
                color: Colors.orangeAccent,
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ライブカードのウィジェット
  Widget _buildLiveCard({
    required String date,
    required String title,
    required String location,
    required Color color,
  }) {
    return Container(
      width: 160,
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
          const Spacer(), // スペースを空けて位置情報を下部に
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
}

// TabBarをSliverPersistentHeaderとして使うためのヘルパークラス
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
