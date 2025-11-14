import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

// 画面のインポート
import 'screens/home/home_screen.dart';
import 'screens/search/search_screen.dart';
import 'screens/event/event_screen.dart';
import 'screens/map/map_screen.dart';
import 'screens/artist_support/artist_support_screen.dart';

// AppBarから遷移する画面のインポート (追加)
import 'screens/drawer/my_drawer.dart';
import 'screens/profile/profile_screen.dart';
import 'screens/notification/notification_screen.dart';
import 'screens/message/message_screen.dart';

void main() {
  runApp(const SnsApp());
}

class SnsApp extends StatelessWidget {
  const SnsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF29282D),
        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          backgroundColor: Color(0xFF29282D),
        ),
      ),
      debugShowCheckedModeBanner: false,
      home: const SnsScreen(),
    );
  }
}

class SnsScreen extends StatefulWidget {
  const SnsScreen({super.key});

  @override
  State<SnsScreen> createState() => _SnsScreenState();
}

class _SnsScreenState extends State<SnsScreen> {
  int _currentIndex = 0;

  final List<Widget> _pages = [
    const HomeScreen(),
    const SearchScreen(),
    const EventScreen(),
    const MapScreen(),
    const ArtistSupportScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const MyDrawer(),

      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,

        // ▼▼▼ ここを修正 ▼▼▼
        leading: Builder(
          builder: (BuildContext context) {
            // 新しいcontextを作るBuilderを追加
            return IconButton(
              icon: const Icon(Icons.menu),
              onPressed: () {
                Scaffold.of(context).openDrawer(); // このcontextならScaffoldを見つけられる
              },
            );
          },
        ),

        // 3. actionsのonPressedを変更 (各ページに遷移)
        actions: [
          IconButton(
            icon: const Icon(Icons.person_outline, size: 28),
            onPressed: () {
              // ProfileScreenへ遷移
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ProfileScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.notifications_outlined, size: 28),
            onPressed: () {
              // NotificationScreenへ遷移
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const NotificationScreen(),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.chat_bubble_outline, size: 28),
            onPressed: () {
              // MessageScreenへ遷移
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const MessageScreen()),
              );
            },
          ),
          const SizedBox(width: 8),
        ],
      ),

      body: _pages[_currentIndex],

      floatingActionButton:
          _currentIndex == 0
              ? FloatingActionButton(
                onPressed: () {
                  _showPostForm(context);
                },
                backgroundColor: Colors.orangeAccent,
                child: const Icon(Icons.send, color: Colors.white),
              )
              : null,

      bottomNavigationBar: BottomNavigationBar(
        // ... (変更なし) ...
        type: BottomNavigationBarType.fixed,
        backgroundColor: const Color(0xFF29282D),
        selectedItemColor: Colors.orangeAccent, // 選択中の色を白から変更
        unselectedItemColor: Colors.grey[600],
        showSelectedLabels: false,
        showUnselectedLabels: false,
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.search), label: 'Search'),
          BottomNavigationBarItem(
            icon: Icon(Icons.event_note_outlined),
            label: 'Events',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.location_on_outlined),
            label: 'Map',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.campaign_outlined),
            label: 'Support',
          ),
        ],
      ),
    );
  }

  // 投稿フォームのメソッド (変更なし)
  void _showPostForm(BuildContext context) {
    // ... (省略) ...
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.9,
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(25)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                Container(
                  width: 40,
                  height: 5,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.grey[700],
                    borderRadius: BorderRadius.circular(2.5),
                  ),
                ),
                Expanded(
                  child: Column(
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.account_circle,
                            size: 40,
                            color: Colors.grey[400],
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextField(
                              maxLines: null,
                              keyboardType: TextInputType.multiline,
                              decoration: InputDecoration(
                                hintText: "今、何をしていますか？",
                                hintStyle: TextStyle(color: Colors.grey[500]),
                                border: InputBorder.none,
                                contentPadding: const EdgeInsets.symmetric(
                                  vertical: 0,
                                ),
                              ),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      Row(
                        children: [
                          IconButton(
                            icon: const Icon(
                              Icons.image_outlined,
                              color: Colors.grey,
                            ),
                            onPressed: () {
                              /* 画像選択処理 */
                            },
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.gif_box_outlined,
                              color: Colors.grey,
                            ),
                            onPressed: () {
                              /* GIF選択処理 */
                            },
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.music_note_outlined,
                              color: Colors.grey,
                            ),
                            onPressed: () {
                              /* ミュージック選択処理 */
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
