import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:trusttag_application/features/ownership/models/transfer_model.dart';
import 'package:trusttag_application/features/product/models/product_model.dart';

class TransferService {
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;
  FirebaseAuth get _auth => FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _transfersCollection =>
      _firestore.collection('transfers');
  CollectionReference<Map<String, dynamic>> get _productsCollection =>
      _firestore.collection('products');
  CollectionReference<Map<String, dynamic>> get _notificationsCollection =>
      _firestore.collection('notifications');

  // Stream of incoming transfers addressed to current user's email
  Stream<List<TransferRequest>> getIncomingTransfersStream() {
    final email = _auth.currentUser?.email;
    if (email == null || email.isEmpty) {
      return Stream.value([]);
    }

    return _transfersCollection
        .where('toUserEmail', isEqualTo: email.toLowerCase())
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => TransferRequest.fromFirestore(doc)).toList());
  }

  // Stream of all pending transfers involving the current user:
  // - Incoming requests on products owned by current user (to approve/reject)
  // - Direct transfer offers sent to current user (to accept/decline)
  // - Outgoing requests made by current user
  Stream<List<TransferRequest>> getUserPendingTransfersStream() {
    final user = _auth.currentUser;
    if (user == null) {
      return Stream.value([]);
    }
    final uid = user.uid;
    final email = user.email?.trim().toLowerCase() ?? '';

    return _transfersCollection
        .where('status', isEqualTo: 'Pending')
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => TransferRequest.fromFirestore(doc))
          .where((t) {
            final matchesFrom = t.fromUserId == uid ||
                (email.isNotEmpty && t.fromUserEmail.trim().toLowerCase() == email);
            final matchesTo = (t.toUserId != null && t.toUserId == uid) ||
                (email.isNotEmpty && t.toUserEmail.trim().toLowerCase() == email);
            return matchesFrom || matchesTo;
          })
          .toList();
    });
  }

  // Stream of outgoing transfers initiated by current user
  Stream<List<TransferRequest>> getOutgoingTransfersStream() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      return Stream.value([]);
    }

    return _transfersCollection
        .where('fromUserId', isEqualTo: uid)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => TransferRequest.fromFirestore(doc)).toList());
  }

  // Request ownership of another user's product (Initiated by Buyer)
  Future<DocumentReference> requestOwnership({
    required Product product,
    String? message,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('Must be signed in to request ownership.');
    }
    if (product.ownerId == user.uid) {
      throw Exception('You already own this product.');
    }
    if (product.id == null || product.id!.isEmpty) {
      throw Exception('Product reference is invalid.');
    }

    // 1. Prevent duplicate pending requests for the same product by the same user
    final existingQuery = await _transfersCollection
        .where('productId', isEqualTo: product.id)
        .where('toUserId', isEqualTo: user.uid)
        .where('status', isEqualTo: 'Pending')
        .limit(1)
        .get();

    if (existingQuery.docs.isNotEmpty) {
      throw Exception('You already have a pending ownership request for this product.');
    }

    // 2. Fetch current owner user details to obtain their email if available
    String ownerEmail = '';
    if (product.ownerId != null && product.ownerId!.isNotEmpty) {
      try {
        final ownerDoc = await _firestore.collection('users').doc(product.ownerId).get();
        if (ownerDoc.exists) {
          ownerEmail = (ownerDoc.data()?['email'] as String? ?? '').toLowerCase();
        }
      } catch (_) {}
    }

    final buyerName = user.displayName?.isNotEmpty == true
        ? user.displayName!
        : (user.email ?? 'Interested Buyer');
    final buyerEmail = user.email?.toLowerCase() ?? '';

    final transfer = TransferRequest(
      productId: product.id!,
      productName: product.name,
      serialNumber: product.serialNumber,
      fromUserId: product.ownerId ?? '',
      fromUserName: product.owner,
      fromUserEmail: ownerEmail,
      toUserName: buyerName,
      toUserEmail: buyerEmail,
      toUserId: user.uid,
      initiatorId: user.uid, // Requested by buyer
      status: 'Pending',
      createdAt: DateTime.now(),
    );

    final docRef = await _transfersCollection.add(transfer.toMap());

    // 3. Notify the current product owner about the request
    if (product.ownerId != null && product.ownerId!.isNotEmpty) {
      await _notificationsCollection.add({
        'userId': product.ownerId,
        'userEmail': ownerEmail,
        'title': 'Ownership Request Received',
        'description': '$buyerName ($buyerEmail) requested ownership of your ${product.name} (SN: ${product.serialNumber}).',
        'type': 'transfer_request',
        'targetId': docRef.id,
        'isUnread': true,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }

    // 4. Notify the requester that the request was submitted
    await _notificationsCollection.add({
      'userId': user.uid,
      'userEmail': buyerEmail,
      'title': 'Request Submitted',
      'description': 'Your ownership request for ${product.name} has been sent to ${product.owner}. Awaiting owner approval.',
      'type': 'request_submitted',
      'targetId': docRef.id,
      'isUnread': true,
      'createdAt': FieldValue.serverTimestamp(),
    });

    return docRef;
  }

  // Initiate an ownership transfer (Initiated by Current Owner to a recipient)
  Future<DocumentReference> initiateTransfer({
    required Product product,
    required String toUserName,
    required String toUserEmail,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('Must be signed in to initiate a transfer.');
    }

    final normalizedToEmail = toUserEmail.trim().toLowerCase();

    // Check if recipient is an existing TrustTag registered user
    String? recipientUid;
    String recipientName = toUserName.trim();
    try {
      final userQuery = await _firestore
          .collection('users')
          .where('email', isEqualTo: normalizedToEmail)
          .limit(1)
          .get();
      if (userQuery.docs.isNotEmpty) {
        final doc = userQuery.docs.first;
        recipientUid = doc.id;
        final docName = doc.data()['name'] as String?;
        if (docName != null && docName.isNotEmpty) {
          recipientName = docName;
        }
      }
    } catch (_) {}

    final transfer = TransferRequest(
      productId: product.id ?? '',
      productName: product.name,
      serialNumber: product.serialNumber,
      fromUserId: user.uid,
      fromUserName: user.displayName?.isNotEmpty == true ? user.displayName! : 'TrustTag Owner',
      fromUserEmail: user.email?.toLowerCase() ?? '',
      toUserName: recipientName,
      toUserEmail: normalizedToEmail,
      toUserId: recipientUid,
      initiatorId: user.uid, // Initiated by owner
      status: 'Pending',
      createdAt: DateTime.now(),
    );

    final docRef = await _transfersCollection.add(transfer.toMap());

    // 1. Send confirmation notification to sender
    await _notificationsCollection.add({
      'userId': user.uid,
      'userEmail': user.email?.toLowerCase() ?? '',
      'title': 'Transfer Initiated',
      'description': 'You requested to transfer ownership of ${product.name} to $recipientName ($normalizedToEmail).',
      'type': 'transfer_pending',
      'targetId': docRef.id,
      'isUnread': true,
      'createdAt': FieldValue.serverTimestamp(),
    });

    // 2. Send notification to recipient so they can accept or reject
    // Write both recipientUid (if found) AND normalizedToEmail so queries always catch it
    await _notificationsCollection.add({
      'userId': recipientUid ?? '',
      'userEmail': normalizedToEmail,
      'title': 'Ownership Transfer Request',
      'description': '${transfer.fromUserName} wants to transfer ownership of ${product.name} (SN: ${product.serialNumber}) to you.',
      'type': 'transfer_request',
      'targetId': docRef.id,
      'isUnread': true,
      'createdAt': FieldValue.serverTimestamp(),
    });

    return docRef;
  }

  // Accept incoming transfer: Uses Firestore runTransaction for atomic guarantee
  Future<void> acceptTransfer(TransferRequest transfer) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('Must be signed in.');

    final transferRef = _transfersCollection.doc(transfer.id);
    final productRef = transfer.productId.isNotEmpty
        ? _productsCollection.doc(transfer.productId)
        : null;

    // Determine new owner ID and Name depending on who initiated:
    // Case 1: Buyer requested ownership -> toUserId is the buyer who requested.
    // Case 2: Owner sent transfer to recipient -> toUserId might be filled, or user accepting is the recipient.
    final String newOwnerId = (transfer.toUserId != null && transfer.toUserId!.isNotEmpty)
        ? transfer.toUserId!
        : user.uid;
    final String newOwnerName = transfer.toUserName.isNotEmpty
        ? transfer.toUserName
        : (user.displayName?.isNotEmpty == true ? user.displayName! : (user.email ?? 'TrustTag Owner'));

    await _firestore.runTransaction((transaction) async {
      // 1. Read the transfer document to ensure it's still Pending
      final transferSnapshot = await transaction.get(transferRef);
      if (!transferSnapshot.exists) {
        throw Exception('Transfer request no longer exists.');
      }
      final currentStatus = transferSnapshot.data()?['status'] as String?;
      if (currentStatus != 'Pending') {
        throw Exception('Transfer has already been $currentStatus.');
      }

      // 2. Read the product document to ensure the sender still owns it
      if (productRef != null) {
        final productSnapshot = await transaction.get(productRef);
        if (!productSnapshot.exists) {
          throw Exception('The associated product no longer exists.');
        }
        final currentOwnerId = productSnapshot.data()?['ownerId'] as String?;
        if (currentOwnerId != transfer.fromUserId) {
          throw Exception('The product is no longer owned by the transfer sender.');
        }

        // Update product ownership atomically to the new owner
        transaction.update(productRef, {
          'ownerId': newOwnerId,
          'owner': newOwnerName,
          'status': 'Verified',
        });
      }

      // Update transfer status
      transaction.update(transferRef, {
        'status': 'Approved',
        'toUserId': newOwnerId,
        'resolvedAt': FieldValue.serverTimestamp(),
      });
    });

    // 3. Dispatch notifications to both parties
    try {
      // Recipient (now new owner)
      await _notificationsCollection.add({
        'userId': newOwnerId,
        'userEmail': transfer.toUserEmail,
        'title': 'Ownership Received',
        'description': 'You are now the verified owner of ${transfer.productName}.',
        'type': 'transfer_approved',
        'targetId': transfer.productId,
        'isUnread': true,
        'createdAt': FieldValue.serverTimestamp(),
      });

      // Sender (previous owner)
      if (transfer.fromUserId.isNotEmpty) {
        await _notificationsCollection.add({
          'userId': transfer.fromUserId,
          'userEmail': transfer.fromUserEmail,
          'title': 'Transfer Completed',
          'description': '${transfer.productName} has been transferred to $newOwnerName.',
          'type': 'transfer_approved',
          'targetId': transfer.productId,
          'isUnread': true,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
    } catch (e) {
      debugPrint('Notification dispatch error: $e');
    }
  }

  // Cancel an outgoing transfer (sender cancels)
  Future<void> cancelTransfer(TransferRequest transfer) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('Must be signed in.');
    if (transfer.fromUserId != user.uid) {
      throw Exception('Only the transfer sender can cancel this request.');
    }

    await _transfersCollection.doc(transfer.id).update({
      'status': 'Cancelled',
      'resolvedAt': FieldValue.serverTimestamp(),
    });

    // Notify recipient that transfer was cancelled
    if (transfer.toUserId != null && transfer.toUserId!.isNotEmpty) {
      try {
        await _notificationsCollection.add({
          'userId': transfer.toUserId!,
          'title': 'Transfer Cancelled',
          'description': '${transfer.fromUserName} cancelled the transfer request for ${transfer.productName}.',
          'type': 'transfer_cancelled',
          'targetId': transfer.productId,
          'isUnread': true,
          'createdAt': FieldValue.serverTimestamp(),
        });
      } catch (e) {
        debugPrint('Notification dispatch error: $e');
      }
    }
  }

  // Reject or decline a transfer
  Future<void> rejectTransfer(TransferRequest transfer) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('Must be signed in.');

    await _transfersCollection.doc(transfer.id).update({
      'status': 'Rejected',
      'resolvedAt': FieldValue.serverTimestamp(),
    });

    // Notify sender that transfer was rejected
    if (transfer.fromUserId.isNotEmpty) {
      await _notificationsCollection.add({
        'userId': transfer.fromUserId,
        'title': 'Transfer Declined',
        'description': '${transfer.toUserName} declined the transfer request for ${transfer.productName}.',
        'type': 'transfer_rejected',
        'targetId': transfer.productId,
        'isUnread': true,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }
}
