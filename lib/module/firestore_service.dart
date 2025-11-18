import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FirestoreService {
  // Firebaseのインスタンスを取得
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// ユーザーID（uid）を取得する
  String? get currentUserId => _auth.currentUser?.uid;

  // 1. ユーザー名（@user_id）の重複チェック
  Future<bool> isUsernameAvailable(String username) async {
    final doc = await _firestore.collection('usernames').doc(username).get();
    return !doc.exists;
  }

  // 2. 新規アカウント作成
  Future<String> createUserAccount({
    required String email,
    required String password,
    required String username,
    required String displayName,
    required String bio,
  }) async {
    try {
      UserCredential userCredential = await _auth
          .createUserWithEmailAndPassword(email: email, password: password);

      String uid = userCredential.user!.uid;

      Map<String, dynamic> userData = {
        'uid': uid,
        'username': username,
        'displayName': displayName,
        'email': email,
        'bio': bio,
        'iconUrl': '',
        'headerUrl': '',
        'favoriteSong': {},
        'followingCount': 0,
        'followerCount': 0,
        'createdAt': FieldValue.serverTimestamp(),
      };

      Map<String, dynamic> usernameData = {'uid': uid};

      WriteBatch batch = _firestore.batch();

      DocumentReference userDocRef = _firestore.collection('users').doc(uid);
      DocumentReference usernameDocRef = _firestore
          .collection('usernames')
          .doc(username);

      batch.set(userDocRef, userData);
      batch.set(usernameDocRef, usernameData);

      await batch.commit();

      return "success";
    } on FirebaseAuthException catch (e) {
      return e.message ?? "FirebaseAuthエラー";
    } catch (e) {
      return e.toString();
    }
  }

  // 3. ログイン・ログアウト
  Future<String> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      await _auth.signInWithEmailAndPassword(email: email, password: password);
      return "success";
    } on FirebaseAuthException catch (e) {
      return e.message ?? "ログインエラー";
    }
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }

  // (フォローなどのスタブ)
  Future<void> followUser(String targetUserId) async {
    if (currentUserId == null) return;
  }

  // --- 6. 参加予定ライブの追加 ---
  Future<String> addScheduledLive({
    required String artistName,
    required String eventName,
    required String venueName,
    required DateTime eventDate,
  }) async {
    if (currentUserId == null) return "ログインしていません";

    try {
      await _firestore
          .collection('users')
          .doc(currentUserId)
          .collection('scheduled_lives')
          .add({
            'artistName': artistName,
            'eventName': eventName,
            'venueName': venueName,
            'eventDate': Timestamp.fromDate(eventDate),
            'createdAt': FieldValue.serverTimestamp(),
          });
      return "success";
    } catch (e) {
      return e.toString();
    }
  }

  // --- 7. 参加予定ライブの一覧を取得 (リアルタイム) ---
  Stream<QuerySnapshot> getScheduledLivesStream() {
    if (currentUserId == null) {
      return Stream.empty();
    }
    return _firestore
        .collection('users')
        .doc(currentUserId)
        .collection('scheduled_lives')
        .orderBy('eventDate', descending: false)
        .snapshots();
  }

  // --- 8. 参加予定ライブを削除 ---
  Future<void> deleteScheduledLive(String liveDocId) async {
    if (currentUserId == null) return;

    await _firestore
        .collection('users')
        .doc(currentUserId)
        .collection('scheduled_lives')
        .doc(liveDocId)
        .delete();
  }

  // --- 9. セットリストの追加 ---
  Future<String> addSetlist({
    required String artistName,
    required String eventName,
    required String venueName,
    required DateTime eventDate,
    required List<String> songs,
  }) async {
    if (currentUserId == null) return "ログインしていません";

    try {
      DocumentSnapshot userDoc =
          await _firestore.collection('users').doc(currentUserId).get();
      if (!userDoc.exists || userDoc.data() == null) {
        return "エラー: ユーザープロフィールが見つかりません。";
      }

      final userData = userDoc.data() as Map<String, dynamic>;
      String username = userData['username'] ?? '';

      await _firestore.collection('setlists').add({
        'artistName': artistName,
        'eventName': eventName,
        'venueName': venueName,
        'eventDate': Timestamp.fromDate(eventDate),
        'songs': songs,
        'creatorUid': currentUserId,
        'creatorUsername': username,
        'createdAt': FieldValue.serverTimestamp(),
      });
      return "success";
    } catch (e) {
      return e.toString();
    }
  }

  // --- 10. セットリストの一覧を取得 (リアルタイム) ---
  Stream<QuerySnapshot> getRecentSetlistsStream() {
    return _firestore
        .collection('setlists')
        .orderBy('createdAt', descending: true)
        .limit(20)
        .snapshots();
  }

  // --- 11. セットリストの検索 (アーティスト名) ---
  Stream<QuerySnapshot> searchSetlistsStream(String searchTerm) {
    if (searchTerm.isEmpty) {
      return Stream.empty();
    }
    return _firestore
        .collection('setlists')
        .where('artistName', isGreaterThanOrEqualTo: searchTerm)
        .where('artistName', isLessThanOrEqualTo: '$searchTerm\uf8ff')
        .orderBy('artistName')
        .orderBy('eventDate', descending: true)
        .snapshots();
  }

  // --- 12. 自分のセットリスト一覧を取得 (リアルタイム) ---
  Stream<QuerySnapshot> getMySetlistsStream() {
    if (currentUserId == null) {
      return Stream.empty();
    }
    return _firestore
        .collection('setlists')
        .where('creatorUid', isEqualTo: currentUserId)
        .orderBy('eventDate', descending: true)
        .snapshots();
  }

  // --- 13. セットリストの削除 ---
  Future<String> deleteSetlist(String setlistId) async {
    if (currentUserId == null) return "ログインしていません";

    try {
      DocumentReference docRef = _firestore
          .collection('setlists')
          .doc(setlistId);
      DocumentSnapshot doc = await docRef.get();

      if (!doc.exists) return "ドキュメントが存在しません";
      var data = doc.data() as Map<String, dynamic>;

      if (data['creatorUid'] == currentUserId) {
        await docRef.delete();
        return "success";
      } else {
        return "削除権限がありません";
      }
    } catch (e) {
      return e.toString();
    }
  }

  // --- 14. セットリストの更新 ---
  Future<String> updateSetlist({
    required String setlistId,
    required String artistName,
    required String eventName,
    required String venueName,
    required DateTime eventDate,
    required List<String> songs,
  }) async {
    if (currentUserId == null) return "ログインしていません";

    try {
      DocumentReference docRef = _firestore
          .collection('setlists')
          .doc(setlistId);
      DocumentSnapshot doc = await docRef.get();

      if (!doc.exists) return "ドキュメントが存在しません";
      var data = doc.data() as Map<String, dynamic>;

      if (data['creatorUid'] != currentUserId) {
        return "編集権限がありません";
      }

      await docRef.update({
        'artistName': artistName,
        'eventName': eventName,
        'venueName': venueName,
        'eventDate': Timestamp.fromDate(eventDate),
        'songs': songs,
      });
      return "success";
    } catch (e) {
      return e.toString();
    }
  }

  // --- 15. グッズ交換の投稿 ---
  Future<String> addGoodsPost({
    required String venueName,
    required String giveItemName,
    required String giveItemType,
    required String getItemName,
    required String getItemType,
  }) async {
    if (currentUserId == null) return "ログインしていません";

    try {
      DocumentSnapshot userDoc =
          await _firestore.collection('users').doc(currentUserId).get();
      if (!userDoc.exists || userDoc.data() == null) {
        return "エラー: ユーザープロフィールが見つかりません。";
      }
      final userData = userDoc.data() as Map<String, dynamic>;
      String username = userData['username'] ?? '不明なユーザー';

      await _firestore.collection('goods_posts').add({
        'venueName': venueName,
        'giveItemName': giveItemName,
        'giveItemType': giveItemType,
        'getItemName': getItemName,
        'getItemType': getItemType,
        'creatorUid': currentUserId,
        'creatorUsername': username,
        'createdAt': FieldValue.serverTimestamp(),
        'status': 'active',
      });
      return "success";
    } catch (e) {
      return e.toString();
    }
  }

  // --- 16. グッズ交換の検索 (会場名) ---
  Stream<QuerySnapshot> getGoodsPostsStream(String venueSearchTerm) {
    if (venueSearchTerm.isEmpty) {
      return Stream.empty();
    }

    return _firestore
        .collection('goods_posts')
        .where('venueName', isGreaterThanOrEqualTo: venueSearchTerm)
        .where('venueName', isLessThanOrEqualTo: '$venueSearchTerm\uf8ff')
        .orderBy('venueName')
        .orderBy('status', descending: false)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  // --- 17. グッズ交換のマッチングを希望する ---
  Future<String> requestGoodsMatch(String postId) async {
    if (currentUserId == null) return "ログインしていません";

    try {
      DocumentSnapshot userDoc =
          await _firestore.collection('users').doc(currentUserId).get();
      if (!userDoc.exists) return "ユーザープロフィールが見つかりません";
      final username =
          (userDoc.data() as Map<String, dynamic>)['username'] ?? '';

      await _firestore
          .collection('goods_posts')
          .doc(postId)
          .collection('requests')
          .doc(currentUserId)
          .set({
            'requesterUsername': username,
            'status': 'pending',
            'requestedAt': FieldValue.serverTimestamp(),
          });
      return "success";
    } catch (e) {
      return e.toString();
    }
  }

  // --- 18. マッチング希望者の一覧を取得する (リアルタイム) ---
  Stream<QuerySnapshot> getGoodsMatchRequestsStream(String postId) {
    return _firestore
        .collection('goods_posts')
        .doc(postId)
        .collection('requests')
        .where('status', isEqualTo: 'pending')
        .snapshots();
  }

  // --- 19. マッチングを承認し、チャットルームIDを返す (重複削除済み) ---
  Future<String> approveGoodsMatch(String postId, String requesterUid) async {
    if (currentUserId == null) return "error:ログインしていません";

    try {
      WriteBatch batch = _firestore.batch();

      DocumentReference postRef = _firestore
          .collection('goods_posts')
          .doc(postId);
      batch.update(postRef, {'status': 'fulfilled'});

      DocumentReference requestRef = _firestore
          .collection('goods_posts')
          .doc(postId)
          .collection('requests')
          .doc(requesterUid);
      batch.update(requestRef, {'status': 'approved'});

      await batch.commit();

      String chatRoomId = await getOrCreateIndividualChat(requesterUid);
      return chatRoomId; // "success" の代わりに chatRoomId を返す
    } catch (e) {
      return "error:${e.toString()}";
    }
  }

  // --- 20. 1対1のチャットルームを作成（または取得）---
  Future<String> getOrCreateIndividualChat(String otherUserId) async {
    if (currentUserId == null) throw Exception("ログインしていません");

    QuerySnapshot existingChat =
        await _firestore
            .collection('chat_rooms')
            .where('isGroup', isEqualTo: false)
            .where('members', arrayContains: currentUserId)
            .get();

    String? existingRoomId;
    for (var doc in existingChat.docs) {
      var members = List<String>.from(doc['members']);
      if (members.contains(otherUserId)) {
        existingRoomId = doc.id;
        break;
      }
    }

    if (existingRoomId != null) {
      return existingRoomId;
    } else {
      DocumentSnapshot userDoc =
          await _firestore.collection('users').doc(currentUserId).get();
      String myName =
          (userDoc.data() as Map<String, dynamic>)['displayName'] ?? '不明';

      DocumentSnapshot otherUserDoc =
          await _firestore.collection('users').doc(otherUserId).get();
      String otherName =
          (otherUserDoc.data() as Map<String, dynamic>)['displayName'] ?? '不明';

      DocumentReference newChatRoomRef = await _firestore
          .collection('chat_rooms')
          .add({
            'isGroup': false,
            'members': [currentUserId, otherUserId],
            'memberNames': [myName, otherName],
            'lastMessage': 'チャットが開始されました',
            'lastMessageAt': FieldValue.serverTimestamp(),
          });

      return newChatRoomRef.id;
    }
  }

  // --- 21. メッセージを送信する ---
  Future<void> sendMessage(String chatRoomId, String text) async {
    if (currentUserId == null) return;

    DocumentSnapshot userDoc =
        await _firestore.collection('users').doc(currentUserId).get();
    String myUsername =
        (userDoc.data() as Map<String, dynamic>)['username'] ?? '';

    var timestamp = FieldValue.serverTimestamp();

    await _firestore
        .collection('chat_rooms')
        .doc(chatRoomId)
        .collection('messages')
        .add({
          'senderId': currentUserId,
          'senderUsername': myUsername,
          'text': text,
          'sentAt': timestamp,
        });

    await _firestore.collection('chat_rooms').doc(chatRoomId).update({
      'lastMessage': text,
      'lastMessageAt': timestamp,
      'lastMessageSender': myUsername,
    });
  }

  // --- 22. 自分のチャットルーム一覧を取得 (リアルタイム) ---
  Stream<QuerySnapshot> getChatRoomsStream() {
    if (currentUserId == null) return Stream.empty();

    return _firestore
        .collection('chat_rooms')
        .where('members', arrayContains: currentUserId)
        .orderBy('lastMessageAt', descending: true)
        .snapshots();
  }

  // --- 23. 特定のチャットのメッセージ一覧を取得 (リアルタイム) ---
  Stream<QuerySnapshot> getMessagesStream(String chatRoomId) {
    return _firestore
        .collection('chat_rooms')
        .doc(chatRoomId)
        .collection('messages')
        .orderBy('sentAt', descending: false)
        .snapshots();
  }

  // --- 24. ユーザー一覧を取得 (グループ作成用) ---
  Stream<QuerySnapshot> getAllUsersStream() {
    if (currentUserId == null) return Stream.empty();

    return _firestore
        .collection('users')
        .where('uid', isNotEqualTo: currentUserId) // 自分以外
        .snapshots();
  }

  // --- 25. グループチャットを作成 ---
  Future<String> createGroupChat({
    required String groupName,
    required List<String> memberUids,
    required List<String> memberNames,
  }) async {
    if (currentUserId == null) throw Exception("ログインしていません");

    try {
      DocumentSnapshot userDoc =
          await _firestore.collection('users').doc(currentUserId).get();
      String myName =
          (userDoc.data() as Map<String, dynamic>)['displayName'] ?? '不明';

      final allMemberUids = [currentUserId, ...memberUids];
      final allMemberNames = [myName, ...memberNames];

      DocumentReference newChatRoomRef = await _firestore
          .collection('chat_rooms')
          .add({
            'isGroup': true,
            'groupName': groupName,
            'members': allMemberUids,
            'memberNames': allMemberNames,
            'lastMessage': 'グループが作成されました',
            'lastMessageAt': FieldValue.serverTimestamp(),
          });

      return newChatRoomRef.id;
    } catch (e) {
      return "error:${e.toString()}";
    }
  }

  // --- 26. 自分のプロフィール情報を取得 (リアルタイム) ---
  Stream<DocumentSnapshot> getCurrentUserStream() {
    if (currentUserId == null) {
      return Stream.empty();
    }

    return _firestore.collection('users').doc(currentUserId).snapshots();
  }

  // --- 20. 自分のグッズ投稿一覧を取得 (リアルタイム) ---
  Stream<QuerySnapshot> getMyGoodsPostsStream() {
    if (currentUserId == null) return Stream.empty();

    // 1. 自分のUIDで絞り込み
    // 2. status (成立) で並べ替え (active が先)
    // 3. createdAt (作成日) で並べ替え
    return _firestore
        .collection('goods_posts')
        .where('creatorUid', isEqualTo: currentUserId)
        .orderBy('status', descending: false)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  // --- 21. グッズ交換の投稿を更新 ---
  Future<String> updateGoodsPost({
    required String postId,
    required String venueName,
    required String giveItemName,
    required String giveItemType,
    required String getItemName,
    required String getItemType,
  }) async {
    if (currentUserId == null) return "ログインしていません";

    try {
      DocumentReference docRef = _firestore
          .collection('goods_posts')
          .doc(postId);
      DocumentSnapshot doc = await docRef.get();
      if (!doc.exists) return "投稿が存在しません";

      // 念のためサーバー側でも本人確認
      var data = doc.data() as Map<String, dynamic>;
      if (data['creatorUid'] != currentUserId) {
        return "編集権限がありません";
      }

      // 投稿を更新
      await docRef.update({
        'venueName': venueName,
        'giveItemName': giveItemName,
        'giveItemType': giveItemType,
        'getItemName': getItemName,
        'getItemType': getItemType,
      });
      return "success";
    } catch (e) {
      return e.toString();
    }
  }

  // --- 22. グッズ交換の投稿を削除 ---
  Future<String> deleteGoodsPost(String postId) async {
    if (currentUserId == null) return "ログインしていません";

    try {
      DocumentReference docRef = _firestore
          .collection('goods_posts')
          .doc(postId);
      DocumentSnapshot doc = await docRef.get();
      if (!doc.exists) return "投稿が存在しません";

      var data = doc.data() as Map<String, dynamic>;
      if (data['creatorUid'] != currentUserId) {
        return "削除権限がありません";
      }

      // TODO: サブコレクション 'requests' の削除処理 (バッチ処理)
      // (このまま delete() すると、サブコレクションは残ってしまいますが、
      //  まずはメインの投稿削除を実装します)
      await docRef.delete();
      return "success";
    } catch (e) {
      return e.toString();
    }
  }
}
