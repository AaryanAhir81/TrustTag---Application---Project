import 'package:cloud_firestore/cloud_firestore.dart';

class NotificationModel {
  final String id;
  final String userId;
  final String userEmail;
  final String title;
  final String description;
  final String type; // 'transfer_request', 'transfer_approved', 'transfer_rejected', 'system_alert'
  final String? targetId;
  final bool isUnread;
  final dynamic createdAt;

  NotificationModel({
    required this.id,
    required this.userId,
    required this.userEmail,
    required this.title,
    required this.description,
    required this.type,
    this.targetId,
    this.isUnread = true,
    this.createdAt,
  });

  factory NotificationModel.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};
    return NotificationModel.fromJson(data, doc.id);
  }

  factory NotificationModel.fromJson(Map<String, dynamic> json, [String? docId]) {
    return NotificationModel(
      id: docId ?? (json['id'] as String? ?? ''),
      userId: json['userId'] as String? ?? '',
      userEmail: json['userEmail'] as String? ?? '',
      title: json['title'] as String? ?? 'System Notification',
      description: json['description'] as String? ?? (json['message'] as String? ?? ''),
      type: json['type'] as String? ?? 'system_alert',
      targetId: json['targetId'] as String?,
      isUnread: json['isUnread'] as bool? ?? true,
      createdAt: json['createdAt'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'userEmail': userEmail,
      'title': title,
      'description': description,
      'type': type,
      if (targetId != null) 'targetId': targetId,
      'isUnread': isUnread,
      if (createdAt != null) 'createdAt': createdAt,
    };
  }
}
