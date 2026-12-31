import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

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
  }) {
    return _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  Future<void> sendPasswordReset(String email) {
    return _auth.sendPasswordResetEmail(email: email);
  }
}
