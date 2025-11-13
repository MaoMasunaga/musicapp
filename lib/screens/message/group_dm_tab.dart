import 'package:flutter/material.dart';

class GroupDmTab extends StatelessWidget {
  const GroupDmTab({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        // 1. グループを作成 項目
        ListTile(
          leading: Icon(Icons.group_add_outlined, color: Colors.grey[400]),
          title: Text(
            'グループを作成',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
          onTap: () {
            // グループ作成画面への遷移処理（ダミー）
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('グループ作成画面へ遷移します'),
                backgroundColor: Colors.grey[800],
                duration: Duration(seconds: 1),
              ),
            );
          },
        ),

        // 既存のグループDMリスト（ダミー）
        const ListTile(
          leading: CircleAvatar(child: Icon(Icons.groups_outlined)),
          title: Text('ミセスファン（東京）', style: TextStyle(color: Colors.white)),
          subtitle: Text(
            'User_C: 楽しみですね！',
            style: TextStyle(color: Colors.grey),
          ),
          trailing: Text('11:00', style: TextStyle(color: Colors.grey)),
        ),
        const ListTile(
          leading: CircleAvatar(child: Icon(Icons.groups_outlined)),
          title: Text('グッズ交換グループ', style: TextStyle(color: Colors.white)),
          subtitle: Text('User_D: 譲ります。', style: TextStyle(color: Colors.grey)),
          trailing: Text('昨日', style: TextStyle(color: Colors.grey)),
        ),
      ],
    );
  }
}
