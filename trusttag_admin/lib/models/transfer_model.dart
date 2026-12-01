import 'package:cloud_firestore/cloud_firestore.dart';

class TransferModel {
  final String id;
  final String productId;
  final String productName;
  final String serialNumber;
  final String fromUserId;
  final String fromUserName;
  final String fromUserEmail;
  final String? toUserId;
  final String toUserName;
  final String toUserEmail;
  final String status; // 'Pending', 'Approved', 'Rejected', 'Cancelled'
  final dynamic createdAt;
  final dynamic resolvedAt;

  TransferModel({
    required this.id,
    required this.productId,
    required this.productName,
    required this.serialNumber,
    required this.fromUserId,
    required this.fromUserName,
    required this.fromUserEmail,
    this.toUserId,
    required this.toUserName,
    required this.toUserEmail,
    required this.status,
    this.createdAt,
    this.resolvedAt,
  });

  bool get isPending => status.toLowerCase() == 'pending';
  bool get isApproved => status.toLowerCase() == 'approved';
  bool get isRejected => status.toLowerCase() == 'rejected';
  bool get isCancelled => status.toLowerCase() == 'cancelled';

  factory TransferModel.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};
    return TransferModel.fromJson(data, doc.id);
  }

  factory TransferModel.fromJson(Map<String, dynamic> json, [String? docId]) {
    return TransferModel(
      id: docId ?? (json['id'] as String? ?? ''),
      productId: json['productId'] as String? ?? '',
      productName: json['productName'] as String? ?? 'Device',
      serialNumber: json['serialNumber'] as String? ?? 'N/A',
      fromUserId: json['fromUserId'] as String? ?? '',
      fromUserName: json['fromUserName'] as String? ?? 'Previous Owner',
      fromUserEmail: json['fromUserEmail'] as String? ?? '',
      toUserId: json['toUserId'] as String?,
      toUserName: json['toUserName'] as String? ?? 'New Owner',
      toUserEmail: json['toUserEmail'] as String? ?? '',
      status: json['status'] as String? ?? 'Pending',
      createdAt: json['createdAt'],
      resolvedAt: json['resolvedAt'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'productId': productId,
      'productName': productName,
      'serialNumber': serialNumber,
      'fromUserId': fromUserId,
      'fromUserName': fromUserName,
      'fromUserEmail': fromUserEmail,
      if (toUserId != null) 'toUserId': toUserId,
      'toUserName': toUserName,
      'toUserEmail': toUserEmail,
      'status': status,
      if (createdAt != null) 'createdAt': createdAt,
      if (resolvedAt != null) 'resolvedAt': resolvedAt,
    };
  }
}
