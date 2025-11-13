import 'package:flutter/material.dart';

class PersonalDmTab extends StatelessWidget {
  const PersonalDmTab({super.key});

  @override
  Widget build(BuildContext context) {
    // ダミーのDMリスト
    return ListView(
      children: const [
        // ListTileはDM相手一人ひとりに対応します
        ListTile(
          leading: CircleAvatar(
            // ダミーアイコン
            child: Icon(Icons.person_outline),
          ),
          title: Text('User_A', style: TextStyle(color: Colors.white)),
          subtitle: Text('こんにちは！', style: TextStyle(color: Colors.grey)),
          trailing: Text('10:30', style: TextStyle(color: Colors.grey)),
        ),
        ListTile(
          leading: CircleAvatar(child: Icon(Icons.person_outline)),
          title: Text('User_B', style: TextStyle(color: Colors.white)),
          subtitle: Text('明日よろしくお願いします。', style: TextStyle(color: Colors.grey)),
          trailing: Text('9:15', style: TextStyle(color: Colors.grey)),
        ),
      ],
    );
  }
}
