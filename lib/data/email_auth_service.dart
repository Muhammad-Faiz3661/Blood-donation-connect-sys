import 'package:firebase_auth/firebase_auth.dart';

class AuthenticatedIdentity {
  const AuthenticatedIdentity({
    required this.uid,
    required this.email,
    required this.isEmailVerified,
  });

  final String uid;
  final String email;
  final bool isEmailVerified;
}

class EmailAuthException implements Exception {
  const EmailAuthException(this.code);

  final String code;
}

abstract interface class EmailAuthService {
  AuthenticatedIdentity? get currentUser;

  Future<AuthenticatedIdentity> createAccount({
    required String email,
    required String password,
  });

  Future<AuthenticatedIdentity> signIn({
    required String email,
    required String password,
  });

  Future<AuthenticatedIdentity?> reloadCurrentUser();

  Future<void> sendVerificationEmail();

  Future<void> signOut();
}

class FirebaseEmailAuthService implements EmailAuthService {
  FirebaseAuth get _auth => FirebaseAuth.instance;

  @override
  AuthenticatedIdentity? get currentUser => _identity(_auth.currentUser);

  @override
  Future<AuthenticatedIdentity> createAccount({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      return _identity(credential.user);
    } on FirebaseAuthException catch (error) {
      throw EmailAuthException(error.code);
    }
  }

  @override
  Future<AuthenticatedIdentity> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      return _identity(credential.user);
    } on FirebaseAuthException catch (error) {
      throw EmailAuthException(error.code);
    }
  }

  @override
  Future<AuthenticatedIdentity?> reloadCurrentUser() async {
    final user = _auth.currentUser;
    if (user == null) return null;
    try {
      await user.reload();
      return _identity(_auth.currentUser);
    } on FirebaseAuthException catch (error) {
      throw EmailAuthException(error.code);
    }
  }

  @override
  Future<void> sendVerificationEmail() async {
    final user = _auth.currentUser;
    if (user == null) throw const EmailAuthException('no-current-user');
    try {
      await user.sendEmailVerification();
    } on FirebaseAuthException catch (error) {
      throw EmailAuthException(error.code);
    }
  }

  @override
  Future<void> signOut() => _auth.signOut();

  AuthenticatedIdentity _identity(User? user) {
    if (user == null || user.email == null) {
      throw const EmailAuthException('missing-user-email');
    }
    return AuthenticatedIdentity(
      uid: user.uid,
      email: user.email!,
      isEmailVerified: user.emailVerified,
    );
  }
}
