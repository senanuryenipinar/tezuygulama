import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService {
  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;

  Future<String?> login(String email, String password) async {
    final result = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );

    final uid = result.user!.uid;

    final userDoc =
        await _firestore.collection('users').doc(uid).get();

    return userDoc['role'];
  }

  Future<void> register({
    required String email,
    required String password,
    required String role,
  }) async {
    final result = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );

    await _firestore.collection('users').doc(result.user!.uid).set({
      'email': email,
      'role': role,
    });
  }

  Future<void> logout() async {
    await _auth.signOut();
  }
}
