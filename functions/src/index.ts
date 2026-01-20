// Firebase Cloud Functions - push通知送信
// このファイルをfunctions/src/index.tsとして配置してデプロイしてください

import * as functions from "firebase-functions";
import * as admin from "firebase-admin";

admin.initializeApp();

const db = admin.firestore();
const messaging = admin.messaging();


// フォロー時のプッシュ通知（別のトリガー）
export const sendFollowNotification = functions
  .region("asia-northeast1")
  .firestore
  .document("users/{userId}/followers/{followerId}")
  .onCreate(async (snap, context) => {
    const recipientUserId = context.params.userId;
    const followerId = context.params.followerId;

    try {
      // フォロワーの情報を取得
      const followerDoc = await db.collection("users").doc(followerId).get();
      const recipientDoc = await db.collection("users").doc(recipientUserId).get();

      if (!followerDoc.exists || !recipientDoc.exists) {
        return;
      }

      const followerName = followerDoc.data()?.displayName || "不明なユーザー";
      const fcmToken = recipientDoc.data()?.fcmToken;

      if (!fcmToken) {
        console.log(`No FCM token for user ${recipientUserId}`);
        return;
      }

      const message = {
        notification: {
          title: "新しいフォロワー",
          body: `${followerName}さんがあなたをフォローしました`,
        },
        data: {
          type: "follow",
          senderUid: followerId,
          timestamp: new Date().toISOString(),
        },
        token: fcmToken,
      };

      await messaging.send(message);
      console.log(`Follow notification sent to ${recipientUserId}`);
    } catch (error) {
      console.error(`Error sending follow notification: ${error}`);
    }
  });

// いいね時のプッシュ通知
export const sendLikeNotification = functions
  .region("asia-northeast1")
  .firestore
  .document("posts/{postId}/likes/{userId}")
  .onCreate(async (snap, context) => {
    const postId = context.params.postId;
    const likerId = context.params.userId;

    try {
      // 投稿者の情報を取得
      const postDoc = await db.collection("posts").doc(postId).get();
      const likerDoc = await db.collection("users").doc(likerId).get();

      if (!postDoc.exists || !likerDoc.exists) {
        return;
      }

      const postOwnerId = postDoc.data()?.creatorUid;
      const likerName = likerDoc.data()?.displayName || "不明なユーザー";

      // 投稿者が自分の場合はスキップ
      if (postOwnerId === likerId) {
        return;
      }

      const ownerDoc = await db.collection("users").doc(postOwnerId).get();
      if (!ownerDoc.exists) {
        return;
      }

      const fcmToken = ownerDoc.data()?.fcmToken;

      if (!fcmToken) {
        console.log(`No FCM token for user ${postOwnerId}`);
        return;
      }

      const message = {
        notification: {
          title: "いいね！",
          body: `${likerName}さんがあなたの投稿にいいねしました`,
        },
        data: {
          type: "like",
          senderUid: likerId,
          postId: postId,
          timestamp: new Date().toISOString(),
        },
        token: fcmToken,
      };

      await messaging.send(message);
      console.log(`Like notification sent to ${postOwnerId}`);
    } catch (error) {
      console.error(`Error sending like notification: ${error}`);
    }
  });

// 返信時のプッシュ通知
export const sendReplyNotification = functions
  .region("asia-northeast1")
  .firestore
  .document("posts/{postId}/replies/{replyId}")
  .onCreate(async (snap, context) => {
    const postId = context.params.postId;
    const reply = snap.data();

    try {
      // 投稿者の情報を取得
      const postDoc = await db.collection("posts").doc(postId).get();
      const replierDoc = await db.collection("users").doc(reply.creatorUid).get();

      if (!postDoc.exists || !replierDoc.exists) {
        return;
      }

      const postOwnerId = postDoc.data()?.creatorUid;
      const replierName = replierDoc.data()?.displayName || "不明なユーザー";

      // 投稿者が自分の場合はスキップ
      if (postOwnerId === reply.creatorUid) {
        return;
      }

      const ownerDoc = await db.collection("users").doc(postOwnerId).get();
      if (!ownerDoc.exists) {
        return;
      }

      const fcmToken = ownerDoc.data()?.fcmToken;

      if (!fcmToken) {
        console.log(`No FCM token for user ${postOwnerId}`);
        return;
      }

      const message = {
        notification: {
          title: "返信",
          body: `${replierName}さんが返信しました: ${reply.text}`,
        },
        data: {
          type: "reply",
          senderUid: reply.creatorUid,
          postId: postId,
          timestamp: new Date().toISOString(),
        },
        token: fcmToken,
      };

      await messaging.send(message);
      console.log(`Reply notification sent to ${postOwnerId}`);
    } catch (error) {
      console.error(`Error sending reply notification: ${error}`);
    }
  });

// DM（メッセージ）時のプッシュ通知
// chat_rooms/{chatRoomId}/messages/{messageId} を監視
export const sendDirectMessageNotification = functions
  .region("asia-northeast1")
  .firestore
  .document("chat_rooms/{chatRoomId}/messages/{messageId}")
  .onCreate(async (snap, context) => {
    const message = snap.data();
    const chatRoomId = context.params.chatRoomId;

    try {
      // チャットルーム情報を取得
      const chatRoomDoc = await db.collection("chat_rooms").doc(chatRoomId).get();
      if (!chatRoomDoc.exists) {
        console.log(`Chat room document not found: ${chatRoomId}`);
        return;
      }

      const chatRoomData = chatRoomDoc.data();
      const members = chatRoomData?.members || [];
      const senderUid = message.senderId;

      // 送信者以外のメンバーに通知を送信
      for (const recipientUid of members) {
        if (recipientUid === senderUid) {
          continue; // 送信者には送信しない
        }

        // 受信者の FCM トークンを取得
        const recipientDoc = await db.collection("users").doc(recipientUid).get();
        if (!recipientDoc.exists) {
          continue;
        }

        const fcmToken = recipientDoc.data()?.fcmToken;
        if (!fcmToken) {
          console.log(`No FCM token for user ${recipientUid}`);
          continue;
        }

        const senderName = message.senderName || "不明なユーザー";

        const pushMessage = {
          notification: {
            title: senderName,
            body: message.text || "[メッセージ]",
          },
          data: {
            type: "directMessage",
            senderUid: senderUid,
            chatRoomId: chatRoomId,
            messageId: context.params.messageId,
            timestamp: new Date().toISOString(),
          },
          token: fcmToken,
        };

        await messaging.send(pushMessage);
        console.log(`Direct message notification sent to ${recipientUid} from ${senderUid}`);
      }
    } catch (error) {
      console.error(`Error sending direct message notification: ${error}`);
    }
  });
