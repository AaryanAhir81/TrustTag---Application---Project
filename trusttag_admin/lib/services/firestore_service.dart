import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:trusttag_admin/models/notification_model.dart';
import 'package:trusttag_admin/models/product_model.dart';
import 'package:trusttag_admin/models/service_history_model.dart';
import 'package:trusttag_admin/models/transfer_model.dart';
import 'package:trusttag_admin/models/user_model.dart';

class FirestoreService {
  static final FirestoreService _instance = FirestoreService._internal();
  factory FirestoreService() => _instance;
  FirestoreService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // -------------------------------------------------------------
  // PHASE 2: Live Analytics Streams
  // -------------------------------------------------------------

  /// Stream of total registered users count
  Stream<int> streamTotalUsersCount() {
    return _firestore
        .collection('users')
        .snapshots()
        .map((snapshot) => snapshot.docs.length);
  }

  /// Stream of total products count
  Stream<int> streamTotalProductsCount() {
    return _firestore
        .collection('products')
        .snapshots()
        .map((snapshot) => snapshot.docs.length);
  }

  /// Stream of verified passports count
  Stream<int> streamVerifiedProductsCount() {
    return _firestore
        .collection('products')
        .where('status', isEqualTo: 'Verified')
        .snapshots()
        .map((snapshot) => snapshot.docs.length);
  }

  /// Stream of pending verification count
  Stream<int> streamPendingProductsCount() {
    return _firestore
        .collection('products')
        .where('status', isEqualTo: 'Pending')
        .snapshots()
        .map((snapshot) => snapshot.docs.length);
  }

  /// Stream of active transfers count (status == 'Pending')
  Stream<int> streamActiveTransfersCount() {
    return _firestore
        .collection('transfers')
        .where('status', isEqualTo: 'Pending')
        .snapshots()
        .map((snapshot) => snapshot.docs.length);
  }

  // -------------------------------------------------------------
  // PHASE 3: Product Passport Management & Verification
  // -------------------------------------------------------------

  /// Stream all products
  Stream<List<ProductModel>> streamProducts() {
    return _firestore
        .collection('products')
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => ProductModel.fromFirestore(doc))
            .toList());
  }

  /// Stream only pending products for verification
  Stream<List<ProductModel>> streamPendingProducts() {
    return _firestore
        .collection('products')
        .where('status', isEqualTo: 'Pending')
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => ProductModel.fromFirestore(doc))
            .toList());
  }

  /// Verify product passport & send notification to owner
  Future<void> verifyProduct(
    String productId, {
    required String ownerId,
    required String productName,
  }) async {
    final batch = _firestore.batch();

    // 1. Update product status
    final productRef = _firestore.collection('products').doc(productId);
    batch.update(productRef, {
      'status': 'Verified',
      'rejectionReason': FieldValue.delete(),
    });

    // 2. Write notification to owner matching TrustTag DPP spec
    if (ownerId.isNotEmpty) {
      final notifRef = _firestore.collection('notifications').doc();
      batch.set(notifRef, {
        'userId': ownerId,
        'title': 'Product Verified',
        'description':
            "Your product '$productName' has been verified and is now live on Explore!",
        'type': 'verification',
        'targetId': productId,
        'isUnread': true,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }

    await batch.commit();
  }

  /// Reject / Request Changes on product passport & send notification to owner
  Future<void> rejectProduct(
    String productId, {
    required String ownerId,
    required String productName,
    required String reason,
  }) async {
    final batch = _firestore.batch();

    // 1. Update product status & record rejection reason
    final productRef = _firestore.collection('products').doc(productId);
    batch.update(productRef, {
      'status': 'Rejected',
      'rejectionReason': reason.trim(),
    });

    // 2. Write notification to owner matching TrustTag DPP spec
    if (ownerId.isNotEmpty) {
      final notifRef = _firestore.collection('notifications').doc();
      batch.set(notifRef, {
        'userId': ownerId,
        'title': 'Product Rejected',
        'description':
            "Your product '$productName' verification was rejected. Reason: ${reason.trim()}",
        'type': 'verification',
        'targetId': productId,
        'isUnread': true,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }

    await batch.commit();
  }

  /// Flag / Suspect product passport (maps to rejectProduct)
  Future<void> flagProduct(
    String productId, {
    required String ownerId,
    required String productName,
    String reason = 'Flagged for security review by Administrator',
  }) async {
    return rejectProduct(
      productId,
      ownerId: ownerId,
      productName: productName,
      reason: reason,
    );
  }

  /// Delete a product passport
  Future<void> deleteProduct(String productId) async {
    await _firestore.collection('products').doc(productId).delete();
  }

  // -------------------------------------------------------------
  // PHASE 4: Ownership Transfers Audit & Monitoring
  // -------------------------------------------------------------

  /// Stream all transfers
  Stream<List<TransferModel>> streamTransfers() {
    return _firestore
        .collection('transfers')
        .snapshots()
        .map((snapshot) {
          final list = snapshot.docs
              .map((doc) => TransferModel.fromFirestore(doc))
              .toList();
          // Sort client-side by createdAt if available (newest first)
          list.sort((a, b) {
            if (a.createdAt == null && b.createdAt == null) return 0;
            if (a.createdAt == null) return 1;
            if (b.createdAt == null) return -1;
            if (a.createdAt is Timestamp && b.createdAt is Timestamp) {
              return (b.createdAt as Timestamp).compareTo(a.createdAt as Timestamp);
            }
            return 0;
          });
          return list;
        });
  }

  /// Stream recent transfers for dashboard
  Stream<List<TransferModel>> streamRecentTransfers({int limit = 8}) {
    return _firestore
        .collection('transfers')
        .limit(limit)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => TransferModel.fromFirestore(doc))
            .toList());
  }

  // -------------------------------------------------------------
  // PHASE 5: User Management & Role Assignment
  // -------------------------------------------------------------

  /// Stream all users
  Stream<List<UserModel>> streamUsers() {
    return _firestore
        .collection('users')
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => UserModel.fromFirestore(doc)).toList());
  }

  /// Elevate or demote user role
  Future<void> updateUserRole(String uid, String newRole) async {
    await _firestore
        .collection('users')
        .doc(uid)
        .update({'role': newRole.toLowerCase()});
  }

  /// Stream devices/passports owned by a specific user
  Stream<List<ProductModel>> streamUserDevices(String ownerId) {
    return _firestore
        .collection('products')
        .where('ownerId', isEqualTo: ownerId)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => ProductModel.fromFirestore(doc))
            .toList());
  }

  // -------------------------------------------------------------
  // PHASE 6: System Alerts & Broadcast Notifications
  // -------------------------------------------------------------

  /// Stream all notifications
  Stream<List<NotificationModel>> streamNotifications({int limit = 50}) {
    return _firestore
        .collection('notifications')
        .limit(limit)
        .snapshots()
        .map((snapshot) {
          final list = snapshot.docs
              .map((doc) => NotificationModel.fromFirestore(doc))
              .toList();
          list.sort((a, b) {
            if (a.createdAt == null && b.createdAt == null) return 0;
            if (a.createdAt == null) return 1;
            if (b.createdAt == null) return -1;
            if (a.createdAt is Timestamp && b.createdAt is Timestamp) {
              return (b.createdAt as Timestamp).compareTo(a.createdAt as Timestamp);
            }
            return 0;
          });
          return list;
        });
  }

  /// Broadcast alert to all users or a specific user
  Future<void> sendBroadcastAlert({
    required String title,
    required String description,
    String? specificUserId,
    String? specificUserEmail,
  }) async {
    if (specificUserId != null && specificUserId.isNotEmpty) {
      // Send to single user
      await _firestore.collection('notifications').add({
        'userId': specificUserId,
        'userEmail': specificUserEmail ?? '',
        'title': title.trim(),
        'description': description.trim(),
        'type': 'system_alert',
        'isUnread': true,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } else {
      // Send broadcast to all users
      final usersSnap = await _firestore.collection('users').get();
      if (usersSnap.docs.isEmpty) {
        // Fallback global notification record
        await _firestore.collection('notifications').add({
          'userId': 'all',
          'userEmail': 'broadcast@trusttag.app',
          'title': title.trim(),
          'description': description.trim(),
          'type': 'system_alert',
          'isUnread': true,
          'createdAt': FieldValue.serverTimestamp(),
        });
        return;
      }

      // Batch write in chunks of up to 400
      final chunks = <List<QueryDocumentSnapshot>>[];
      for (var i = 0; i < usersSnap.docs.length; i += 400) {
        chunks.add(usersSnap.docs.sublist(
          i,
          i + 400 > usersSnap.docs.length ? usersSnap.docs.length : i + 400,
        ));
      }

      for (final chunk in chunks) {
        final batch = _firestore.batch();
        for (final userDoc in chunk) {
          final notifRef = _firestore.collection('notifications').doc();
          final userData = (userDoc.data() as Map<String, dynamic>?) ?? {};
          batch.set(notifRef, {
            'userId': userDoc.id,
            'userEmail': (userData['email'] as String? ?? '').toLowerCase(),
            'title': title.trim(),
            'description': description.trim(),
            'type': 'system_alert',
            'isUnread': true,
            'createdAt': FieldValue.serverTimestamp(),
          });
        }
        await batch.commit();
      }
    }
  }

  /// Mark notification as read
  Future<void> markNotificationAsRead(String notificationId) async {
    await _firestore
        .collection('notifications')
        .doc(notificationId)
        .update({'isUnread': false});
  }

  // -------------------------------------------------------------
  // PHASE 7: Service History & Maintenance Records
  // -------------------------------------------------------------

  /// Stream all service records across all products in real time
  Stream<List<ServiceHistoryModel>> streamAllServiceRecords() {
    return _firestore.collection('products').snapshots().map((snapshot) {
      final List<ServiceHistoryModel> allRecords = [];

      for (final doc in snapshot.docs) {
        final data = doc.data();
        final productId = doc.id;
        final productName = data['name'] as String? ?? 'Unnamed Product';
        final serialNumber = data['serialNumber'] as String? ?? 'N/A';
        final rawRecords = data['serviceRecords'] as List<dynamic>?;

        if (rawRecords != null && rawRecords.isNotEmpty) {
          for (var i = 0; i < rawRecords.length; i++) {
            final raw = rawRecords[i];
            if (raw is Map) {
              final map = Map<String, dynamic>.from(raw);
              allRecords.add(
                ServiceHistoryModel.fromProductMap(
                  productId: productId,
                  productName: productName,
                  serialNumber: serialNumber,
                  index: i,
                  map: map,
                ),
              );
            }
          }
        }
      }

      // Sort client-side: recent dates first if possible
      allRecords.sort((a, b) => b.date.compareTo(a.date));
      return allRecords;
    });
  }

  /// Add a new service record to a product passport & notify the owner
  Future<void> addServiceRecordToProduct({
    required String productId,
    required ServiceHistoryModel record,
    String? ownerId,
  }) async {
    final productRef = _firestore.collection('products').doc(productId);
    final docSnap = await productRef.get();
    if (!docSnap.exists) {
      throw Exception('Product document not found for id: $productId');
    }

    final data = docSnap.data() ?? {};
    final rawList = data['serviceRecords'] as List<dynamic>? ?? [];
    final serviceList =
        rawList.map((e) => Map<String, dynamic>.from(e as Map)).toList();

    final recordMap = {
      'id': record.id.isNotEmpty
          ? record.id
          : 'SR-${DateTime.now().millisecondsSinceEpoch}',
      'title': record.serviceType,
      'serviceType': record.serviceType,
      'provider': record.serviceCenter,
      'serviceCenter': record.serviceCenter,
      'date': record.date.isNotEmpty
          ? record.date
          : DateTime.now().toString().split(' ')[0],
      'cost': record.cost.isNotEmpty ? record.cost : 'Under Warranty',
      'status': record.status.name,
      'notes': record.notes,
      'createdAt': Timestamp.now(),
    };

    serviceList.add(recordMap);

    await productRef.update({
      'serviceRecords': serviceList,
    });

    if (ownerId != null && ownerId.isNotEmpty) {
      try {
        final notifRef = _firestore.collection('notifications').doc();
        await notifRef.set({
          'userId': ownerId,
          'title': 'New Service Record Logged',
          'description':
              "A service record '${record.serviceType}' was recorded for your device by an Administrator.",
          'type': 'service_record',
          'targetId': productId,
          'isUnread': true,
          'createdAt': FieldValue.serverTimestamp(),
        });
      } catch (_) {
        // Notification failure should not fail the service record operation
      }
    }
  }

  /// Update an existing service record inside a product passport
  Future<void> updateServiceRecordInProduct({
    required String productId,
    required int recordIndex,
    required ServiceHistoryModel updatedRecord,
  }) async {
    final productRef = _firestore.collection('products').doc(productId);
    final docSnap = await productRef.get();
    if (!docSnap.exists) return;

    final data = docSnap.data() ?? {};
    final rawList = data['serviceRecords'] as List<dynamic>? ?? [];
    final serviceList =
        rawList.map((e) => Map<String, dynamic>.from(e as Map)).toList();

    final updatedMap = {
      'id': updatedRecord.id,
      'title': updatedRecord.serviceType,
      'serviceType': updatedRecord.serviceType,
      'provider': updatedRecord.serviceCenter,
      'serviceCenter': updatedRecord.serviceCenter,
      'date': updatedRecord.date,
      'cost': updatedRecord.cost,
      'status': updatedRecord.status.name,
      'notes': updatedRecord.notes,
    };

    if (recordIndex >= 0 && recordIndex < serviceList.length) {
      serviceList[recordIndex] = updatedMap;
    } else {
      final matchIdx =
          serviceList.indexWhere((m) => m['id'] == updatedRecord.id);
      if (matchIdx != -1) {
        serviceList[matchIdx] = updatedMap;
      } else {
        serviceList.add(updatedMap);
      }
    }

    await productRef.update({'serviceRecords': serviceList});
  }

  /// Delete a service record from a product passport
  Future<void> deleteServiceRecordFromProduct({
    required String productId,
    required int recordIndex,
    String? recordId,
  }) async {
    final productRef = _firestore.collection('products').doc(productId);
    final docSnap = await productRef.get();
    if (!docSnap.exists) return;

    final data = docSnap.data() ?? {};
    final rawList = data['serviceRecords'] as List<dynamic>? ?? [];
    final serviceList =
        rawList.map((e) => Map<String, dynamic>.from(e as Map)).toList();

    if (recordIndex >= 0 && recordIndex < serviceList.length) {
      serviceList.removeAt(recordIndex);
    } else if (recordId != null && recordId.isNotEmpty) {
      serviceList.removeWhere((m) => m['id'] == recordId);
    }

    await productRef.update({'serviceRecords': serviceList});
  }
}
