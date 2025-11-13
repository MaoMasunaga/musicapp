import 'package:flutter/material.dart';

class FollowersListScreen extends StatelessWidget {
  const FollowersListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF29282D),
      appBar: AppBar(
        title: const Text('フォロワー'),
        backgroundColor: const Color(0xFF29282D),
        elevation: 0,
      ),
      body: ListView.builder(
        itemCount: 10, // ダミーのユーザー数
        itemBuilder: (context, index) {
          return ListTile(
            leading: const CircleAvatar(child: Icon(Icons.person_outline)),
            title: Text(
              'User_Follower_$index',
              style: const TextStyle(color: Colors.white),
            ),
            subtitle: Text(
              '@follower_user_$index',
              style: const TextStyle(color: Colors.grey),
            ),
            // フォローバックしてない場合のボタン（ダミー）
            trailing: OutlinedButton(
              onPressed: () {
                /* フォローバック処理 */
              },
              style: OutlinedButton.styleFrom(
                backgroundColor: Colors.white, // フォローボタンは白
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              child: const Text(
                'フォロー',
                style: TextStyle(
                  color: Colors.black,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
