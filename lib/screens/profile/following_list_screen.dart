import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../../module/firestore_service.dart';
import 'profile_screen.dart';

class FollowingListScreen extends StatelessWidget {
  final String userId;
  const FollowingListScreen({super.key, required this.userId});

  @override
  Widget build(BuildContext context) {
    final FirestoreService service = FirestoreService();
    return Scaffold(
      backgroundColor: const Color(0xFF29282D),
      appBar: AppBar(
        title: const Text('フォロー中'),
        backgroundColor: const Color(0xFF29282D),
        elevation: 0,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: service.getFollowingListStream(userId),
        builder: (context, snapshot) {
          if (!snapshot.hasData)
            return const Center(child: CircularProgressIndicator());
          if (snapshot.data!.docs.isEmpty)
            return const Center(
              child: Text(
                "フォローしている人はいません",
                style: TextStyle(color: Colors.grey),
              ),
            );

          return ListView.builder(
            itemCount: snapshot.data!.docs.length,
            itemBuilder: (context, index) {
              String targetUid = snapshot.data!.docs[index].id;
              // ユーザーIDから詳細情報を取得
              return StreamBuilder<DocumentSnapshot>(
                stream: service.getUserStream(targetUid),
                builder: (context, userSnap) {
                  if (!userSnap.hasData) return const SizedBox();
                  if (!userSnap.data!.exists) return const SizedBox();
                  var userData = userSnap.data!.data() as Map<String, dynamic>;
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundImage:
                          userData['iconUrl'] != ""
                              ? NetworkImage(userData['iconUrl'])
                              : null,
                      child:
                          userData['iconUrl'] == ""
                              ? const Icon(Icons.person)
                              : null,
                    ),
                    title: Text(
                      userData['displayName'] ?? '名無し',
                      style: const TextStyle(color: Colors.white),
                    ),
                    subtitle: Text(
                      '@${userData['username']}',
                      style: const TextStyle(color: Colors.grey),
                    ),
                    onTap:
                        () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ProfileScreen(userId: targetUid),
                          ),
                        ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
