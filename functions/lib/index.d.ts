import * as functions from "firebase-functions";
export declare const sendFollowNotification: functions.CloudFunction<functions.firestore.QueryDocumentSnapshot>;
export declare const sendLikeNotification: functions.CloudFunction<functions.firestore.QueryDocumentSnapshot>;
export declare const sendReplyNotification: functions.CloudFunction<functions.firestore.QueryDocumentSnapshot>;
export declare const sendDirectMessageNotification: functions.CloudFunction<functions.firestore.QueryDocumentSnapshot>;
