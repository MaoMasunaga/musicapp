import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:io';

// プッシュ通知サービス
class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  static final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;
  static final FlutterLocalNotificationsPlugin _localNotifications = 
      FlutterLocalNotificationsPlugin();
  static bool _initialized = false;

  NotificationService._internal();

  factory NotificationService() {
    return _instance;
  }

  /// バックグラウンドメッセージハンドラを登録
  Future<void> registerBackgroundHandler(
    Future<void> Function(RemoteMessage) handler,
  ) async {
    FirebaseMessaging.onBackgroundMessage(handler);
  }

  /// バックグラウンドメッセージ処理
  Future<void> handleBackgroundMessage(RemoteMessage message) async {
    print('Handling a background message: ${message.messageId}');
    if (message.notification != null) {
      await _showLocalNotification(message);
    }
  }

  /// 通知サービスの初期化
  Future<void> initialize() async {
    // 既に初期化されている場合はスキップ
    if (_initialized) {
      return;
    }

    // Firebase Messaging の初期化
    await _firebaseMessaging.requestPermission(
      alert: true,
      announcement: false,
      badge: true,
      carPlay: false,
      criticalAlert: false,
      provisional: false,
      sound: true,
    );

    // ローカル通知の初期化
    const AndroidInitializationSettings androidInitSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    
    const DarwinInitializationSettings iosInitSettings =
        DarwinInitializationSettings(
          requestAlertPermission: true,
          requestBadgePermission: true,
          requestSoundPermission: true,
        );

    const InitializationSettings initSettings = InitializationSettings(
      android: androidInitSettings,
      iOS: iosInitSettings,
    );

    await _localNotifications.initialize(initSettings);

    // Android 13+ の実行時権限をリクエスト
    if (Platform.isAndroid) {
      await _requestNotificationPermission();
    }

    // FCM トークンを取得して Firestore に保存
    await _saveFcmToken();

    // FCM トークン更新時に Firestore を更新
    _firebaseMessaging.onTokenRefresh.listen((newToken) {
      _saveFcmTokenToFirestore(newToken);
    });

    // フォアグラウンドメッセージハンドラ
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      print('Got a message whilst in the foreground!');
      print('Message data: ${message.data}');

      if (message.notification != null) {
        print('Message also contained a notification: ${message.notification}');
        _showLocalNotification(message);
      }
<<<<<<< HEAD

      // 通知タイプに応じた処理
      _handleNotificationData(message.data);
=======
>>>>>>> c18030dea38e450a6f584a7e15bb3c748da6f865
    });

    // バックグラウンドメッセージハンドラ
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      print('Message clicked!');
      print('Message data: ${message.data}');
<<<<<<< HEAD
      
      // 通知をクリックされた時の処理
      _handleNotificationClick(message.data);
=======
>>>>>>> c18030dea38e450a6f584a7e15bb3c748da6f865
    });

    _initialized = true;
  }

  /// Android 13+ の通知権限をリクエスト
  Future<bool> _requestNotificationPermission() async {
    if (Platform.isAndroid) {
      final status = await Permission.notification.request();
      return status.isGranted;
    }
    return true;
  }

  /// FCM トークンを取得して Firestore に保存
  Future<void> _saveFcmToken() async {
    try {
      final token = await _firebaseMessaging.getToken();
      if (token != null) {
        await _saveFcmTokenToFirestore(token);
      }
    } catch (e) {
      print('Error saving FCM token: $e');
    }
  }

  /// FCM トークンを Firestore に保存
  Future<void> _saveFcmTokenToFirestore(String token) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .update({
              'fcmToken': token,
              'fcmTokenUpdatedAt': FieldValue.serverTimestamp(),
            })
            .catchError((error) {
              // ドキュメントが存在しない場合は作成
              if (error.code == 'not-found') {
                return FirebaseFirestore.instance
                    .collection('users')
                    .doc(user.uid)
                    .set({
                      'fcmToken': token,
                      'fcmTokenUpdatedAt': FieldValue.serverTimestamp(),
                    }, SetOptions(merge: true));
              }
              throw error;
            });
        print('FCM token saved for user: ${user.uid}');
      }
    } catch (e) {
      print('Error saving FCM token to Firestore: $e');
    }
  }

  /// ローカル通知を表示
  Future<void> _showLocalNotification(RemoteMessage message) async {
    const AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
          'high_importance_channel',
          'High Importance Notifications',
          channelDescription: 'This channel is used for important notifications.',
          importance: Importance.max,
          priority: Priority.high,
          showWhen: true,
          enableVibration: true,
          playSound: true,
          sound: RawResourceAndroidNotificationSound('notification_sound'),
        );

    const DarwinNotificationDetails iosPlatformChannelSpecifics =
        DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        );

    const NotificationDetails platformChannelSpecifics =
        NotificationDetails(
          android: androidPlatformChannelSpecifics,
          iOS: iosPlatformChannelSpecifics,
        );

    await _localNotifications.show(
      message.hashCode,
      message.notification?.title ?? 'Notification',
      message.notification?.body ?? '',
      platformChannelSpecifics,
      payload: 'item x id',
    );
  }

  /// FCMトークンを取得
  Future<String?> getToken() async {
    return await _firebaseMessaging.getToken();
  }

  /// テスト用：ローカル通知を送信
  Future<void> sendTestNotification({
    required String title,
    required String body,
  }) async {
    const AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
          'test_channel',
          'Test Notifications',
          channelDescription: 'This channel is used for test notifications.',
          importance: Importance.max,
          priority: Priority.high,
        );

    const NotificationDetails platformChannelSpecifics =
        NotificationDetails(android: androidPlatformChannelSpecifics);

    await _localNotifications.show(
      0,
      title,
      body,
      platformChannelSpecifics,
    );
  }
<<<<<<< HEAD

  /// 通知データを処理
  void _handleNotificationData(Map<String, dynamic> data) {
    final String? type = data['type'];
    
    print('Notification type: $type');
    
    switch (type) {
      case 'directMessage':
        print('DM受信: ${data['senderUid']}');
        // DM受信時の処理
        break;
      case 'like':
        print('いいね受信: ${data['senderUid']}');
        // いいね受信時の処理
        break;
      case 'reply':
        print('返信受信: ${data['senderUid']}');
        // 返信受信時の処理
        break;
      case 'follow':
        print('フォロー受信: ${data['senderUid']}');
        // フォロー受信時の処理
        break;
      default:
        print('Unknown notification type: $type');
    }
  }

  /// 通知をクリックされた時の処理
  void _handleNotificationClick(Map<String, dynamic> data) {
    final String? type = data['type'];
    
    print('Notification clicked - type: $type');
    
    switch (type) {
      case 'directMessage':
        // DMの詳細画面に遷移
        print('Navigate to chat room: ${data['chatRoomId']}');
        break;
      case 'like':
        // 投稿の詳細画面に遷移
        print('Navigate to post: ${data['postId']}');
        break;
      case 'reply':
        // 投稿の詳細画面に遷移
        print('Navigate to post: ${data['postId']}');
        break;
      case 'follow':
        // ユーザープロフィール画面に遷移
        print('Navigate to user profile: ${data['senderUid']}');
        break;
      default:
        print('Unknown notification click type: $type');
    }
  }
=======
>>>>>>> c18030dea38e450a6f584a7e15bb3c748da6f865
}
