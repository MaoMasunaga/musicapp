import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart'; // ▼▼▼ この行を追加しました ▼▼▼
import '../../module/firestore_service.dart';

class LiveReportHubScreen extends StatefulWidget {
  const LiveReportHubScreen({super.key});
  @override
  State<LiveReportHubScreen> createState() => _LiveReportHubScreenState();
}

class _LiveReportHubScreenState extends State<LiveReportHubScreen> {
  final FirestoreService _service = FirestoreService();
  final _searchCtrl = TextEditingController();
  String _search = "";
  bool _myPosts = false;

  @override
  void initState() {
    super.initState();
    _searchCtrl.addListener(
      () => setState(() => _search = _searchCtrl.text.trim()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF29282D),
      appBar: AppBar(
        title: const Text('ライブ体験記'),
        backgroundColor: const Color(0xFF29282D),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed:
            () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CreateLiveReportScreen()),
            ),
        backgroundColor: Colors.orangeAccent,
        child: const Icon(Icons.edit, color: Colors.white),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8),
            child: TextField(
              controller: _searchCtrl,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                hintText: "アーティスト名で検索...",
                prefixIcon: Icon(Icons.search),
                filled: true,
                fillColor: Colors.grey,
              ),
            ),
          ),
          ToggleButtons(
            isSelected: [!_myPosts, _myPosts],
            onPressed: (i) => setState(() => _myPosts = i == 1),
            color: Colors.white,
            selectedColor: Colors.orange,
            fillColor: Colors.white24,
            children: const [
              Padding(padding: EdgeInsets.all(8), child: Text("検索")),
              Padding(padding: EdgeInsets.all(8), child: Text("自分の投稿")),
            ],
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream:
                  _myPosts
                      ? _service.getMyLiveReportsStream()
                      : _service.searchLiveReportsStream(_search),
              builder: (context, snapshot) {
                if (!snapshot.hasData)
                  return const Center(child: CircularProgressIndicator());
                return ListView.builder(
                  itemCount: snapshot.data!.docs.length,
                  itemBuilder: (context, index) {
                    var doc = snapshot.data!.docs[index];
                    var data = doc.data() as Map<String, dynamic>;
                    return GestureDetector(
                      onTap:
                          () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder:
                                  (_) => LiveReportDetailScreen(
                                    data: data,
                                    docId: doc.id,
                                  ),
                            ),
                          ),
                      child: Card(
                        color: const Color(0xFF333333),
                        margin: const EdgeInsets.all(8),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "${data['artistName']} - ${data['eventName']}",
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                data['report'] ?? '',
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: Colors.white70),
                              ),
                            ],
                          ),
                        ),
                      ),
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

class LiveReportDetailScreen extends StatelessWidget {
  final Map<String, dynamic> data;
  final String docId;
  const LiveReportDetailScreen({
    super.key,
    required this.data,
    required this.docId,
  });

  @override
  Widget build(BuildContext context) {
    final FirestoreService service = FirestoreService();
    bool isMe = data['creatorUid'] == service.currentUserId;
    List imgs = data['imageUrls'] ?? [];

    return Scaffold(
      backgroundColor: const Color(0xFF29282D),
      appBar: AppBar(
        title: const Text("レポート詳細"),
        backgroundColor: const Color(0xFF29282D),
        actions: [
          if (isMe) ...[
            IconButton(
              icon: const Icon(Icons.edit),
              onPressed:
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder:
                          (_) => CreateLiveReportScreen(
                            existingDoc: docId,
                            data: data,
                          ),
                    ),
                  ),
            ),
            IconButton(
              icon: const Icon(Icons.delete),
              onPressed: () {
                service.deleteLiveReport(docId);
                Navigator.pop(context);
              },
            ),
          ],
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "${data['artistName']} / ${data['eventName']}",
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              data['report'],
              style: const TextStyle(color: Colors.white, fontSize: 16),
            ),
            const SizedBox(height: 16),
            if (imgs.isNotEmpty)
              SizedBox(
                height: 200,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children:
                      imgs
                          .map<Widget>(
                            (u) => Padding(
                              padding: const EdgeInsets.all(4),
                              child: Image.network(u),
                            ),
                          )
                          .toList(),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class CreateLiveReportScreen extends StatefulWidget {
  final String? existingDoc;
  final Map<String, dynamic>? data;
  const CreateLiveReportScreen({super.key, this.existingDoc, this.data});
  @override
  State<CreateLiveReportScreen> createState() => _CreateLiveReportScreenState();
}

class _CreateLiveReportScreenState extends State<CreateLiveReportScreen> {
  final FirestoreService _service = FirestoreService();
  final _formKey = GlobalKey<FormState>();
  final _artistCtrl = TextEditingController();
  final _eventCtrl = TextEditingController();
  final _reportCtrl = TextEditingController();
  DateTime _date = DateTime.now();
  List<XFile> _images = [];
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    if (widget.data != null) {
      _artistCtrl.text = widget.data!['artistName'];
      _eventCtrl.text = widget.data!['eventName'];
      _reportCtrl.text = widget.data!['report'];
      _date = (widget.data!['eventDate'] as Timestamp).toDate();
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);

    List<String> urls = [];
    for (var i in _images) {
      urls.add(
        await _service.uploadImage(
          File(i.path),
          "reports/${DateTime.now().millisecondsSinceEpoch}",
        ),
      );
    }

    if (widget.existingDoc != null) {
      await _service.updateLiveReport(
        postId: widget.existingDoc!,
        artistName: _artistCtrl.text,
        eventName: _eventCtrl.text,
        eventDate: _date,
        report: _reportCtrl.text,
        imageUrls: urls.isNotEmpty ? urls : null,
      );
    } else {
      await _service.addLiveReport(
        artistName: _artistCtrl.text,
        eventName: _eventCtrl.text,
        eventDate: _date,
        report: _reportCtrl.text,
        imageUrls: urls,
      );
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF29282D),
      appBar: AppBar(
        title: const Text("体験記作成"),
        backgroundColor: const Color(0xFF29282D),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              _tf(_artistCtrl, 'アーティスト'),
              const SizedBox(height: 10),
              _tf(_eventCtrl, '公演名'),
              const SizedBox(height: 10),
              ListTile(
                title: Text(
                  "日付: ${DateFormat('yyyy/MM/dd').format(_date)}",
                  style: const TextStyle(color: Colors.white),
                ),
                tileColor: Colors.grey[800],
                onTap: () async {
                  final d = await showDatePicker(
                    context: context,
                    initialDate: _date,
                    firstDate: DateTime(2000),
                    lastDate: DateTime(2100),
                  );
                  if (d != null) setState(() => _date = d);
                },
              ),
              _tf(_reportCtrl, '本文', maxLines: 10),
              const SizedBox(height: 10),
              ElevatedButton.icon(
                onPressed: () async {
                  final l = await ImagePicker().pickMultiImage();
                  if (l.isNotEmpty) setState(() => _images.addAll(l));
                },
                icon: const Icon(Icons.image),
                label: const Text("画像追加"),
              ),
              const SizedBox(height: 20),
              if (_loading)
                const CircularProgressIndicator()
              else
                ElevatedButton(onPressed: _submit, child: const Text("投稿")),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tf(TextEditingController c, String l, {int maxLines = 1}) =>
      TextFormField(
        controller: c,
        maxLines: maxLines,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          labelText: l,
          filled: true,
          fillColor: Colors.grey[850],
        ),
      );
}
