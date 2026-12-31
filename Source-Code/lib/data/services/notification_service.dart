import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class NotificationService {
  NotificationService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  Stream<QuerySnapshot<Map<String, dynamic>>> get notifications {
    final user = _auth.currentUser;
    if (user == null) {
      return Stream<QuerySnapshot<Map<String, dynamic>>>.empty();
    }
    return _firestore
        .collection('users')
        .doc(user.uid)
        .collection('notifications')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  Future<void> markAsRead(String notificationId) {
    final user = _auth.currentUser;
    if (user == null) return Future.value();
    return _firestore
        .collection('users')
        .doc(user.uid)
        .collection('notifications')
        .doc(notificationId)
        .set({
      'isRead': true,
      'readAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> markAllAsRead(List<QueryDocumentSnapshot<Map<String, dynamic>>> docs) async {
    final user = _auth.currentUser;
    if (user == null) return;
    final batch = _firestore.batch();
    for (final doc in docs) {
      if (doc.data()['isRead'] == true) continue;
      batch.set(doc.reference, {
        'isRead': true,
        'readAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }
    await batch.commit();
  }

  Future<void> createNotification({
    required String userId,
    required String title,
    required String message,
    required String type,
  }) {
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('notifications')
        .add({
      'title': title,
      'message': message,
      'type': type,
      'isRead': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> notifySelectedShopMembers({
    required String shopId,
    required String title,
    required String message,
    required String type,
  }) async {
    final members = await _firestore
        .collection('users')
        .where('selectedShop.id', isEqualTo: shopId)
        .get();
    final batch = _firestore.batch();
    for (final member in members.docs) {
      final notificationRef = member.reference.collection('notifications').doc();
      batch.set(notificationRef, {
        'title': title,
        'message': message,
        'type': type,
        'isRead': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
  }
}
