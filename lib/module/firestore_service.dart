import 'dart:io'; // File型
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart'; // Storage

class FirestoreService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  /// ユーザーID（uid）を取得する
  String? get currentUserId => _auth.currentUser?.uid;

  // ==========================================
  // 1. 認証・アカウント・ユーザー検索関連
  // ==========================================

  // ユーザー名（@user_id）の重複チェック
  Future<bool> isUsernameAvailable(String username) async {
    final doc = await _firestore.collection('usernames').doc(username).get();
    return !doc.exists;
  }

  // 新規アカウント作成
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

  // ログイン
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

  // ログアウト
  Future<void> signOut() async {
    await _auth.signOut();
  }

  // 自分のプロフィール情報を取得 (リアルタイム)
  Stream<DocumentSnapshot> getCurrentUserStream() {
    if (currentUserId == null) {
      return Stream.empty();
    }
    return _firestore.collection('users').doc(currentUserId).snapshots();
  }

  // 指定したユーザーのプロフィールを取得
  Stream<DocumentSnapshot> getUserStream(String uid) {
    return _firestore.collection('users').doc(uid).snapshots();
  }

  // プロフィール情報の更新
  Future<String> updateUserProfile({
    required String displayName,
    required String bio,
    required String? iconUrl,
    required String? headerUrl,
    required String favoriteSong,
  }) async {
    if (currentUserId == null) return "ログインしていません";

    try {
      Map<String, dynamic> updateData = {
        'displayName': displayName,
        'bio': bio,
        'favoriteSong.trackName': favoriteSong,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (iconUrl != null) updateData['iconUrl'] = iconUrl;
      if (headerUrl != null) updateData['headerUrl'] = headerUrl;

      await _firestore
          .collection('users')
          .doc(currentUserId)
          .update(updateData);
      return "success";
    } catch (e) {
      return e.toString();
    }
  }

  // 画像をアップロードしてURLを取得
  Future<String> uploadImage(File file, String path) async {
    try {
      final ref = _storage.ref().child(path);
      await ref.putFile(file);
      return await ref.getDownloadURL();
    } catch (e) {
      print("画像アップロードエラー: $e");
      throw Exception("画像のアップロードに失敗しました");
    }
  }

  // ユーザー検索 (前方一致)
  Stream<QuerySnapshot> searchUsersStream(String query) {
    if (query.isEmpty) return Stream.empty();
    return _firestore
        .collection('users')
        .where('username', isGreaterThanOrEqualTo: query)
        .where('username', isLessThanOrEqualTo: '$query\uf8ff')
        .snapshots();
  }

  // ユーザー一覧 (グループ作成用)
  Stream<QuerySnapshot> getAllUsersStream() {
    if (currentUserId == null) return Stream.empty();
    return _firestore
        .collection('users')
        .where('uid', isNotEqualTo: currentUserId)
        .snapshots();
  }

  // ==========================================
  // 2. フォロー・ブロック・通知関連
  // ==========================================

  // フォローする / フォロー解除する (トグル) + 通知
  Future<void> toggleFollow(String targetUid) async {
    if (currentUserId == null) return;

    DocumentReference followingRef = _firestore
        .collection('users')
        .doc(currentUserId)
        .collection('following')
        .doc(targetUid);

    DocumentSnapshot doc = await followingRef.get();

    WriteBatch batch = _firestore.batch();

    if (doc.exists) {
      // 解除
      batch.delete(followingRef);
      batch.delete(
        _firestore
            .collection('users')
            .doc(targetUid)
            .collection('followers')
            .doc(currentUserId),
      );

      batch.update(_firestore.collection('users').doc(currentUserId), {
        'followingCount': FieldValue.increment(-1),
      });
      batch.update(_firestore.collection('users').doc(targetUid), {
        'followerCount': FieldValue.increment(-1),
      });
    } else {
      // 登録
      batch.set(followingRef, {'createdAt': FieldValue.serverTimestamp()});
      batch.set(
        _firestore
            .collection('users')
            .doc(targetUid)
            .collection('followers')
            .doc(currentUserId),
        {'createdAt': FieldValue.serverTimestamp()},
      );

      batch.update(_firestore.collection('users').doc(currentUserId), {
        'followingCount': FieldValue.increment(1),
      });
      batch.update(_firestore.collection('users').doc(targetUid), {
        'followerCount': FieldValue.increment(1),
      });

      // 通知を送る (非同期)
      _firestore.collection('users').doc(currentUserId).get().then((userDoc) {
        final userData = userDoc.data() as Map<String, dynamic>;
        _sendNotification(
          targetUid: targetUid,
          type: 'follow',
          userData: userData,
        );
      });
    }
    await batch.commit();
  }

  // フォロー状態を確認
  Stream<bool> isFollowingStream(String targetUid) {
    if (currentUserId == null) return Stream.value(false);
    return _firestore
        .collection('users')
        .doc(currentUserId)
        .collection('following')
        .doc(targetUid)
        .snapshots()
        .map((doc) => doc.exists);
  }

  // フォロー中の一覧を取得
  Stream<QuerySnapshot> getFollowingListStream(String uid) {
    return _firestore
        .collection('users')
        .doc(uid)
        .collection('following')
        .snapshots();
  }

  // フォロワーの一覧を取得
  Stream<QuerySnapshot> getFollowersListStream(String uid) {
    return _firestore
        .collection('users')
        .doc(uid)
        .collection('followers')
        .snapshots();
  }

  // ユーザーをブロック / 解除する
  Future<void> toggleBlock(String targetUid) async {
    if (currentUserId == null) return;

    DocumentReference blockRef = _firestore
        .collection('users')
        .doc(currentUserId)
        .collection('blocks')
        .doc(targetUid);

    DocumentSnapshot doc = await blockRef.get();

    if (doc.exists) {
      await blockRef.delete();
    } else {
      await blockRef.set({'blockedAt': FieldValue.serverTimestamp()});
    }
  }

  // ブロックしているユーザーID一覧を取得
  Stream<List<String>> getBlockedUserIdsStream() {
    if (currentUserId == null) return Stream.value([]);

    return _firestore
        .collection('users')
        .doc(currentUserId)
        .collection('blocks')
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => doc.id).toList());
  }

  // 通知を作成 (内部用ヘルパー)
  Future<void> _sendNotification({
    required String targetUid,
    required String type, // 'like', 'reply', 'follow'
    required Map<String, dynamic> userData,
    String? postId,
    String? text,
  }) async {
    await _firestore
        .collection('users')
        .doc(targetUid)
        .collection('notifications')
        .add({
          'type': type,
          'senderUid': currentUserId,
          'senderName': userData['displayName'],
          'senderIconUrl': userData['iconUrl'],
          'postId': postId,
          'text': text,
          'isRead': false,
          'createdAt': FieldValue.serverTimestamp(),
        });
  }

  // 未読通知の数を取得
  Stream<int> getUnreadNotificationsCount() {
    if (currentUserId == null) return Stream.value(0);
    return _firestore
        .collection('users')
        .doc(currentUserId)
        .collection('notifications')
        .where('isRead', isEqualTo: false)
        .snapshots()
        .map((snapshot) => snapshot.docs.length);
  }

  // 通知を既読にする
  Future<void> markNotificationsAsRead() async {
    if (currentUserId == null) return;
    var snapshot =
        await _firestore
            .collection('users')
            .doc(currentUserId)
            .collection('notifications')
            .where('isRead', isEqualTo: false)
            .get();

    WriteBatch batch = _firestore.batch();
    for (var doc in snapshot.docs) {
      batch.update(doc.reference, {'isRead': true});
    }
    await batch.commit();
  }

  // 通知一覧を取得
  Stream<QuerySnapshot> getNotificationsStream() {
    if (currentUserId == null) return Stream.empty();

    return _firestore
        .collection('users')
        .doc(currentUserId)
        .collection('notifications')
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots();
  }

  // ==========================================
  // 3. 投稿 (Post) 関連
  // ==========================================

  // 投稿を作成
  Future<String> addPost({required String text}) async {
    if (currentUserId == null) return "ログインしていません";

    try {
      DocumentSnapshot userDoc =
          await _firestore.collection('users').doc(currentUserId).get();
      final userData = userDoc.data() as Map<String, dynamic>;
      String username = userData['username'] ?? '';
      String displayName = userData['displayName'] ?? '名無し';
      String iconUrl = userData['iconUrl'] ?? '';

      await _firestore.collection('posts').add({
        'text': text,
        'creatorUid': currentUserId,
        'creatorUsername': username,
        'creatorName': displayName,
        'creatorIconUrl': iconUrl,
        'createdAt': FieldValue.serverTimestamp(),
        'likeCount': 0,
        'replyCount': 0,
        'repostCount': 0,
        'likedBy': [], // いいねした人のリスト
        'isRepost': false, // 追加
      });
      return "success";
    } catch (e) {
      return e.toString();
    }
  }

  // 全ての投稿を取得 (タイムライン用)
  Stream<QuerySnapshot> getTimelinePostsStream() {
    return _firestore
        .collection('posts')
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots();
  }

  // 特定ユーザーの投稿を取得
  Stream<QuerySnapshot> getUserPostsStream(String uid) {
    return _firestore
        .collection('posts')
        .where('creatorUid', isEqualTo: uid)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  // 特定ユーザーの返信一覧を取得 (Collection Group Query)
  // ※ Firestoreコンソールでインデックスの作成が必要になる可能性があります
  Stream<QuerySnapshot> getUserRepliesStream(String uid) {
    return _firestore
        .collectionGroup('replies')
        .where('creatorUid', isEqualTo: uid)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  // 自分がいいねした投稿を取得
  Stream<QuerySnapshot> getLikedPostsStream(String uid) {
    return _firestore
        .collection('posts')
        .where('likedBy', arrayContains: uid)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  // 投稿検索 (前方一致)
  Stream<QuerySnapshot> searchPostsStream(String query) {
    if (query.isEmpty) return Stream.empty();
    return _firestore
        .collection('posts')
        .where('text', isGreaterThanOrEqualTo: query)
        .where('text', isLessThanOrEqualTo: '$query\uf8ff')
        .snapshots();
  }

  // 投稿に「いいね」する / 解除する + 通知
  Future<void> togglePostLike(String postId) async {
    if (currentUserId == null) return;

    DocumentReference postRef = _firestore.collection('posts').doc(postId);
    DocumentReference likeRef = postRef.collection('likes').doc(currentUserId);

    DocumentSnapshot likeDoc = await likeRef.get();
    WriteBatch batch = _firestore.batch();

    if (likeDoc.exists) {
      // 解除
      batch.delete(likeRef);
      batch.update(postRef, {
        'likeCount': FieldValue.increment(-1),
        'likedBy': FieldValue.arrayRemove([currentUserId]),
      });
    } else {
      // 登録
      batch.set(likeRef, {
        'likedAt': FieldValue.serverTimestamp(),
        'userUid': currentUserId,
      });
      batch.update(postRef, {
        'likeCount': FieldValue.increment(1),
        'likedBy': FieldValue.arrayUnion([currentUserId]),
      });

      // 通知を送る (非同期)
      _firestore.collection('posts').doc(postId).get().then((postDoc) {
        if (postDoc.exists) {
          String ownerId =
              (postDoc.data() as Map<String, dynamic>)['creatorUid'];
          if (ownerId != currentUserId) {
            _firestore.collection('users').doc(currentUserId).get().then((
              userDoc,
            ) {
              final userData = userDoc.data() as Map<String, dynamic>;
              _sendNotification(
                targetUid: ownerId,
                type: 'like',
                postId: postId,
                userData: userData,
              );
            });
          }
        }
      });
    }
    await batch.commit();
  }

  // 「いいね」状態を確認
  Stream<bool> isPostLikedStream(String postId) {
    if (currentUserId == null) return Stream.value(false);
    return _firestore
        .collection('posts')
        .doc(postId)
        .collection('likes')
        .doc(currentUserId)
        .snapshots()
        .map((doc) => doc.exists);
  }

  // 返信を投稿 + 通知
  Future<void> addReply({required String postId, required String text}) async {
    if (currentUserId == null) return;

    try {
      DocumentSnapshot userDoc =
          await _firestore.collection('users').doc(currentUserId).get();
      final userData = userDoc.data() as Map<String, dynamic>;

      await _firestore
          .collection('posts')
          .doc(postId)
          .collection('replies')
          .add({
            'text': text,
            'creatorUid': currentUserId,
            'creatorUsername': userData['username'],
            'creatorName': userData['displayName'],
            'creatorIconUrl': userData['iconUrl'],
            'createdAt': FieldValue.serverTimestamp(),
            'likeCount': 0,
            'replyCount': 0,
          });

      await _firestore.collection('posts').doc(postId).update({
        'replyCount': FieldValue.increment(1),
      });

      // 通知を送る
      DocumentSnapshot postDoc =
          await _firestore.collection('posts').doc(postId).get();
      String ownerId = (postDoc.data() as Map<String, dynamic>)['creatorUid'];

      if (ownerId != currentUserId) {
        await _sendNotification(
          targetUid: ownerId,
          type: 'reply',
          text: text,
          postId: postId,
          userData: userData,
        );
      }
    } catch (e) {
      print("返信エラー: $e");
    }
  }

  // 返信一覧を取得
  Stream<QuerySnapshot> getRepliesStream(String postId) {
    return _firestore
        .collection('posts')
        .doc(postId)
        .collection('replies')
        .orderBy('createdAt', descending: false)
        .snapshots();
  }

  // リツイートの切り替え (仕様変更: postsコレクションに repost として追加)
  Future<void> toggleRetweet(String originalPostId) async {
    if (currentUserId == null) return;

    // 既にリツイート済みかチェック
    final query =
        await _firestore
            .collection('posts')
            .where('creatorUid', isEqualTo: currentUserId)
            .where('repostOf', isEqualTo: originalPostId)
            .get();

    WriteBatch batch = _firestore.batch();
    DocumentReference originalPostRef = _firestore
        .collection('posts')
        .doc(originalPostId);

    if (query.docs.isNotEmpty) {
      // リツイート解除: 該当の投稿を削除
      for (var doc in query.docs) {
        batch.delete(doc.reference);
      }
      batch.update(originalPostRef, {'repostCount': FieldValue.increment(-1)});
    } else {
      // リツイート実行: 新しい投稿として作成
      DocumentSnapshot originalSnap = await originalPostRef.get();
      if (!originalSnap.exists) return; // 元の投稿がない場合

      Map<String, dynamic> originalData =
          originalSnap.data() as Map<String, dynamic>;

      DocumentReference newPostRef = _firestore.collection('posts').doc();
      DocumentSnapshot userDoc =
          await _firestore.collection('users').doc(currentUserId).get();
      final userData = userDoc.data() as Map<String, dynamic>;

      batch.set(newPostRef, {
        'isRepost': true,
        'repostOf': originalPostId,
        'createdAt': FieldValue.serverTimestamp(),
        'creatorUid': currentUserId,
        'creatorName': userData['displayName'],
        'creatorUsername': userData['username'],
        'creatorIconUrl': userData['iconUrl'],
        // 元の投稿データをコピーして表示用に保持
        'originalText': originalData['text'],
        'originalCreatorName': originalData['creatorName'],
        'originalCreatorUsername': originalData['creatorUsername'],
        'originalCreatorIconUrl': originalData['creatorIconUrl'],
        'likeCount': 0,
        'replyCount': 0,
        'repostCount': 0,
        'likedBy': [],
      });

      batch.update(originalPostRef, {'repostCount': FieldValue.increment(1)});
    }
    await batch.commit();
  }

  // リツイート状態の確認
  Stream<bool> isPostRetweetedStream(String postId) {
    if (currentUserId == null) return Stream.value(false);
    return _firestore
        .collection('posts')
        .where('creatorUid', isEqualTo: currentUserId)
        .where('repostOf', isEqualTo: postId)
        .snapshots()
        .map((snapshot) => snapshot.docs.isNotEmpty);
  }

  // ==========================================
  // 4. チャット関連
  // ==========================================

  // 個人チャットルームの取得・作成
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
            'unreadCounts': {currentUserId: 0, otherUserId: 1},
          });
      return newChatRoomRef.id;
    }
  }

  // グループチャット作成
  Future<String> createGroupChat({
    required String groupName,
    required List<String> memberUids,
    required List<String> memberNames,
    String? groupImageUrl,
  }) async {
    if (currentUserId == null) throw Exception("ログインしていません");
    try {
      DocumentSnapshot userDoc =
          await _firestore.collection('users').doc(currentUserId).get();
      String myName =
          (userDoc.data() as Map<String, dynamic>)['displayName'] ?? '不明';

      final allMemberUids = [currentUserId!, ...memberUids];
      final allMemberNames = [myName, ...memberNames];

      Map<String, int> unreadCounts = {};
      for (var uid in allMemberUids) {
        unreadCounts[uid] = 0;
      }

      DocumentReference newChatRoomRef = await _firestore
          .collection('chat_rooms')
          .add({
            'isGroup': true,
            'groupName': groupName,
            'groupImageUrl': groupImageUrl ?? '',
            'members': allMemberUids,
            'memberNames': allMemberNames,
            'lastMessage': 'グループが作成されました',
            'lastMessageAt': FieldValue.serverTimestamp(),
            'unreadCounts': unreadCounts,
          });
      return newChatRoomRef.id;
    } catch (e) {
      return "error:${e.toString()}";
    }
  }

  // グループ画像の更新
  Future<void> updateGroupImage(String chatRoomId, String imageUrl) async {
    await _firestore.collection('chat_rooms').doc(chatRoomId).update({
      'groupImageUrl': imageUrl,
    });
  }

  // チャットルーム一覧
  Stream<QuerySnapshot> getChatRoomsStream() {
    if (currentUserId == null) return Stream.empty();
    return _firestore
        .collection('chat_rooms')
        .where('members', arrayContains: currentUserId)
        .orderBy('lastMessageAt', descending: true)
        .snapshots();
  }

  // 未読メッセージ数の合計を取得
  Stream<int> getUnreadMessagesCount() {
    if (currentUserId == null) return Stream.value(0);
    return _firestore
        .collection('chat_rooms')
        .where('members', arrayContains: currentUserId)
        .snapshots()
        .map((snapshot) {
          int count = 0;
          for (var doc in snapshot.docs) {
            var data = doc.data();
            var unreads = data['unreadCounts'] as Map<String, dynamic>?;
            if (unreads != null) {
              count += (unreads[currentUserId] as int? ?? 0);
            }
          }
          return count;
        });
  }

  // メッセージ送信 (画像対応)
  Future<void> sendMessage(
    String chatRoomId,
    String text, {
    String? imageUrl,
  }) async {
    if (currentUserId == null) return;
    DocumentSnapshot userDoc =
        await _firestore.collection('users').doc(currentUserId).get();
    String myUsername =
        (userDoc.data() as Map<String, dynamic>)['username'] ?? '';
    String myDisplayName =
        (userDoc.data() as Map<String, dynamic>)['displayName'] ?? '';
    String myIconUrl =
        (userDoc.data() as Map<String, dynamic>)['iconUrl'] ?? '';

    var timestamp = FieldValue.serverTimestamp();
    String messagePreview = imageUrl != null ? '画像が送信されました' : text;

    await _firestore
        .collection('chat_rooms')
        .doc(chatRoomId)
        .collection('messages')
        .add({
          'senderId': currentUserId,
          'senderUsername': myUsername,
          'senderName': myDisplayName,
          'senderIconUrl': myIconUrl,
          'text': text,
          'imageUrl': imageUrl, // 画像URLを追加
          'isDeleted': false,
          'sentAt': timestamp,
        });

    DocumentSnapshot roomDoc =
        await _firestore.collection('chat_rooms').doc(chatRoomId).get();
    Map<String, dynamic> roomData = roomDoc.data() as Map<String, dynamic>;
    Map<String, dynamic> unreadCounts = roomData['unreadCounts'] ?? {};

    List<dynamic> members = roomData['members'];
    for (var memberId in members) {
      if (memberId != currentUserId) {
        unreadCounts[memberId] = (unreadCounts[memberId] ?? 0) + 1;
      }
    }

    await _firestore.collection('chat_rooms').doc(chatRoomId).update({
      'lastMessage': messagePreview,
      'lastMessageAt': timestamp,
      'lastMessageSender': myUsername,
      'unreadCounts': unreadCounts,
    });
  }

  // メッセージを既読にする
  Future<void> markChatAsRead(String chatRoomId) async {
    if (currentUserId == null) return;
    await _firestore.collection('chat_rooms').doc(chatRoomId).update({
      'unreadCounts.$currentUserId': 0,
    });
  }

  // メッセージの論理削除
  Future<void> deleteMessage(String chatRoomId, String messageId) async {
    await _firestore
        .collection('chat_rooms')
        .doc(chatRoomId)
        .collection('messages')
        .doc(messageId)
        .update({'isDeleted': true, 'text': 'メッセージは削除されました', 'imageUrl': null});
  }

  // メッセージ一覧
  Stream<QuerySnapshot> getMessagesStream(String chatRoomId) {
    return _firestore
        .collection('chat_rooms')
        .doc(chatRoomId)
        .collection('messages')
        .orderBy('sentAt', descending: false)
        .snapshots();
  }

  // ==========================================
  // 5. イベント・セットリスト・グッズ・新機能
  // ==========================================
  // (以降は変更なし、既存コードを維持)

  // 参加予定ライブの追加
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

  Stream<QuerySnapshot> getScheduledLivesStream() {
    if (currentUserId == null) return Stream.empty();
    return _firestore
        .collection('users')
        .doc(currentUserId)
        .collection('scheduled_lives')
        .orderBy('eventDate', descending: false)
        .snapshots();
  }

  Future<void> deleteScheduledLive(String liveDocId) async {
    if (currentUserId == null) return;
    await _firestore
        .collection('users')
        .doc(currentUserId)
        .collection('scheduled_lives')
        .doc(liveDocId)
        .delete();
  }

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

  Stream<QuerySnapshot> getRecentSetlistsStream() {
    return _firestore
        .collection('setlists')
        .orderBy('createdAt', descending: true)
        .limit(20)
        .snapshots();
  }

  Stream<QuerySnapshot> searchSetlistsStream(String searchTerm) {
    if (searchTerm.isEmpty) return Stream.empty();
    return _firestore
        .collection('setlists')
        .where('artistName', isGreaterThanOrEqualTo: searchTerm)
        .where('artistName', isLessThanOrEqualTo: '$searchTerm\uf8ff')
        .orderBy('artistName')
        .orderBy('eventDate', descending: true)
        .snapshots();
  }

  Stream<QuerySnapshot> getMySetlistsStream() {
    if (currentUserId == null) return Stream.empty();
    return _firestore
        .collection('setlists')
        .where('creatorUid', isEqualTo: currentUserId)
        .orderBy('eventDate', descending: true)
        .snapshots();
  }

  Future<String> deleteSetlist(String setlistId) async {
    if (currentUserId == null) return "ログインしていません";
    try {
      DocumentReference docRef = _firestore
          .collection('setlists')
          .doc(setlistId);
      DocumentSnapshot doc = await docRef.get();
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
      var data = doc.data() as Map<String, dynamic>;
      if (data['creatorUid'] != currentUserId) return "編集権限がありません";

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

  Future<String> addGoodsPost({
    required String venueName,
    required String giveItemName,
    required String giveItemType,
    required String getItemName,
    required String getItemType,
    String? imageUrl,
  }) async {
    if (currentUserId == null) return "ログインしていません";
    try {
      DocumentSnapshot userDoc =
          await _firestore.collection('users').doc(currentUserId).get();
      final userData = userDoc.data() as Map<String, dynamic>;
      String username = userData['username'] ?? '不明なユーザー';

      await _firestore.collection('goods_posts').add({
        'venueName': venueName,
        'giveItemName': giveItemName,
        'giveItemType': giveItemType,
        'getItemName': getItemName,
        'getItemType': getItemType,
        'imageUrl': imageUrl ?? '',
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

  Stream<QuerySnapshot> getGoodsPostsStream(String venueSearchTerm) {
    if (venueSearchTerm.isEmpty) return Stream.empty();
    return _firestore
        .collection('goods_posts')
        .where('venueName', isGreaterThanOrEqualTo: venueSearchTerm)
        .where('venueName', isLessThanOrEqualTo: '$venueSearchTerm\uf8ff')
        .orderBy('venueName')
        .orderBy('status', descending: false)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  Stream<QuerySnapshot> getMyGoodsPostsStream() {
    if (currentUserId == null) return Stream.empty();
    return _firestore
        .collection('goods_posts')
        .where('creatorUid', isEqualTo: currentUserId)
        .orderBy('status', descending: false)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  Future<String> updateGoodsPost({
    required String postId,
    required String venueName,
    required String giveItemName,
    required String giveItemType,
    required String getItemName,
    required String getItemType,
    String? imageUrl,
  }) async {
    if (currentUserId == null) return "ログインしていません";
    try {
      DocumentReference docRef = _firestore
          .collection('goods_posts')
          .doc(postId);
      DocumentSnapshot doc = await docRef.get();
      var data = doc.data() as Map<String, dynamic>;
      if (data['creatorUid'] != currentUserId) return "編集権限がありません";

      await docRef.update({
        'venueName': venueName,
        'giveItemName': giveItemName,
        'giveItemType': giveItemType,
        'getItemName': getItemName,
        'getItemType': getItemType,
        if (imageUrl != null) 'imageUrl': imageUrl,
      });
      return "success";
    } catch (e) {
      return e.toString();
    }
  }

  Future<String> deleteGoodsPost(String postId) async {
    if (currentUserId == null) return "ログインしていません";
    try {
      DocumentReference docRef = _firestore
          .collection('goods_posts')
          .doc(postId);
      DocumentSnapshot doc = await docRef.get();
      var data = doc.data() as Map<String, dynamic>;
      if (data['creatorUid'] != currentUserId) return "削除権限がありません";
      await docRef.delete();
      return "success";
    } catch (e) {
      return e.toString();
    }
  }

  Future<String> requestGoodsMatch(String postId) async {
    if (currentUserId == null) return "ログインしていません";
    try {
      DocumentSnapshot userDoc =
          await _firestore.collection('users').doc(currentUserId).get();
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

  Stream<QuerySnapshot> getGoodsMatchRequestsStream(String postId) {
    return _firestore
        .collection('goods_posts')
        .doc(postId)
        .collection('requests')
        .where('status', isEqualTo: 'pending')
        .snapshots();
  }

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
      return chatRoomId;
    } catch (e) {
      return "error:${e.toString()}";
    }
  }

  Future<String> addCompanionPost({
    required String artistName,
    required String eventName,
    required String venueName,
    required DateTime eventDate,
    required String comment,
  }) async {
    if (currentUserId == null) return "ログインしていません";
    try {
      DocumentSnapshot userDoc =
          await _firestore.collection('users').doc(currentUserId).get();
      final userData = userDoc.data() as Map<String, dynamic>;
      await _firestore.collection('companion_posts').add({
        'artistName': artistName,
        'eventName': eventName,
        'venueName': venueName,
        'eventDate': Timestamp.fromDate(eventDate),
        'comment': comment,
        'creatorUid': currentUserId,
        'creatorName': userData['displayName'],
        'creatorIconUrl': userData['iconUrl'],
        'createdAt': FieldValue.serverTimestamp(),
        'status': 'active',
      });
      return "success";
    } catch (e) {
      return e.toString();
    }
  }

  Future<String> updateCompanionPost({
    required String postId,
    required String artistName,
    required String eventName,
    required String venueName,
    required DateTime eventDate,
    required String comment,
  }) async {
    if (currentUserId == null) return "ログインしていません";
    try {
      await _firestore.collection('companion_posts').doc(postId).update({
        'artistName': artistName,
        'eventName': eventName,
        'venueName': venueName,
        'eventDate': Timestamp.fromDate(eventDate),
        'comment': comment,
      });
      return "success";
    } catch (e) {
      return e.toString();
    }
  }

  Future<String> deleteCompanionPost(String postId) async {
    if (currentUserId == null) return "ログインしていません";
    try {
      await _firestore.collection('companion_posts').doc(postId).delete();
      return "success";
    } catch (e) {
      return e.toString();
    }
  }

  Stream<QuerySnapshot> getCompanionPostsStream() {
    return _firestore
        .collection('companion_posts')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  Stream<QuerySnapshot> getMyCompanionPostsStream() {
    if (currentUserId == null) return Stream.empty();
    return _firestore
        .collection('companion_posts')
        .where('creatorUid', isEqualTo: currentUserId)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  Future<String> requestCompanionMatch(String postId) async {
    if (currentUserId == null) return "ログインしていません";
    try {
      DocumentSnapshot userDoc =
          await _firestore.collection('users').doc(currentUserId).get();
      final name =
          (userDoc.data() as Map<String, dynamic>)['displayName'] ?? '';

      await _firestore
          .collection('companion_posts')
          .doc(postId)
          .collection('requests')
          .doc(currentUserId)
          .set({
            'requesterName': name,
            'requesterUid': currentUserId,
            'status': 'pending',
            'requestedAt': FieldValue.serverTimestamp(),
          });
      return "success";
    } catch (e) {
      return e.toString();
    }
  }

  Stream<QuerySnapshot> getCompanionRequestsStream(String postId) {
    return _firestore
        .collection('companion_posts')
        .doc(postId)
        .collection('requests')
        .snapshots();
  }

  Future<String> approveCompanionMatch(
    String postId,
    String requesterUid,
  ) async {
    if (currentUserId == null) return "error:ログインしていません";
    try {
      WriteBatch batch = _firestore.batch();
      batch.update(_firestore.collection('companion_posts').doc(postId), {
        'status': 'fulfilled',
      });
      batch.update(
        _firestore
            .collection('companion_posts')
            .doc(postId)
            .collection('requests')
            .doc(requesterUid),
        {'status': 'approved'},
      );
      await batch.commit();

      return await getOrCreateIndividualChat(requesterUid);
    } catch (e) {
      return "error:${e.toString()}";
    }
  }

  Future<String> addLiveReport({
    required String artistName,
    required String eventName,
    required DateTime eventDate,
    required String report,
    List<String>? imageUrls,
  }) async {
    if (currentUserId == null) return "ログインしていません";
    try {
      DocumentSnapshot userDoc =
          await _firestore.collection('users').doc(currentUserId).get();
      final userData = userDoc.data() as Map<String, dynamic>;
      await _firestore.collection('live_reports').add({
        'artistName': artistName,
        'eventName': eventName,
        'eventDate': Timestamp.fromDate(eventDate),
        'report': report,
        'imageUrls': imageUrls ?? [],
        'creatorUid': currentUserId,
        'creatorName': userData['displayName'],
        'creatorIconUrl': userData['iconUrl'],
        'createdAt': FieldValue.serverTimestamp(),
      });
      return "success";
    } catch (e) {
      return e.toString();
    }
  }

  Future<String> updateLiveReport({
    required String postId,
    required String artistName,
    required String eventName,
    required DateTime eventDate,
    required String report,
    List<String>? imageUrls,
  }) async {
    try {
      Map<String, dynamic> data = {
        'artistName': artistName,
        'eventName': eventName,
        'eventDate': Timestamp.fromDate(eventDate),
        'report': report,
      };
      if (imageUrls != null) data['imageUrls'] = imageUrls;
      await _firestore.collection('live_reports').doc(postId).update(data);
      return "success";
    } catch (e) {
      return e.toString();
    }
  }

  Future<String> deleteLiveReport(String postId) async {
    try {
      await _firestore.collection('live_reports').doc(postId).delete();
      return "success";
    } catch (e) {
      return e.toString();
    }
  }

  Stream<QuerySnapshot> searchLiveReportsStream(String query) {
    if (query.isEmpty) {
      return _firestore
          .collection('live_reports')
          .orderBy('createdAt', descending: true)
          .snapshots();
    }
    return _firestore
        .collection('live_reports')
        .where('artistName', isGreaterThanOrEqualTo: query)
        .where('artistName', isLessThanOrEqualTo: '$query\uf8ff')
        .snapshots();
  }

  Stream<QuerySnapshot> getMyLiveReportsStream() {
    if (currentUserId == null) return Stream.empty();
    return _firestore
        .collection('live_reports')
        .where('creatorUid', isEqualTo: currentUserId)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  Stream<QuerySnapshot> getLiveReportsStream() {
    return _firestore
        .collection('live_reports')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  Future<String> addPhotoAlbum({
    required String title,
    required String comment,
    required List<String> imageUrls,
  }) async {
    if (currentUserId == null) return "ログインしていません";
    try {
      await _firestore.collection('photo_albums').add({
        'title': title,
        'comment': comment,
        'imageUrls': imageUrls,
        'creatorUid': currentUserId,
        'createdAt': FieldValue.serverTimestamp(),
      });
      return "success";
    } catch (e) {
      return e.toString();
    }
  }

  Future<String> deletePhotoAlbum(String albumId) async {
    try {
      await _firestore.collection('photo_albums').doc(albumId).delete();
      return "success";
    } catch (e) {
      return e.toString();
    }
  }

  Stream<QuerySnapshot> getPhotoAlbumsStream() {
    return _firestore
        .collection('photo_albums')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  // ==========================================
  // プッシュ通知関連
  // ==========================================

  /// FCMトークンをユーザードキュメントに保存
  Future<void> saveFCMToken(String token) async {
    try {
      if (currentUserId == null) return;

      await _firestore.collection('users').doc(currentUserId).update({
        'fcmToken': token,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      // エラーハンドリング
    }
  }

  /// ユーザーのFCMトークンを取得
  Future<String?> getUserFCMToken(String userId) async {
    try {
      final doc = await _firestore.collection('users').doc(userId).get();
      if (doc.exists) {
        return doc.data()?['fcmToken'] as String?;
      }
      return null;
    } catch (e) {
      return null;
    }
  }
}

