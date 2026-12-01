class AdminProfileModel {
  String name;
  String email;
  String phone;
  String role;
  String? photoBase64;

  AdminProfileModel({
    required this.name,
    required this.email,
    required this.phone,
    required this.role,
    this.photoBase64,
  });

  factory AdminProfileModel.fromJson(Map<String, dynamic> json) {
    return AdminProfileModel(
      name: json['name'] ?? 'Admin',
      email: json['email'] ?? 'admin@trusttag.app',
      phone: json['phone'] ?? '',
      role: json['role'] ?? 'Administrator',
      photoBase64: json['photoBase64'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'email': email,
      'phone': phone,
      'role': role,
      if (photoBase64 != null) 'photoBase64': photoBase64,
    };
  }
}
