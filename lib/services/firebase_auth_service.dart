import 'package:firebase_auth/firebase_auth.dart';

class FirebaseAuthService {
  FirebaseAuthService(this.auth);

  final FirebaseAuth auth;
  Future<User>? _signIn;

  Future<User> user() async {
    final currentUser = auth.currentUser;
    if (currentUser != null) return currentUser;
    final signIn = _signIn ??= _signInAnonymously();
    try {
      return await signIn;
    } finally {
      if (identical(_signIn, signIn)) _signIn = null;
    }
  }

  Future<User> _signInAnonymously() async {
    final credential = await auth.signInAnonymously();
    return credential.user ??
        (throw StateError('Firebase sign-in returned no user.'));
  }

  Future<String> token(User user, {bool refresh = false}) async {
    final token = await user.getIdToken(refresh);
    if (token == null) {
      throw StateError('Firebase sign-in token is unavailable.');
    }
    return token;
  }
}
