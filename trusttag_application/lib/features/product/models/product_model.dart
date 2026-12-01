import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class Product {
  final String? id;
  final String name;
  final String model;
  final String brand;
  final String category;
  final String serialNumber;
  final String status;
  final Color statusColor;
  final String condition;
  final String owner;
  final String? ownerId;
  final String assetPath;
  final String? purchaseDate;
  final String? price;
  final String? seller;
  final String? warrantyStart;
  final String? warrantyEnd;
  final String? imageBase64;
  final String? imageUrl;
  final List<Map<String, dynamic>> documents;
  final List<Map<String, dynamic>> serviceRecords;
  final DateTime? createdAt;

  Product({
    this.id,
    required this.name,
    required this.model,
    this.brand = '',
    this.category = '',
    this.serialNumber = '',
    required this.status,
    required this.statusColor,
    required this.condition,
    required this.owner,
    this.ownerId,
    required this.assetPath,
    this.purchaseDate,
    this.price,
    this.seller,
    this.warrantyStart,
    this.warrantyEnd,
    this.imageBase64,
    this.imageUrl,
    this.documents = const [],
    this.serviceRecords = const [],
    this.createdAt,
  });

  Product copyWith({
    String? id,
    String? name,
    String? model,
    String? brand,
    String? category,
    String? serialNumber,
    String? status,
    Color? statusColor,
    String? condition,
    String? owner,
    String? ownerId,
    String? assetPath,
    String? purchaseDate,
    String? price,
    String? seller,
    String? warrantyStart,
    String? warrantyEnd,
    String? imageBase64,
    String? imageUrl,
    List<Map<String, dynamic>>? documents,
    List<Map<String, dynamic>>? serviceRecords,
    DateTime? createdAt,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      model: model ?? this.model,
      brand: brand ?? this.brand,
      category: category ?? this.category,
      serialNumber: serialNumber ?? this.serialNumber,
      status: status ?? this.status,
      statusColor: statusColor ?? this.statusColor,
      condition: condition ?? this.condition,
      owner: owner ?? this.owner,
      ownerId: ownerId ?? this.ownerId,
      assetPath: assetPath ?? this.assetPath,
      purchaseDate: purchaseDate ?? this.purchaseDate,
      price: price ?? this.price,
      seller: seller ?? this.seller,
      warrantyStart: warrantyStart ?? this.warrantyStart,
      warrantyEnd: warrantyEnd ?? this.warrantyEnd,
      imageBase64: imageBase64 ?? this.imageBase64,
      imageUrl: imageUrl ?? this.imageUrl,
      documents: documents ?? this.documents,
      serviceRecords: serviceRecords ?? this.serviceRecords,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'model': model,
      'brand': brand,
      'category': category,
      'serialNumber': serialNumber,
      'status': status,
      'condition': condition,
      'owner': owner,
      'ownerId': ownerId,
      'assetPath': assetPath,
      'purchaseDate': purchaseDate,
      'price': price,
      'seller': seller,
      'warrantyStart': warrantyStart,
      'warrantyEnd': warrantyEnd,
      'imageBase64': imageBase64,
      'imageUrl': imageUrl,
      'documents': documents,
      'serviceRecords': serviceRecords,
      'createdAt': createdAt != null ? Timestamp.fromDate(createdAt!) : FieldValue.serverTimestamp(),
    };
  }

  factory Product.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    final statusStr = data['status'] as String? ?? 'Pending';
    Color color = const Color(0xFF4CAF50); // Green for Verified
    final lowerStatus = statusStr.toLowerCase();
    if (lowerStatus == 'pending') {
      color = const Color(0xFFFFA000); // Amber for Pending
    } else if (lowerStatus == 'rejected') {
      color = const Color(0xFFE53935); // Red for Rejected
    } else if (lowerStatus == 'transferred' || lowerStatus == 'expired') {
      color = Colors.grey;
    }

    final rawDocs = data['documents'];
    final List<Map<String, dynamic>> docsList = [];
    if (rawDocs is List) {
      for (final item in rawDocs) {
        if (item is Map) {
          docsList.add(Map<String, dynamic>.from(item));
        }
      }
    }

    final rawServices = data['serviceRecords'];
    final List<Map<String, dynamic>> servicesList = [];
    if (rawServices is List) {
      for (final item in rawServices) {
        if (item is Map) {
          servicesList.add(Map<String, dynamic>.from(item));
        }
      }
    }

    DateTime? createdDateTime;
    final createdTimestamp = data['createdAt'];
    if (createdTimestamp is Timestamp) {
      createdDateTime = createdTimestamp.toDate();
    }

    return Product(
      id: doc.id,
      name: data['name'] as String? ?? 'Unknown Product',
      model: data['model'] as String? ?? '',
      brand: data['brand'] as String? ?? '',
      category: data['category'] as String? ?? '',
      serialNumber: data['serialNumber'] as String? ?? '',
      status: statusStr,
      statusColor: color,
      condition: data['condition'] as String? ?? 'Excellent',
      owner: data['owner'] as String? ?? '',
      ownerId: data['ownerId'] as String?,
      assetPath: data['assetPath'] as String? ?? 'assets/images/iphone15.png',
      purchaseDate: data['purchaseDate'] as String?,
      price: data['price'] as String?,
      seller: data['seller'] as String?,
      warrantyStart: data['warrantyStart'] as String?,
      warrantyEnd: data['warrantyEnd'] as String?,
      imageBase64: data['imageBase64'] as String?,
      imageUrl: data['imageUrl'] as String?,
      documents: docsList,
      serviceRecords: servicesList,
      createdAt: createdDateTime,
    );
  }
}
