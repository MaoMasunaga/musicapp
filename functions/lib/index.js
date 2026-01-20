"use strict";
var __createBinding = (this && this.__createBinding) || (Object.create ? (function(o, m, k, k2) {
    if (k2 === undefined) k2 = k;
    var desc = Object.getOwnPropertyDescriptor(m, k);
    if (!desc || ("get" in desc ? !m.__esModule : desc.writable || desc.configurable)) {
      desc = { enumerable: true, get: function() { return m[k]; } };
    }
    Object.defineProperty(o, k2, desc);
}) : (function(o, m, k, k2) {
    if (k2 === undefined) k2 = k;
    o[k2] = m[k];
}));
var __setModuleDefault = (this && this.__setModuleDefault) || (Object.create ? (function(o, v) {
    Object.defineProperty(o, "default", { enumerable: true, value: v });
}) : function(o, v) {
    o["default"] = v;
});
var __importStar = (this && this.__importStar) || (function () {
    var ownKeys = function(o) {
        ownKeys = Object.getOwnPropertyNames || function (o) {
            var ar = [];
            for (var k in o) if (Object.prototype.hasOwnProperty.call(o, k)) ar[ar.length] = k;
            return ar;
        };
        return ownKeys(o);
    };
    return function (mod) {
        if (mod && mod.__esModule) return mod;
        var result = {};
        if (mod != null) for (var k = ownKeys(mod), i = 0; i < k.length; i++) if (k[i] !== "default") __createBinding(result, mod, k[i]);
        __setModuleDefault(result, mod);
        return result;
    };
})();
Object.defineProperty(exports, "__esModule", { value: true });
exports.sendDirectMessageNotification = exports.sendReplyNotification = exports.sendLikeNotification = exports.sendFollowNotification = void 0;
const functions = __importStar(require("firebase-functions"));
const admin = __importStar(require("firebase-admin"));
admin.initializeApp();
const db = admin.firestore();
const messaging = admin.messaging();
exports.sendFollowNotification = functions
    .region("asia-northeast1")
    .firestore
    .document("users/{userId}/followers/{followerId}")
    .onCreate(async (snap, context) => {
    const recipientUserId = context.params.userId;
    const followerId = context.params.followerId;
    try {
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
    }
    catch (error) {
        console.error(`Error sending follow notification: ${error}`);
    }
});
exports.sendLikeNotification = functions
    .region("asia-northeast1")
    .firestore
    .document("posts/{postId}/likes/{userId}")
    .onCreate(async (snap, context) => {
    const postId = context.params.postId;
    const likerId = context.params.userId;
    try {
        const postDoc = await db.collection("posts").doc(postId).get();
        const likerDoc = await db.collection("users").doc(likerId).get();
        if (!postDoc.exists || !likerDoc.exists) {
            return;
        }
        const postOwnerId = postDoc.data()?.creatorUid;
        const likerName = likerDoc.data()?.displayName || "不明なユーザー";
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
    }
    catch (error) {
        console.error(`Error sending like notification: ${error}`);
    }
});
exports.sendReplyNotification = functions
    .region("asia-northeast1")
    .firestore
    .document("posts/{postId}/replies/{replyId}")
    .onCreate(async (snap, context) => {
    const postId = context.params.postId;
    const reply = snap.data();
    try {
        const postDoc = await db.collection("posts").doc(postId).get();
        const replierDoc = await db.collection("users").doc(reply.creatorUid).get();
        if (!postDoc.exists || !replierDoc.exists) {
            return;
        }
        const postOwnerId = postDoc.data()?.creatorUid;
        const replierName = replierDoc.data()?.displayName || "不明なユーザー";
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
    }
    catch (error) {
        console.error(`Error sending reply notification: ${error}`);
    }
});
exports.sendDirectMessageNotification = functions
    .region("asia-northeast1")
    .firestore
    .document("chat_rooms/{chatRoomId}/messages/{messageId}")
    .onCreate(async (snap, context) => {
    const message = snap.data();
    const chatRoomId = context.params.chatRoomId;
    try {
        const chatRoomDoc = await db.collection("chat_rooms").doc(chatRoomId).get();
        if (!chatRoomDoc.exists) {
            console.log(`Chat room document not found: ${chatRoomId}`);
            return;
        }
        const chatRoomData = chatRoomDoc.data();
        const members = chatRoomData?.members || [];
        const senderUid = message.senderId;
        for (const recipientUid of members) {
            if (recipientUid === senderUid) {
                continue;
            }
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
    }
    catch (error) {
        console.error(`Error sending direct message notification: ${error}`);
    }
});
//# sourceMappingURL=index.js.map