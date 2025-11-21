import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../../module/firestore_service.dart';
import '../profile/profile_screen.dart';
import 'post_card.dart';

class HomeTab {
  final String id;
  final Widget titleWidget;
  final Widget contentWidget;
  final bool isClosable;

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
  State<HomeScreen> createState() => HomeScreenState(); // 公開Stateにする
}

class HomeScreenState extends State<HomeScreen>
    with AutomaticKeepAliveClientMixin {
  final FirestoreService _firestoreService = FirestoreService();
  final List<HomeTab> _tabs = [];
  int _currentTabIndex = 0;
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
        title: "ホーム", // テキスト変更
        content: _buildTimelineContent(),
        isClosable: false,
      );
    }
  }

  // 外部から呼べるメソッド
  void addTabFromExternal(String title, Widget content) {
    _addTab(title: title, content: content, isClosable: true);
  }

  void _addTab({
    required String title,
    required Widget content,
    required bool isClosable,
  }) {
    setState(() {
      if (_tabs.length >= _maxTabs) {
        // 省略: 削除ロジック
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('タブ上限です')));
        return;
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

  void _removeTab(String id) {
    setState(() {
      final index = _tabs.indexWhere((t) => t.id == id);
      if (index == -1) return;
      _tabs.removeAt(index);
      _tabKeys.removeAt(index);
      if (_currentTabIndex >= index && _currentTabIndex > 0) _currentTabIndex--;
      _scrollToSelectedTab(_currentTabIndex);
    });
  }

  void _scrollToSelectedTab(int index) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (index < 0 || index >= _tabKeys.length) return;
      final key = _tabKeys[index];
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

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildDynamicTabBar(),
        Expanded(
          child: Container(
            color: const Color(0xFF333333),
            child: IndexedStack(
              index: _currentTabIndex,
              children: _tabs.map((t) => t.contentWidget).toList(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDynamicTabBar() {
    List<Widget> widgets = [];
    final border = BorderSide(color: Colors.grey[700]!);
    for (int i = 0; i < _tabs.length; i++) {
      bool isSel = i == _currentTabIndex;
      bool isFirst = i == 0;
      widgets.add(
        GestureDetector(
          onTap: () {
            setState(() => _currentTabIndex = i);
            _scrollToSelectedTab(i);
          },
          child: Container(
            key: _tabKeys[i],
            padding: const EdgeInsets.symmetric(horizontal: 12),
            margin: EdgeInsets.zero,
            height: 36,
            decoration: BoxDecoration(
              color: isSel ? const Color(0xFF333333) : Colors.grey[850],
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(8),
              ),
              border: Border(
                top: border,
                left: isFirst ? border : BorderSide.none,
                right: (i == _tabs.length - 1) ? border : BorderSide.none,
                bottom: BorderSide.none,
              ),
            ),
            child: Center(child: _tabs[i].titleWidget),
          ),
        ),
      );
    }
    return SingleChildScrollView(
      controller: _scrollController,
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.only(right: 16.0, top: 8.0),
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: widgets),
    );
  }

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
        ),
        if (isClosable) ...[
          const SizedBox(width: 8),
          InkWell(
            onTap: () => _removeTab(id),
            child: const Icon(Icons.close, size: 16, color: Colors.grey),
          ),
        ],
      ],
    );
  }

  Widget _buildTimelineContent() {
    return Container(
      color: const Color(0xFF333333),
      child: StreamBuilder<QuerySnapshot>(
        stream: _firestoreService.getTimelinePostsStream(),
        builder: (context, snapshot) {
          if (!snapshot.hasData)
            return const Center(child: CircularProgressIndicator());
          if (snapshot.data!.docs.isEmpty)
            return const Center(
              child: Text("投稿がありません", style: TextStyle(color: Colors.grey)),
            );
          return ListView.builder(
            itemCount: snapshot.data!.docs.length,
            itemBuilder: (context, index) {
              var doc = snapshot.data!.docs[index];
              return PostCard(
                postId: doc.id,
                data: doc.data() as Map<String, dynamic>,
              );
            },
          );
        },
      ),
    );
  }
}
