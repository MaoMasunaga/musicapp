import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart'; // 日付フォーマット
import '../../module/firestore_service.dart';
import '../profile/profile_screen.dart'; // プロフィール画面へ遷移

class ChatScreen extends StatefulWidget {
  final String chatRoomId;
  final String receiverName;
  final bool isGroup; // グループかどうか

  const ChatScreen({
    super.key,
    required this.chatRoomId,
    required this.receiverName,
    this.isGroup = false, // デフォルトfalse
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final TextEditingController _ctrl = TextEditingController();
  final ScrollController _scroll = ScrollController();

  void _send() {
    if (_ctrl.text.trim().isEmpty) return;
    _firestoreService.sendMessage(widget.chatRoomId, _ctrl.text);
    _ctrl.clear();
  }

  // 画像送信
  Future<void> _sendImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked != null) {
      // まずStorageにアップロード
      String url = await _firestoreService.uploadImage(
        File(picked.path),
        'chat_images/${DateTime.now().millisecondsSinceEpoch}_${picked.name}',
      );
      // URL付きでメッセージ送信
      await _firestoreService.sendMessage(widget.chatRoomId, "", imageUrl: url);
    }
  }

  // グループ画像変更
  Future<void> _changeGroupImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked != null) {
      String url = await _firestoreService.uploadImage(
        File(picked.path),
        'group_images/${widget.chatRoomId}.jpg',
      );
      await _firestoreService.updateGroupImage(widget.chatRoomId, url);
    }
  }

  // 削除ダイアログ
  void _confirmDelete(String messageId, bool isMyMsg) {
    if (!isMyMsg) return;
    showDialog(
      context: context,
      builder:
          (_) => AlertDialog(
            title: const Text("削除しますか？"),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("キャンセル"),
              ),
              TextButton(
                onPressed: () async {
                  Navigator.pop(context);
                  await _firestoreService.deleteMessage(
                    widget.chatRoomId,
                    messageId,
                  );
                },
                child: const Text("削除", style: TextStyle(color: Colors.red)),
              ),
            ],
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF29282D),
      appBar: AppBar(
        title: Text(widget.receiverName),
        backgroundColor: const Color(0xFF29282D),
        actions: [
          if (widget.isGroup)
            IconButton(
              icon: const Icon(Icons.image),
              onPressed: _changeGroupImage,
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _firestoreService.getMessagesStream(widget.chatRoomId),
              builder: (context, snapshot) {
                if (!snapshot.hasData)
                  return const Center(child: CircularProgressIndicator());

                // 既読処理 (開いた時点で既読にする簡易実装)
                _firestoreService.markChatAsRead(widget.chatRoomId);

                return ListView.builder(
                  controller: _scroll,
                  itemCount: snapshot.data!.docs.length,
                  itemBuilder: (context, index) {
                    var doc = snapshot.data!.docs[index];
                    var d = doc.data() as Map<String, dynamic>;
                    bool isMe =
                        d['senderId'] == _firestoreService.currentUserId;
                    bool isDeleted = d['isDeleted'] ?? false;

                    var sentAt = d['sentAt'] as Timestamp?;
                    String timeString =
                        sentAt != null
                            ? DateFormat('HH:mm').format(sentAt.toDate())
                            : '';

                    return GestureDetector(
                      onLongPress: () => _confirmDelete(doc.id, isMe),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        child: Row(
                          mainAxisAlignment:
                              isMe
                                  ? MainAxisAlignment.end
                                  : MainAxisAlignment.start,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            if (!isMe) ...[
                              GestureDetector(
                                onTap:
                                    () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder:
                                            (_) => ProfileScreen(
                                              userId: d['senderId'],
                                            ),
                                      ),
                                    ),
                                child: CircleAvatar(
                                  radius: 16,
                                  backgroundImage:
                                      d['senderIconUrl'] != ""
                                          ? NetworkImage(d['senderIconUrl'])
                                          : null,
                                  child:
                                      d['senderIconUrl'] == ""
                                          ? const Icon(Icons.person, size: 16)
                                          : null,
                                ),
                              ),
                              const SizedBox(width: 8),
                            ],
                            Column(
                              crossAxisAlignment:
                                  isMe
                                      ? CrossAxisAlignment.end
                                      : CrossAxisAlignment.start,
                              children: [
                                if (!isMe)
                                  Padding(
                                    padding: const EdgeInsets.only(
                                      left: 4,
                                      bottom: 2,
                                    ),
                                    child: Text(
                                      d['senderName'] ?? '',
                                      style: const TextStyle(
                                        color: Colors.grey,
                                        fontSize: 10,
                                      ),
                                    ),
                                  ),

                                if (d['imageUrl'] != null && !isDeleted)
                                  Container(
                                    margin: const EdgeInsets.only(bottom: 4),
                                    constraints: const BoxConstraints(
                                      maxWidth: 200,
                                      maxHeight: 200,
                                    ),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(12),
                                      child: Image.network(
                                        d['imageUrl'],
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                  ),

                                if (d['text'] != null &&
                                        (d['text'] as String).isNotEmpty ||
                                    isDeleted)
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color:
                                          isDeleted
                                              ? Colors.grey[800]
                                              : (isMe
                                                  ? Colors.orangeAccent
                                                  : Colors.grey[700]),
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: Text(
                                      isDeleted ? "メッセージは削除されました" : d['text'],
                                      style: TextStyle(
                                        color:
                                            isDeleted
                                                ? Colors.grey
                                                : (isMe
                                                    ? Colors.black
                                                    : Colors.white),
                                        fontStyle:
                                            isDeleted
                                                ? FontStyle.italic
                                                : FontStyle.normal,
                                      ),
                                    ),
                                  ),
                                Padding(
                                  padding: const EdgeInsets.only(
                                    top: 2,
                                    right: 4,
                                    left: 4,
                                  ),
                                  child: Text(
                                    timeString,
                                    style: const TextStyle(
                                      color: Colors.grey,
                                      fontSize: 10,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.image, color: Colors.grey),
                  onPressed: _sendImage,
                ),
                Expanded(
                  child: TextField(
                    controller: _ctrl,
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(
                      hintText: "メッセージ...",
                      hintStyle: TextStyle(color: Colors.grey),
                      filled: true,
                      fillColor: Colors.grey,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.all(Radius.circular(20)),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.send, color: Colors.orange),
                  onPressed: _send,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
