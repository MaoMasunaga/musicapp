import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../module/firestore_service.dart';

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

                    return GestureDetector(
                      onLongPress: () => _confirmDelete(doc.id, isMe),
                      child: Container(
                        alignment:
                            isMe ? Alignment.centerRight : Alignment.centerLeft,
                        padding: const EdgeInsets.all(8),
                        child: Column(
                          crossAxisAlignment:
                              isMe
                                  ? CrossAxisAlignment.end
                                  : CrossAxisAlignment.start,
                          children: [
                            if (!isMe) ...[
                              Row(
                                children: [
                                  CircleAvatar(
                                    radius: 10,
                                    backgroundImage:
                                        d['senderIconUrl'] != ""
                                            ? NetworkImage(d['senderIconUrl'])
                                            : null,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    d['senderName'],
                                    style: const TextStyle(
                                      color: Colors.grey,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                            Container(
                              margin: const EdgeInsets.only(top: 4),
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
                Expanded(
                  child: TextField(
                    controller: _ctrl,
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(
                      hintText: "メッセージ...",
                      hintStyle: TextStyle(color: Colors.grey),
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
