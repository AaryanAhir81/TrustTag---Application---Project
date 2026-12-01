import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class AppNotification {
  final String? id;
  final String userId;
  final String title;
  final String description;
  final String type; // 'general', 'transfer_approved', 'transfer_rejected', 'transfer_request'
  final bool isUnread;
  final String? targetId;
  final DateTime? createdAt;

  AppNotification({
    this.id,
    required this.userId,
    required this.title,
    required this.description,
    required this.type,
    this.isUnread = true,
    this.targetId,
    this.createdAt,
  });

  IconData get icon {
    if (type.contains('approved') || title.contains('Approved') || title.contains('Registered')) {
      return Icons.check_circle;
    } else if (type.contains('rejected') || title.contains('Rejected')) {
      return Icons.cancel_outlined;
    } else if (type.contains('transfer') || title.contains('Transfer')) {
      return Icons.swap_horiz;
    }
    return Icons.notifications_none;
  }

  Color get iconColor {
    if (type.contains('approved') || title.contains('Approved') || title.contains('Registered')) {
      return Colors.green;
    } else if (type.contains('rejected') || title.contains('Rejected')) {
      return Colors.red;
    } else if (type.contains('transfer') || title.contains('Transfer')) {
      return Colors.blue;
    }
    return Colors.amber;
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'title': title,
      'description': description,
      'type': type,
      'isUnread': isUnread,
      'targetId': targetId,
      'createdAt': createdAt != null ? Timestamp.fromDate(createdAt!) : FieldValue.serverTimestamp(),
    };
  }

  factory AppNotification.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};

    DateTime? createdDate;
    final createdTs = data['createdAt'];
    if (createdTs is Timestamp) {
      createdDate = createdTs.toDate();
    }

    return AppNotification(
      id: doc.id,
      userId: data['userId'] as String? ?? '',
      title: data['title'] as String? ?? 'Notification',
      description: data['description'] as String? ?? '',
      type: data['type'] as String? ?? 'general',
      isUnread: data['isUnread'] as bool? ?? true,
      targetId: data['targetId'] as String?,
      createdAt: createdDate,
    );
  }
}
