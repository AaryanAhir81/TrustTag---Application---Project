import 'package:cloud_firestore/cloud_firestore.dart';

class ProductModel {
  final String id;
  final String name;
  final String brand;
  final String model;
  final String category;
  final String serialNumber;
  final String status; // 'Pending', 'Verified', 'Rejected'
  final String condition; // 'New', 'Excellent', 'Good', 'Fair'
  final String owner;
  final String ownerId;
  final String purchaseDate;
  final String price;
  final String seller;
  final String warrantyStart;
  final String warrantyEnd;
  final String? imageBase64;
  final List<Map<String, dynamic>> documents;
  final List<Map<String, dynamic>> serviceRecords;
  final String? rejectionReason;
  final dynamic createdAt;

  ProductModel({
    required this.id,
    required this.name,
    required this.brand,
    required this.model,
    required this.category,
    required this.serialNumber,
    required this.status,
    required this.condition,
    required this.owner,
    required this.ownerId,
    required this.purchaseDate,
    required this.price,
    required this.seller,
    required this.warrantyStart,
    required this.warrantyEnd,
    this.imageBase64,
    this.documents = const [],
    this.serviceRecords = const [],
    this.rejectionReason,
    this.createdAt,
  });

  bool get isVerified => status.toLowerCase() == 'verified';
  bool get isPending => status.toLowerCase() == 'pending';
  bool get isRejected =>
      status.toLowerCase() == 'rejected' || status.toLowerCase() == 'flagged';
  bool get isTransferred => status.toLowerCase() == 'transferred';

  factory ProductModel.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};
    return ProductModel.fromJson(data, doc.id);
  }

  factory ProductModel.fromJson(Map<String, dynamic> json, [String? docId]) {
    final docsList = (json['documents'] as List<dynamic>?)
            ?.map((e) => Map<String, dynamic>.from(e as Map))
            .toList() ??
        [];
    final serviceList = (json['serviceRecords'] as List<dynamic>?)
            ?.map((e) => Map<String, dynamic>.from(e as Map))
            .toList() ??
        [];

    return ProductModel(
      id: docId ?? (json['id'] as String? ?? ''),
      name: json['name'] as String? ?? 'Unnamed Product',
      brand: json['brand'] as String? ?? '',
      model: json['model'] as String? ?? '',
      category: json['category'] as String? ?? 'General',
      serialNumber: json['serialNumber'] as String? ?? 'N/A',
      status: json['status'] as String? ?? 'Pending',
      condition: json['condition'] as String? ?? 'Good',
      owner: json['owner'] as String? ?? 'Unknown',
      ownerId: json['ownerId'] as String? ?? '',
      purchaseDate: json['purchaseDate'] as String? ?? '',
      price: json['price'] as String? ?? '',
      seller: json['seller'] as String? ?? '',
      warrantyStart: json['warrantyStart'] as String? ?? '',
      warrantyEnd: json['warrantyEnd'] as String? ?? '',
      imageBase64: json['imageBase64'] as String?,
      documents: docsList,
      serviceRecords: serviceList,
      rejectionReason: json['rejectionReason'] as String?,
      createdAt: json['createdAt'],
    );
  }

  ProductModel copyWith({
    String? id,
    String? name,
    String? brand,
    String? model,
    String? category,
    String? serialNumber,
    String? status,
    String? condition,
    String? owner,
    String? ownerId,
    String? purchaseDate,
    String? price,
    String? seller,
    String? warrantyStart,
    String? warrantyEnd,
    String? imageBase64,
    List<Map<String, dynamic>>? documents,
    List<Map<String, dynamic>>? serviceRecords,
    String? rejectionReason,
    dynamic createdAt,
  }) {
    return ProductModel(
      id: id ?? this.id,
      name: name ?? this.name,
      brand: brand ?? this.brand,
      model: model ?? this.model,
      category: category ?? this.category,
      serialNumber: serialNumber ?? this.serialNumber,
      status: status ?? this.status,
      condition: condition ?? this.condition,
      owner: owner ?? this.owner,
      ownerId: ownerId ?? this.ownerId,
      purchaseDate: purchaseDate ?? this.purchaseDate,
      price: price ?? this.price,
      seller: seller ?? this.seller,
      warrantyStart: warrantyStart ?? this.warrantyStart,
      warrantyEnd: warrantyEnd ?? this.warrantyEnd,
      imageBase64: imageBase64 ?? this.imageBase64,
      documents: documents ?? this.documents,
      serviceRecords: serviceRecords ?? this.serviceRecords,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'brand': brand,
      'model': model,
      'category': category,
      'serialNumber': serialNumber,
      'status': status,
      'condition': condition,
      'owner': owner,
      'ownerId': ownerId,
      'purchaseDate': purchaseDate,
      'price': price,
      'seller': seller,
      'warrantyStart': warrantyStart,
      'warrantyEnd': warrantyEnd,
      if (imageBase64 != null) 'imageBase64': imageBase64,
      'documents': documents,
      'serviceRecords': serviceRecords,
      if (rejectionReason != null) 'rejectionReason': rejectionReason,
      if (createdAt != null) 'createdAt': createdAt,
    };
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProductModel &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}
