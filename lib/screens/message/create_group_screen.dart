import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../../module/firestore_service.dart'; // FirestoreServiceをインポート
import 'chat_screen.dart'; // ChatScreenをインポート

class CreateGroupScreen extends StatefulWidget {
  const CreateGroupScreen({super.key});

  @override
  State<CreateGroupScreen> createState() => _CreateGroupScreenState();
}

class _CreateGroupScreenState extends State<CreateGroupScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final TextEditingController _groupNameController = TextEditingController();

  // 選択されたメンバーを管理
  Map<String, String> _selectedMembers = {}; // Key: UID, Value: DisplayName
  bool _isLoading = false;

  @override
  void dispose() {
    _groupNameController.dispose();
    super.dispose();
  }

  /// グループ作成処理
  Future<void> _createGroup() async {
    if (_groupNameController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('グループ名を入力してください'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    if (_selectedMembers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('メンバーを1人以上選択してください'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    String result = await _firestoreService.createGroupChat(
      groupName: _groupNameController.text,
      memberUids: _selectedMembers.keys.toList(),
      memberNames: _selectedMembers.values.toList(),
    );

    setState(() {
      _isLoading = false;
    });

    if (mounted) {
      if (!result.startsWith("error:")) {
        // 成功（resultは chatRoomId）
        Navigator.pop(context); // この画面を閉じる
        // 新しく作成したチャット画面に遷移
        Navigator.push(
          context,
          MaterialPageRoute(
            builder:
                (context) => ChatScreen(
                  chatRoomId: result,
                  receiverName: _groupNameController.text, // AppBarにグループ名を表示
                ),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('エラー: $result'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF29282D),
      appBar: AppBar(
        title: const Text('グループを作成'),
        backgroundColor: const Color(0xFF29282D),
        elevation: 0,
        actions: [
          _isLoading
              ? const Padding(
                padding: EdgeInsets.all(16.0),
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                ),
              )
              : IconButton(
                icon: const Icon(Icons.check),
                onPressed: _createGroup,
              ),
        ],
      ),
      body: Column(
        children: [
          // グループ名入力
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _groupNameController,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText: 'グループ名',
                labelStyle: TextStyle(color: Colors.grey[400]),
                prefixIcon: Icon(
                  Icons.group_work_outlined,
                  color: Colors.grey[400],
                ),
                filled: true,
                fillColor: Colors.grey[850],
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 8.0,
            ),
            child: Text(
              'メンバーを選択 (${_selectedMembers.length}人)',
              style: TextStyle(color: Colors.grey[400]),
            ),
          ),

          // ユーザー一覧
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _firestoreService.getAllUsersStream(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return Center(
                    child: Text(
                      '他のユーザーが見つかりません',
                      style: TextStyle(color: Colors.grey[500]),
                    ),
                  );
                }

                return ListView.builder(
                  itemCount: snapshot.data!.docs.length,
                  itemBuilder: (context, index) {
                    var doc = snapshot.data!.docs[index];
                    var data = doc.data() as Map<String, dynamic>;
                    String uid = doc.id;
                    String name = data['displayName'] ?? '不明';
                    bool isSelected = _selectedMembers.containsKey(uid);

                    return CheckboxListTile(
                      title: Text(
                        name,
                        style: const TextStyle(color: Colors.white),
                      ),
                      subtitle: Text(
                        data['username'] ?? '',
                        style: TextStyle(color: Colors.grey[400]),
                      ),
                      value: isSelected,
                      onChanged: (bool? value) {
                        setState(() {
                          if (value == true) {
                            _selectedMembers[uid] = name; // 追加
                          } else {
                            _selectedMembers.remove(uid); // 削除
                          }
                        });
                      },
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
