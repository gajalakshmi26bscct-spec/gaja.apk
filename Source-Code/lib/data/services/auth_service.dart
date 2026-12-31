import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

class AuthService {
  AuthService({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  User? get currentUser => _auth.currentUser;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  Future<Map<String, dynamic>?> getProfile() async {
    final user = _auth.currentUser;
    if (user == null) return null;
    final snapshot =
        await _firestore.collection('users').doc(user.uid).get();
    return snapshot.data();
  }

  Future<void> updateProfile({
    required String name,
    required String email,
    required String phone,
    required String rationCardNumber,
    required String address,
    required String selectedShopId,
    required String selectedShopName,
    required String selectedShopAddress,
    required String selectedShopPhone,
    required String selectedShopTiming,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw FirebaseAuthException(code: 'no-user');
    await user.updateDisplayName(name);
    await _firestore.collection('users').doc(user.uid).set({
      'name': name,
      'email': email,
      'phone': phone,
      'rationCardNumber': rationCardNumber,
      'address': address,
      'selectedShop': {
        'id': selectedShopId,
        'name': selectedShopName,
        'address': selectedShopAddress,
        'phone': selectedShopPhone,
        'timing': selectedShopTiming,
      },
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> logout() => _auth.signOut();

  Future<UserCredential> registerShopOwner({
    required String ownerName,
    required String email,
    required String password,
    required String shopName,
    required String shopCode,
    required String address,
    required String contactNumber,
  }) async {
    final normalizedCode = shopCode.trim().toUpperCase();
    final existingShop = await _firestore
        .collection('shops')
        .where('shopCode', isEqualTo: normalizedCode)
        .limit(1)
        .get();
    if (existingShop.docs.isNotEmpty) {
      throw FirebaseAuthException(
        code: 'shop-code-in-use',
        message: 'A shop with this code is already registered.',
      );
    }

    final credential = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    final user = credential.user;
    if (user == null) {
      throw FirebaseAuthException(code: 'user-not-created');
    }

    await user.updateDisplayName(ownerName);
    final batch = _firestore.batch();
    final shopRef = _firestore.collection('shops').doc(normalizedCode);
    final profileRef = _firestore.collection('users').doc(user.uid);

    batch.set(profileRef, {
      'name': ownerName,
      'email': email,
      'phone': contactNumber,
      'role': 'shop_owner',
      'selectedShop': {
        'id': normalizedCode,
        'name': shopName,
        'address': address,
        'phone': contactNumber,
      },
      'createdAt': FieldValue.serverTimestamp(),
    });
    batch.set(shopRef, {
      'shopName': shopName,
      'shopCode': normalizedCode,
      'address': address,
      'contactNumber': contactNumber,
      'timing': '9:00 AM - 5:00 PM',
      'ownerUid': user.uid,
      'ownerName': ownerName,
      'ownerEmail': email,
      'verificationStatus': 'pending',
      'isOpen': false,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();
    return credential;
  }

  Future<UserCredential> register({
    required String name,
    required String email,
    required String phone,
    required String rationCardNumber,
    required String address,
    required String password,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );

    final user = credential.user;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'user-not-created',
        message: 'Unable to create the user account.',
      );
    }

    await user.updateDisplayName(name);
    await _firestore.collection('users').doc(user.uid).set({
      'name': name,
      'email': email,
      'phone': phone,
      'role': 'member',
      'rationCardNumber': rationCardNumber,
      'address': address,
      'selectedShop': {
        'id': 'green-valley',
        'name': 'Green Valley Ration Shop',
        'address': 'Main Road, Ward 12',
        'phone': '+91 98765 43210',
        'timing': '9:00 AM - 5:00 PM',
      },
      'createdAt': FieldValue.serverTimestamp(),
    });

    return credential;
  }

  Future<UserCredential> login({
    required String email,
    required String password,
  }) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    final user = credential.user;
    if (user != null) {
      final profile =
          await _firestore.collection('users').doc(user.uid).get();
      if (profile.data()?['accountStatus'] == 'suspended') {
        await _auth.signOut();
        throw FirebaseAuthException(
          code: 'account-suspended',
          message: 'This account has been suspended.',
        );
      }
    }
    return credential;
  }

  Future<void> sendPasswordReset(String email) {
    return _auth.sendPasswordResetEmail(email: email);
  }

  Future<String?> registerPushNotifications() async {
    final messaging = FirebaseMessaging.instance;
    await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    final token = await messaging.getToken();
    final user = _auth.currentUser;
    if (token != null && user != null) {
      await _firestore
          .collection('users')
          .doc(user.uid)
          .set({
        'fcmToken': token,
        'notificationsEnabled': true,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }
    return token;
  }

  Future<void> disablePushNotifications() async {
    final user = _auth.currentUser;
    if (user != null) {
      await FirebaseMessaging.instance.deleteToken();
      await _firestore.collection('users').doc(user.uid).set({
        'fcmToken': FieldValue.delete(),
        'notificationsEnabled': false,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }
  }
}
