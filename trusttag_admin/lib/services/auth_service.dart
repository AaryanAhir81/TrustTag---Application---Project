import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:trusttag_admin/models/user_model.dart';

class AuthService {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  UserModel? _currentAdminUser;
  UserModel? get currentAdminUser => _currentAdminUser;

  Stream<User?> get authStateChanges => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  /// Stream of current admin user document from Firestore (real-time reactive updates)
  Stream<UserModel?> streamCurrentAdminUser() {
    final user = _auth.currentUser;
    if (user == null) {
      return Stream.value(null);
    }
    return _firestore
        .collection('users')
        .doc(user.uid)
        .snapshots()
        .map((doc) {
      if (!doc.exists) {
        return null;
      }
      final model = UserModel.fromFirestore(doc);
      _currentAdminUser = model;
      return model;
    });
  }

  /// Registers a new Administrator account with role == 'admin' in Firestore
  Future<UserModel> signUpAdmin({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim().toLowerCase(),
        password: password,
      );

      final user = credential.user;
      if (user == null) {
        throw Exception('Account creation failed: User object is null.');
      }

      await user.updateDisplayName(name.trim());

      final adminModel = UserModel(
        uid: user.uid,
        name: name.trim(),
        email: email.trim().toLowerCase(),
        role: 'admin',
        createdAt: FieldValue.serverTimestamp(),
      );

      // Store in Firestore users collection explicitly with role: 'admin'
      await _firestore
          .collection('users')
          .doc(user.uid)
          .set(adminModel.toJson());

      _currentAdminUser = adminModel;
      return adminModel;
    } on FirebaseAuthException catch (e) {
      String message;
      switch (e.code) {
        case 'email-already-in-use':
          message = 'An account already exists for this email address.';
          break;
        case 'invalid-email':
          message = 'The email address is invalid.';
          break;
        case 'weak-password':
          message = 'The password is too weak. Please choose a stronger password.';
          break;
        case 'operation-not-allowed':
          message = 'Email/password accounts are not enabled in Firebase Auth.';
          break;
        default:
          message = e.message ?? 'Registration failed.';
      }
      throw Exception(message);
    } catch (e) {
      rethrow;
    }
  }

  /// Signs in admin user with email and password, verifying role == 'admin'
  Future<UserModel> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim().toLowerCase(),
        password: password,
      );

      final user = credential.user;
      if (user == null) {
        throw Exception('Authentication failed: User account not found.');
      }

      // Fetch user profile from Firestore to enforce strict RBAC
      final doc = await _firestore.collection('users').doc(user.uid).get();

      if (!doc.exists) {
        await _auth.signOut();
        throw Exception('Access Denied: User profile does not exist in the database.');
      }

      final userModel = UserModel.fromFirestore(doc);

      if (!userModel.isAdmin) {
        // Enforce Phase 1 RBAC Gate:
        // Regular users (role == 'user' registered from the mobile app) must be blocked & signed out.
        await _auth.signOut();
        _currentAdminUser = null;
        throw Exception('Access Denied: Administrator privileges required.');
      }

      _currentAdminUser = userModel;
      return userModel;
    } on FirebaseAuthException catch (e) {
      String message;
      switch (e.code) {
        case 'user-not-found':
        case 'invalid-credential':
        case 'wrong-password':
          message = 'Invalid email or password. Please try again.';
          break;
        case 'user-disabled':
          message = 'This user account has been disabled.';
          break;
        case 'too-many-requests':
          message = 'Too many failed login attempts. Please try again later.';
          break;
        case 'network-request-failed':
          message = 'Network error: Check your internet connection.';
          break;
        default:
          message = e.message ?? 'Authentication error occurred.';
      }
      throw Exception(message);
    } catch (e) {
      rethrow;
    }
  }

  /// Verifies current session if already signed in
  Future<UserModel?> verifyCurrentSession() async {
    final user = _auth.currentUser;
    if (user == null) {
      _currentAdminUser = null;
      return null;
    }

    try {
      final doc = await _firestore.collection('users').doc(user.uid).get();
      if (!doc.exists) {
        await _auth.signOut();
        _currentAdminUser = null;
        return null;
      }
      final userModel = UserModel.fromFirestore(doc);
      if (!userModel.isAdmin) {
        await _auth.signOut();
        _currentAdminUser = null;
        return null;
      }
      _currentAdminUser = userModel;
      return userModel;
    } catch (_) {
      return null;
    }
  }

  /// Send password reset email
  Future<void> sendPasswordReset(String email) async {
    await _auth.sendPasswordResetEmail(email: email.trim().toLowerCase());
  }

  /// Sign out current user
  Future<void> signOut() async {
    _currentAdminUser = null;
    await _auth.signOut();
  }

  /// Updates current admin profile data (persisted to Firestore /users/{uid})
  Future<void> updateProfile({
    required String name,
    required String phone,
    String? photoBase64,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('No active admin session.');

    final updates = <String, dynamic>{
      'name': name.trim(),
      'phone': phone.trim(),
    };
    if (photoBase64 != null) {
      updates['photoBase64'] = photoBase64;
    }

    // Persist to Firestore with merge: true to ensure all fields are saved safely
    await _firestore
        .collection('users')
        .doc(user.uid)
        .set(updates, SetOptions(merge: true));

    // Also update Firebase Auth user profile display name
    try {
      await user.updateDisplayName(name.trim());
    } catch (_) {}

    // Update in-memory user cache
    if (_currentAdminUser != null) {
      _currentAdminUser = _currentAdminUser!.copyWith(
        name: name.trim(),
        phone: phone.trim(),
        photoBase64: photoBase64 ?? _currentAdminUser!.photoBase64,
      );
    }
  }

  /// Change current admin password with reauthentication
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = _auth.currentUser;
    if (user == null || user.email == null) {
      throw Exception('No active admin session.');
    }

    try {
      final cred = EmailAuthProvider.credential(
        email: user.email!,
        password: currentPassword,
      );
      await user.reauthenticateWithCredential(cred);
      await user.updatePassword(newPassword);
    } on FirebaseAuthException catch (e) {
      if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
        throw Exception('Current password is incorrect.');
      } else if (e.code == 'weak-password') {
        throw Exception('New password is too weak (must be at least 6 characters).');
      }
      throw Exception(e.message ?? 'Failed to update password.');
    }
  }
}
