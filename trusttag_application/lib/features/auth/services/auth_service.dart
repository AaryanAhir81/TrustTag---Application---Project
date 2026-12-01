import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  FirebaseAuth get _auth => FirebaseAuth.instance;
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  // Stream of user auth state (null if logged out, User if logged in)
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Current logged in user
  User? get currentUser {
    try {
      return _auth.currentUser;
    } catch (_) {
      return null;
    }
  }

  // Register with Email & Password
  Future<UserCredential> signUpWithEmailAndPassword({
    required String name,
    required String email,
    required String password,
    String role = 'user',
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    try {
      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: normalizedEmail,
        password: password,
      );

      final user = userCredential.user;
      if (user != null) {
        // Update display name on Firebase Auth profile
        await user.updateDisplayName(name);

        // Store user document in Firestore 'users' collection with role
        await _firestore.collection('users').doc(user.uid).set({
          'uid': user.uid,
          'name': name,
          'email': normalizedEmail,
          'role': role,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }

      return userCredential;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'email-already-in-use') {
        // If the email is registered in Firebase Auth (e.g. from prior tests or Firestore doc was deleted),
        // try signing in to recover and seamlessly restore their Firestore user profile document.
        try {
          final loginCredential = await _auth.signInWithEmailAndPassword(
            email: normalizedEmail,
            password: password,
          );
          final user = loginCredential.user;
          if (user != null) {
            await user.updateDisplayName(name);
            final userDoc = await _firestore.collection('users').doc(user.uid).get();
            if (!userDoc.exists) {
              await _firestore.collection('users').doc(user.uid).set({
                'uid': user.uid,
                'name': name,
                'email': normalizedEmail,
                'role': role,
                'createdAt': FieldValue.serverTimestamp(),
              });
            }
            return loginCredential;
          }
        } catch (_) {
          // If password does not match, throw original email-already-in-use exception
        }
      }
      rethrow;
    }
  }

  // Sign In with Email & Password
  Future<UserCredential> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    return await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  // Send Password Reset Email
  Future<void> sendPasswordResetEmail(String email) async {
    await _auth.sendPasswordResetEmail(email: email);
  }

  // Sign Out
  Future<void> signOut() async {
    await _auth.signOut();
  }

  // Get User Profile from Firestore
  Future<Map<String, dynamic>?> getUserProfile() async {
    final user = currentUser;
    if (user == null) return null;
    final doc = await _firestore.collection('users').doc(user.uid).get();
    return doc.data();
  }

  // Stream User Profile from Firestore
  Stream<DocumentSnapshot<Map<String, dynamic>>>? getUserProfileStream() {
    final user = currentUser;
    if (user == null) return null;
    return _firestore.collection('users').doc(user.uid).snapshots();
  }

  // Get user role ('admin' or 'user')
  Future<String> getUserRole([String? uid]) async {
    final targetUid = uid ?? currentUser?.uid;
    if (targetUid == null) return 'guest';
    final doc = await _firestore.collection('users').doc(targetUid).get();
    return doc.data()?['role'] as String? ?? 'user';
  }

  // Check if current user has administrator privileges
  Future<bool> isAdmin() async {
    return (await getUserRole()) == 'admin';
  }

  // Update User Profile in Firestore & Firebase Auth
  // Returns true if a verification email was sent for updating Auth email
  Future<bool> updateUserProfile({
    required String name,
    String? email,
    required String phone,
    String? photoBase64,
  }) async {
    final user = currentUser;
    if (user == null) throw Exception('No user is currently logged in.');

    await user.updateDisplayName(name);

    final Map<String, dynamic> updateData = {
      'name': name,
      'phone': phone,
      'updatedAt': FieldValue.serverTimestamp(),
    };

    bool emailVerificationSent = false;

    if (email != null && email.trim().isNotEmpty) {
      final normalizedEmail = email.trim().toLowerCase();
      updateData['email'] = normalizedEmail;

      // Update email on Firebase Auth account if changed
      if (user.email != null && normalizedEmail != user.email!.toLowerCase()) {
        try {
          await user.verifyBeforeUpdateEmail(normalizedEmail);
          emailVerificationSent = true;
        } on FirebaseAuthException catch (e) {
          debugPrint('Auth email update error: ${e.code} - ${e.message}');
          // If requires-recent-login or other error, rethrow so user is clearly informed
          rethrow;
        } catch (e) {
          debugPrint('Generic auth email update error: $e');
        }
      }
    }

    if (photoBase64 != null) {
      updateData['photoBase64'] = photoBase64;
    }

    await _firestore.collection('users').doc(user.uid).set(updateData, SetOptions(merge: true));
    return emailVerificationSent;
  }

  // Change Password with current password re-authentication
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = currentUser;
    if (user == null || user.email == null) {
      throw FirebaseAuthException(
        code: 'user-not-found',
        message: 'No authenticated user found.',
      );
    }

    final cred = EmailAuthProvider.credential(
      email: user.email!,
      password: currentPassword,
    );
    await user.reauthenticateWithCredential(cred);
    await user.updatePassword(newPassword);
  }

  // Convert Firebase error codes into friendly human-readable messages
  String getErrorMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
        return 'No user found with this email.';
      case 'wrong-password':
        return 'Incorrect current password. Please try again.';
      case 'invalid-credential':
        return 'Invalid credentials. Please check and try again.';
      case 'email-already-in-use':
        return 'An account already exists for this email in Firebase Auth. Please Log In, or delete it from Firebase Console -> Authentication -> Users.';
      case 'invalid-email':
        return 'The email address is not valid.';
      case 'weak-password':
        return 'The password is too weak. Please use at least 6 characters.';
      case 'requires-recent-login':
        return 'For security, please log out and log in again before changing password.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      case 'network-request-failed':
        return 'Network error. Please check your internet connection.';
      default:
        return e.message ?? 'An unexpected authentication error occurred.';
    }
  }
}
