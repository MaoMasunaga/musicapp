import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../../module/firestore_service.dart';
import '../setting/setting_screen.dart';

class MyDrawer extends StatelessWidget {
  const MyDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final FirestoreService firestoreService = FirestoreService();

    return Drawer(
      backgroundColor: const Color(0xFF29282D),
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          StreamBuilder<DocumentSnapshot>(
            stream: firestoreService.getCurrentUserStream(),
            builder: (context, snapshot) {
              String name = "ゲスト";
              String id = "";
              String? iconUrl;
              String following = "0";
              String followers = "0";

              if (snapshot.hasData && snapshot.data!.exists) {
                var data = snapshot.data!.data() as Map<String, dynamic>;
                name = data['displayName'] ?? '';
                id = data['username'] ?? '';
                iconUrl = data['iconUrl'];
                following = (data['followingCount'] ?? 0).toString();
                followers = (data['followerCount'] ?? 0).toString();
              }

              return UserAccountsDrawerHeader(
                decoration: const BoxDecoration(color: Colors.grey),
                accountName: Text(
                  name,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                accountEmail: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(id, style: const TextStyle(color: Colors.white70)),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Text(
                          "$following フォロー",
                          style: const TextStyle(fontSize: 12),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          "$followers フォロワー",
                          style: const TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                  ],
                ),
                currentAccountPicture: CircleAvatar(
                  backgroundImage:
                      (iconUrl != null && iconUrl.isNotEmpty)
                          ? NetworkImage(iconUrl)
                          : null,
                  child:
                      (iconUrl == null || iconUrl.isEmpty)
                          ? const Icon(Icons.person)
                          : null,
                ),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.settings, color: Colors.white),
            title: const Text('設定', style: TextStyle(color: Colors.white)),
            onTap:
                () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SettingScreen()),
                ),
          ),
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.white),
            title: const Text('ログアウト', style: TextStyle(color: Colors.white)),
            onTap: () async {
              await firestoreService.signOut();
              Navigator.pop(context);
            },
          ),
        ],
      ),
    );
  }
}
