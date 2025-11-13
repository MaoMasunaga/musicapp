import 'package:flutter/material.dart';

class FollowingListScreen extends StatelessWidget {
  const FollowingListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF29282D),
      appBar: AppBar(
        title: const Text('フォロー中'),
        backgroundColor: const Color(0xFF29282D),
        elevation: 0,
      ),
      body: ListView.builder(
        itemCount: 10, // ダミーのユーザー数
        itemBuilder: (context, index) {
          return ListTile(
            leading: const CircleAvatar(child: Icon(Icons.person_outline)),
            title: Text(
              'User_Following_$index',
              style: const TextStyle(color: Colors.white),
            ),
            subtitle: Text(
              '@following_user_$index',
              style: const TextStyle(color: Colors.grey),
            ),
            trailing: OutlinedButton(
              onPressed: () {
                /* フォロー解除処理 */
              },
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Colors.grey),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              child: const Text(
                'フォロー中',
                style: TextStyle(color: Colors.white, fontSize: 12),
              ),
            ),
          );
        },
      ),
    );
  }
}
