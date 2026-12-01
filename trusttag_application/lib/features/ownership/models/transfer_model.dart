import 'package:cloud_firestore/cloud_firestore.dart';

class TransferRequest {
  final String? id;
  final String productId;
  final String productName;
  final String serialNumber;
  final String fromUserId;
  final String fromUserName;
  final String fromUserEmail;
  final String toUserName;
  final String toUserEmail;
  final String? toUserId;
  final String? initiatorId; // UID of user who started this transfer/request
  final String status; // 'Pending', 'Approved', 'Rejected', 'Cancelled'
  final DateTime? createdAt;
  final DateTime? resolvedAt;

  TransferRequest({
    this.id,
    required this.productId,
    required this.productName,
    this.serialNumber = '',
    required this.fromUserId,
    required this.fromUserName,
    required this.fromUserEmail,
    required this.toUserName,
    required this.toUserEmail,
    this.toUserId,
    this.initiatorId,
    required this.status,
    this.createdAt,
    this.resolvedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'productId': productId,
      'productName': productName,
      'serialNumber': serialNumber,
      'fromUserId': fromUserId,
      'fromUserName': fromUserName,
      'fromUserEmail': fromUserEmail,
      'toUserName': toUserName,
      'toUserEmail': toUserEmail,
      'toUserId': toUserId,
      'initiatorId': initiatorId ?? fromUserId,
      'status': status,
      'createdAt': createdAt != null ? Timestamp.fromDate(createdAt!) : FieldValue.serverTimestamp(),
      'resolvedAt': resolvedAt != null ? Timestamp.fromDate(resolvedAt!) : null,
    };
  }

  factory TransferRequest.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};

    DateTime? createdDate;
    final createdTs = data['createdAt'];
    if (createdTs is Timestamp) {
      createdDate = createdTs.toDate();
    }

    DateTime? resolvedDate;
    final resolvedTs = data['resolvedAt'];
    if (resolvedTs is Timestamp) {
      resolvedDate = resolvedTs.toDate();
    }

    return TransferRequest(
      id: doc.id,
      productId: data['productId'] as String? ?? '',
      productName: data['productName'] as String? ?? 'Product',
      serialNumber: data['serialNumber'] as String? ?? '',
      fromUserId: data['fromUserId'] as String? ?? '',
      fromUserName: data['fromUserName'] as String? ?? 'Owner',
      fromUserEmail: data['fromUserEmail'] as String? ?? '',
      toUserName: data['toUserName'] as String? ?? 'Buyer',
      toUserEmail: data['toUserEmail'] as String? ?? '',
      toUserId: data['toUserId'] as String?,
      initiatorId: data['initiatorId'] as String?,
      status: data['status'] as String? ?? 'Pending',
      createdAt: createdDate,
      resolvedAt: resolvedDate,
    );
  }
}
