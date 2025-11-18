// lib/module/firestore_service.dart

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
      // 1. Firebase Authentication でアカウント作成
      UserCredential userCredential = await _auth
          .createUserWithEmailAndPassword(email: email, password: password);

      String uid = userCredential.user!.uid;

      // 2. `users` コレクションに保存するデータ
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

      // 3. `usernames` コレクションに保存するデータ (これが重要)
      Map<String, dynamic> usernameData = {'uid': uid};

      // 4. トランザクション（WriteBatch）で2つの書き込みを同時に実行
      WriteBatch batch = _firestore.batch();

      DocumentReference userDocRef = _firestore.collection('users').doc(uid);
      DocumentReference usernameDocRef = _firestore
          .collection('usernames')
          .doc(username);

      batch.set(userDocRef, userData);
      batch.set(usernameDocRef, usernameData); // <-- この書き込みが失敗している

      // 5. バッチ処理を実行
      await batch.commit();

      return "success"; // 成功
    } on FirebaseAuthException catch (e) {
      // Authのエラー（メールアドレスが既に使用されているなど）
      return e.message ?? "FirebaseAuthエラー";
    } catch (e) {
      // Firestoreの書き込みエラーなど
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
}
