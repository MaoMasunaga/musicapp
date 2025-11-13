import 'package:flutter/material.dart';

// 1. タブの情報を保持するためのモデルクラス
class HomeTab {
  final String id; // タブを一意に識別するためのID
  final Widget titleWidget; // タブバーに表示するウィジェット
  final Widget contentWidget; // タブの中身
  final bool isClosable; // 閉じることが可能か

  HomeTab({
    required this.id,
    required this.titleWidget,
    required this.contentWidget,
    required this.isClosable,
  });
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with AutomaticKeepAliveClientMixin {
  final List<HomeTab> _tabs = [];
  int _currentTabIndex = 0; // 選択中のタブのインデックス
  final int _maxTabs = 10;

  final ScrollController _scrollController = ScrollController();
  final List<GlobalKey> _tabKeys = [];

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    if (_tabs.isEmpty) {
      _addTab(
        title: "Mrs. Greenapple",
        content: _buildTimelineContent(),
        isClosable: false,
      );
    }
  }

  /// 新しいタブを追加するロジック
  void _addTab({
    required String title,
    required Widget content,
    required bool isClosable,
  }) {
    setState(() {
      if (_tabs.length >= _maxTabs) {
        int lastClosableIndex = -1;
        for (int i = _tabs.length - 1; i >= 0; i--) {
          if (_tabs[i].isClosable) {
            lastClosableIndex = i;
            break;
          }
        }

        if (lastClosableIndex != -1) {
          _tabs.removeAt(lastClosableIndex);
          _tabKeys.removeAt(lastClosableIndex);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('これ以上タブを追加できません'),
              backgroundColor: Colors.grey[800],
              duration: const Duration(seconds: 2),
            ),
          );
          return;
        }
      }

      String newId = DateTime.now().millisecondsSinceEpoch.toString();
      _tabKeys.add(GlobalKey());

      final newTab = HomeTab(
        id: newId,
        titleWidget: _buildTabTitle(title, newId, isClosable),
        contentWidget: content,
        isClosable: isClosable,
      );

      _tabs.add(newTab);
      _currentTabIndex = _tabs.length - 1;
    });
    _scrollToSelectedTab(_currentTabIndex);
  }

  /// タブを削除するロジック
  void _removeTab(String id) {
    setState(() {
      final tabIndex = _tabs.indexWhere((tab) => tab.id == id);
      if (tabIndex == -1) return;

      _tabs.removeAt(tabIndex);
      _tabKeys.removeAt(tabIndex);

      if (_currentTabIndex >= tabIndex && _currentTabIndex > 0) {
        _currentTabIndex--;
      }
      _scrollToSelectedTab(_currentTabIndex);
    });
  }

  /// 選択したタブへスクロールするメソッド
  void _scrollToSelectedTab(int index) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (index < 0 || index >= _tabKeys.length) return;

      final GlobalKey key = _tabKeys[index];
      if (key.currentContext != null) {
        Scrollable.ensureVisible(
          key.currentContext!,
          alignment: 0.0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
      }
    });
  }

  /// メインのbuildメソッド
  @override
  Widget build(BuildContext context) {
    super.build(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 常にタブバーを表示
        _buildDynamicTabBar(),

        Expanded(
          child: Container(
            color: const Color(0xFF333333),
            child: IndexedStack(
              index: _currentTabIndex,
              children: _tabs.map((tab) => tab.contentWidget).toList(),
            ),
          ),
        ),
      ],
    );
  }

  /// 動的なタブバー（ご要望のUI）を構築する
  Widget _buildDynamicTabBar() {
    List<Widget> tabWidgets = [];

    final BorderSide borderSide = BorderSide(color: Colors.grey[700]!);
    final double tabHeight = 36.0;

    // 存在するタブを描画
    for (int i = 0; i < _tabs.length; i++) {
      final tab = _tabs[i];
      bool isSelected = (i == _currentTabIndex);

      tabWidgets.add(
        GestureDetector(
          onTap: () {
            setState(() {
              _currentTabIndex = i;
            });
            _scrollToSelectedTab(i);
          },
          child: Container(
            key: _tabKeys[i],
            padding: const EdgeInsets.symmetric(horizontal: 12),
            margin: EdgeInsets.zero,
            height: tabHeight,
            decoration: BoxDecoration(
              // ▼▼▼ 修正済みの色 ▼▼▼
              // 選択中はコンテンツ色、非選択は少し暗い色
              color: isSelected ? const Color(0xFF333333) : Colors.grey[850],
              // ▲▲▲ 修正完了 ▲▲▲
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(8),
              ),
              border: Border(
                top: borderSide,
                left: BorderSide.none,
                right: (i == _tabs.length - 1) ? borderSide : BorderSide.none,
                bottom: BorderSide.none,
              ),
            ),
            child: Center(child: tab.titleWidget),
          ),
        ),
      );
    }

    // (空のスロットは描画しない)

    // 横スクロール(SingleChildScrollView)
    return SingleChildScrollView(
      controller: _scrollController,
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.only(left: 0.0, right: 16.0, top: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: tabWidgets,
      ),
    );
  }

  /// タブバーに表示するタイトルウィジェット（×ボタン付き）
  Widget _buildTabTitle(String title, String id, bool isClosable) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
          overflow: TextOverflow.ellipsis,
        ),
        if (isClosable) ...[
          const SizedBox(width: 8),
          InkWell(
            onTap: () => _removeTab(id),
            child: Icon(Icons.close, size: 16, color: Colors.grey[400]),
          ),
        ],
      ],
    );
  }

  /// 最初のタブ（タイムライン）の中身
  Widget _buildTimelineContent() {
    return Container(
      color: const Color(0xFF333333),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                margin: const EdgeInsets.symmetric(vertical: 16),
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orangeAccent,
                  ),
                  onPressed: () {
                    _addTab(
                      title: "検索: 'Atlantis'",
                      isClosable: true,
                      content: Container(
                        color: const Color(0xFF333333),
                        child: Center(
                          child: Text(
                            "'Atlantis' の検索結果",
                            style: TextStyle(color: Colors.grey[400]),
                          ),
                        ),
                      ),
                    );
                  },
                  child: Text('「ダミー検索タブ」を追加 (最大$_maxTabs)'),
                ),
              ),
              _buildPostCard(
                username: "User_0010",
                content:
                    "ミセスグリーンアップリのライブ最高でした！ボーカル小森とベースの若林が奏るハーモニーに心奪われてしまいました...",
              ),
              const SizedBox(height: 16),
              _buildPostCard(
                username: "User_0011",
                content: "Flutterのレイアウト、だんだんわかってきた。",
              ),
            ],
          ),
        ),
      ),
    );
  }

  // 投稿カード
  Widget _buildPostCard({required String username, required String content}) {
    return Card(
      color: const Color(0xFF333333),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12.0),
        side: BorderSide(color: Colors.grey[700]!, width: 0.5),
      ),
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.account_circle, size: 24, color: Colors.grey[400]),
                const SizedBox(width: 8),
                Text(
                  username,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              content,
              style: TextStyle(color: Colors.grey[300], fontSize: 14),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Icon(
                  Icons.chat_bubble_outline,
                  color: Colors.grey[400],
                  size: 20,
                ),
                const SizedBox(width: 24),
                Icon(Icons.favorite_border, color: Colors.grey[400], size: 20),
                const SizedBox(width: 24),
                Icon(Icons.upload_outlined, color: Colors.grey[400], size: 20),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
