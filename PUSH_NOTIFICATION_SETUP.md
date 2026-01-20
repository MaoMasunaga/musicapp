# プッシュ通知実装ガイド

## 実装完了内容

プッシュ通知機能を完全に実装しました。以下の変更が行われています：

### 1. 依存パッケージの追加 (`pubspec.yaml`)
- `firebase_messaging: ^15.1.0` - Firebase Cloud Messaging
- `flutter_local_notifications: ^18.0.0` - ローカル通知表示

### 2. 新規ファイル作成
- `lib/module/notification_service.dart` - 通知管理サービス

### 3. FirestoreServiceの拡張
- `saveFCMToken(String token)` - FCMトークンをユーザードキュメントに保存
- `getUserFCMToken(String userId)` - ユーザーのFCMトークンを取得

### 4. main.dartの更新
- NotificationServiceの初期化を追加

### 5. LoginScreenの更新
- ログイン成功後にFCMトークンを取得・保存

### 6. Android設定の更新
- `AndroidManifest.xml`に必要なパーミッションを追加

## Firebase Cloud Messaging (FCM) の設定

アプリで通知を受け取るには、FirebaseコンソールでCloud Messagingを有効化する必要があります：

1. [Firebase Console](https://console.firebase.google.com/)にアクセス
2. プロジェクトを選択
3. 左メニューから「Cloud Messaging」を選択
4. Android・iOSの設定に従う

## 通知の仕組み

```
ユーザーがログイン
    ↓
FCMトークンを取得
    ↓
トークンをFirestoreの users/{uid}/fcmToken に保存
    ↓
サーバーから通知送信時に、ユーザーのトークンを使用
    ↓
FCM経由でデバイスに通知が届く
    ↓
フォアグラウンド時：ローカル通知を表示
バックグラウンド時：Androidが自動で通知を表示
```

## 通知送信の実装例

Firestoreから通知を送信する際は、以下のようにFCMトークンを使用します：

```dart
// ユーザーのFCMトークンを取得
String? token = await _firestoreService.getUserFCMToken(userId);

// サーバーサイドで以下のようにして送信
// Firebase Admin SDKを使用：
// await admin.messaging().send({
//   notification: {
//     title: '通知タイトル',
//     body: '通知内容'
//   },
//   token: token
// });
```

## テスト

デバッグ時にローカル通知をテストする場合：

```dart
await NotificationService().sendTestNotification(
  title: 'テスト通知',
  body: 'これはテスト通知です',
);
```

## iOS追加設定（必要に応じて）

iOS 13以上では、以下の設定が自動で行われます：
- `Runner/Info.plist`に通知権限が追加される
- 本番環境では、Apple Developer Accountで設定が必要

## トラブルシューティング

### 通知が届かない場合

1. FCM権限がリクエストされているか確認
2. AndroidManifestに`POST_NOTIFICATIONS`権限があるか確認
3. Firestoreでトークンが保存されているか確認
4. Firebase Consoleで設定が完了しているか確認

### トークンが取得できない場合

- エミュレータでは、Google Playサービスがインストールされている必要があります
- 実機でテストすることをお勧めします
