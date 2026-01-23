import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../module/firestore_service.dart';

class PhotoAlbumHubScreen extends StatelessWidget {
  const PhotoAlbumHubScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final FirestoreService service = FirestoreService();
    return Scaffold(
      backgroundColor: const Color(0xFF29282D),
      appBar: AppBar(
        title: const Text('フォトアルバム'),
        backgroundColor: const Color(0xFF29282D),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed:
            () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CreatePhotoAlbumScreen()),
            ),
        backgroundColor: Colors.orangeAccent,
        child: const Icon(Icons.add_a_photo, color: Colors.white),
      ),
      body: StreamBuilder<QuerySnapshot>(
        // 自分のアルバムのみ取得するようにフィルタリング推奨
        stream: service.getPhotoAlbumsStream(),
        builder: (context, snapshot) {
          if (!snapshot.hasData)
            return const Center(child: CircularProgressIndicator());

          // クライアントサイドフィルタリング: 自分のIDと一致するものだけ表示
          var docs =
              snapshot.data!.docs.where((doc) {
                var data = doc.data() as Map<String, dynamic>;
                return data['creatorUid'] == service.currentUserId;
              }).toList();

          if (docs.isEmpty)
            return const Center(
              child: Text("アルバムがありません", style: TextStyle(color: Colors.grey)),
            );

          return GridView.builder(
            padding: const EdgeInsets.all(8),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              childAspectRatio: 0.8,
            ),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              var doc = docs[index];
              var data = doc.data() as Map<String, dynamic>;
              List images = data['imageUrls'] ?? [];
              return GestureDetector(
                onTap:
                    () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder:
                            (_) => PhotoAlbumDetailScreen(
                              data: data,
                              docId: doc.id,
                            ),
                      ),
                    ),
                child: Card(
                  color: Colors.grey[850],
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      Expanded(
                        child:
                            images.isNotEmpty
                                ? Image.network(
                                  images[0],
                                  fit: BoxFit.cover,
                                  width: double.infinity,
                                )
                                : Container(color: Colors.grey),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(8),
                        child: Text(
                          data['title'] ?? '',
                          style: const TextStyle(color: Colors.white),
                          maxLines: 1,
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
    );
  }
}

class PhotoAlbumDetailScreen extends StatelessWidget {
  final Map<String, dynamic> data;
  final String docId;
  const PhotoAlbumDetailScreen({
    super.key,
    required this.data,
    required this.docId,
  });

  @override
  Widget build(BuildContext context) {
    List images = data['imageUrls'] ?? [];
    final FirestoreService service = FirestoreService();
    bool isMe = data['creatorUid'] == service.currentUserId;

    return Scaffold(
      backgroundColor: const Color(0xFF29282D),
      appBar: AppBar(
        title: Text(data['title']),
        backgroundColor: const Color(0xFF29282D),
        actions: [
          if (isMe)
            IconButton(
              icon: const Icon(Icons.delete),
              onPressed: () {
                service.deletePhotoAlbum(docId);
                Navigator.pop(context);
              },
            ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (data['comment'] != null)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                data['comment'],
                style: const TextStyle(color: Colors.white, fontSize: 16),
              ),
            ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.all(8),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 4,
                mainAxisSpacing: 4,
              ),
              itemCount: images.length,
              itemBuilder:
                  (_, i) => GestureDetector(
                    onTap:
                        () => showDialog(
                          context: context,
                          builder:
                              (_) => Dialog(child: Image.network(images[i])),
                        ),
                    child: Image.network(images[i], fit: BoxFit.cover),
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class CreatePhotoAlbumScreen extends StatefulWidget {
  const CreatePhotoAlbumScreen({super.key});
  @override
  State<CreatePhotoAlbumScreen> createState() => _CreatePhotoAlbumScreenState();
}

class _CreatePhotoAlbumScreenState extends State<CreatePhotoAlbumScreen> {
  final FirestoreService _service = FirestoreService();
  final _titleCtrl = TextEditingController();
  final _commentCtrl = TextEditingController();
  List<XFile> _images = [];
  bool _loading = false;

  Future<void> _upload() async {
    if (_titleCtrl.text.isEmpty || _images.isEmpty) return;
    setState(() => _loading = true);
    List<String> urls = [];
    for (var i in _images) {
      // 一意なファイル名にするためタイムスタンプなどを付与
      urls.add(
        await _service.uploadImage(
          File(i.path),
          "albums/${DateTime.now().millisecondsSinceEpoch}_${i.name}",
        ),
      );
    }
    await _service.addPhotoAlbum(
      title: _titleCtrl.text,
      comment: _commentCtrl.text,
      imageUrls: urls,
    );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF29282D),
      appBar: AppBar(
        title: const Text('アルバム作成'),
        backgroundColor: const Color(0xFF29282D),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _titleCtrl,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                labelText: 'タイトル',
                filled: true,
                fillColor: Colors.grey,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: _commentCtrl,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                labelText: 'コメント',
                filled: true,
                fillColor: Colors.grey,
              ),
            ),
          ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.all(8),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
              ),
              itemCount: _images.length + 1,
              itemBuilder: (_, i) {
                if (i == _images.length)
                  return IconButton(
                    icon: const Icon(
                      Icons.add_photo_alternate,
                      color: Colors.white,
                    ),
                    onPressed: () async {
                      final list = await ImagePicker().pickMultiImage();
                      if (list.isNotEmpty) setState(() => _images.addAll(list));
                    },
                  );
                return Image.file(File(_images[i].path), fit: BoxFit.cover);
              },
            ),
          ),
          if (_loading) const LinearProgressIndicator(),
          ElevatedButton(onPressed: _upload, child: const Text("作成")),
        ],
      ),
    );
  }
}

