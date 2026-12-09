import 'package:firebase_auth/firebase_auth.dart';

class FirebaseAuthService {
  final FirebaseAuth auth;
  FirebaseAuthService(this.auth);

  Future<User> user() async {
    final existing = auth.currentUser;
    if (existing != null) return existing;
    final credential = await auth.signInAnonymously();
    final account = credential.user;
    if (account == null) {
      throw StateError('Firebase sign-in did not return an account.');
    }
    return account;
  }

  Future<String> token(User account, {bool refresh = false}) async {
    final token = await account.getIdToken(refresh);
    if (token == null || token.isEmpty) {
      throw StateError('Missing Firebase ID token.');
    }
    return token;
  }
}
