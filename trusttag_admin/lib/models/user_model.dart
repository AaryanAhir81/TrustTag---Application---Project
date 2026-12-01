import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String name;
  final String email;
  final String role;
  final String? phone;
  final String? photoBase64;
  final dynamic createdAt;

  UserModel({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    this.phone,
    this.photoBase64,
    this.createdAt,
  });

  bool get isAdmin => role.toLowerCase() == 'admin';

  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};
    return UserModel.fromJson(data, doc.id);
  }

  factory UserModel.fromJson(Map<String, dynamic> json, [String? id]) {
    return UserModel(
      uid: id ?? (json['uid'] as String? ?? ''),
      name: json['name'] as String? ?? 'Unknown User',
      email: (json['email'] as String? ?? '').toLowerCase(),
      role: json['role'] as String? ?? 'user',
      phone: json['phone'] as String?,
      photoBase64: json['photoBase64'] as String?,
      createdAt: json['createdAt'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'uid': uid,
      'name': name,
      'email': email.toLowerCase(),
      'role': role,
      if (phone != null) 'phone': phone,
      if (photoBase64 != null) 'photoBase64': photoBase64,
      if (createdAt != null) 'createdAt': createdAt,
    };
  }

  UserModel copyWith({
    String? uid,
    String? name,
    String? email,
    String? role,
    String? phone,
    String? photoBase64,
    dynamic createdAt,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role ?? this.role,
      phone: phone ?? this.phone,
      photoBase64: photoBase64 ?? this.photoBase64,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
