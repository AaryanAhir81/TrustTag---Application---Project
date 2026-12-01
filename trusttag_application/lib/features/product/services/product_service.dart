import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:trusttag_application/resource/mock_data.dart';

class ProductService {
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;
  FirebaseAuth get _auth => FirebaseAuth.instance;

  String? get currentUserId => _auth.currentUser?.uid;
  String get currentUserName =>
      _auth.currentUser?.displayName?.isNotEmpty == true
          ? _auth.currentUser!.displayName!
          : (_auth.currentUser?.email ?? 'TrustTag Owner');

  CollectionReference<Map<String, dynamic>> get _productsCollection =>
      _firestore.collection('products');

  // Stream of products owned by current user
  Stream<List<Product>> getMyProductsStream() {
    final uid = currentUserId;
    if (uid == null) {
      return Stream.value([]);
    }

    return _productsCollection
        .where('ownerId', isEqualTo: uid)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => Product.fromFirestore(doc)).toList());
  }

  // Stream of explore products (only admin-verified products owned by other users)
  Stream<List<Product>> getExploreProductsStream() {
    final uid = currentUserId;
    return _productsCollection.snapshots().map((snapshot) {
      return snapshot.docs
          .map((doc) => Product.fromFirestore(doc))
          .where((product) {
            // Must not be owned by the current user
            final isNotMine = uid == null || product.ownerId != uid;
            // Must be verified by admin
            final isVerified = product.status.toLowerCase() == 'verified';
            return isNotMine && isVerified;
          })
          .toList();
    });
  }

  // Check if a product with the same brand and serial number already exists in Firestore
  Future<bool> isSerialNumberUnique(String brand, String serialNumber) async {
    final cleanBrand = brand.trim().toLowerCase();
    final cleanSerial = serialNumber.trim().toUpperCase();
    if (cleanSerial.isEmpty) return true;

    final query = await _productsCollection
        .where('serialNumber', isEqualTo: cleanSerial)
        .limit(1)
        .get();

    return query.docs.isEmpty;
  }

  // Register a new product in Cloud Firestore
  Future<DocumentReference> registerProduct({
    required String name,
    required String brand,
    required String model,
    required String category,
    required String serialNumber,
    required String condition,
    required String purchaseDate,
    required String price,
    required String seller,
    required String warrantyStart,
    required String warrantyEnd,
    String? imageBase64,
    String? imageUrl,
    List<Map<String, dynamic>> documents = const [],
    List<Map<String, dynamic>> serviceRecords = const [],
  }) async {
    final uid = currentUserId;
    if (uid == null) {
      throw Exception('You must be signed in to register a product.');
    }

    // Auto-choose asset icon based on category/name
    String assetPath = 'assets/images/iphone15.png';
    final lower = '$category $name $brand'.toLowerCase();
    if (lower.contains('laptop') ||
        lower.contains('dell') ||
        lower.contains('macbook') ||
        lower.contains('computer')) {
      assetPath = 'assets/images/laptop.png';
    }

    final product = Product(
      name: name,
      brand: brand,
      model: model.isNotEmpty ? model : brand,
      category: category,
      serialNumber: serialNumber,
      status: 'Pending',
      statusColor: const Color(0xFFFFA000),
      condition: condition,
      owner: currentUserName,
      ownerId: uid,
      assetPath: assetPath,
      purchaseDate: purchaseDate,
      price: price,
      seller: seller,
      warrantyStart: warrantyStart,
      warrantyEnd: warrantyEnd,
      imageBase64: imageBase64,
      imageUrl: imageUrl,
      documents: documents,
      serviceRecords: serviceRecords,
    );

    final docRef = await _productsCollection.add(product.toMap());

    // Record notification in Firestore notifications collection
    try {
      await _firestore.collection('notifications').add({
        'userId': uid,
        'title': 'Product Submitted',
        'description': '$name ($brand) submitted for verification. It will appear on Explore once approved by Admin.',
        'type': 'general',
        'isUnread': true,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {}

    return docRef;
  }

  // Update product details (STRICTLY OWNER-ONLY)
  Future<void> updateProduct({
    required String productId,
    required String name,
    required String brand,
    required String model,
    required String category,
    required String serialNumber,
    required String condition,
    required String purchaseDate,
    required String price,
    required String seller,
    required String warrantyStart,
    required String warrantyEnd,
    String? imageBase64,
  }) async {
    final uid = currentUserId;
    if (uid == null) {
      throw Exception('You must be signed in to edit a product.');
    }

    final docSnap = await _productsCollection.doc(productId).get();
    if (!docSnap.exists) {
      throw Exception('Product does not exist.');
    }

    final data = docSnap.data() ?? {};
    final ownerId = data['ownerId'] as String?;

    // SECURITY CHECK: Only owner of the product can update it
    if (ownerId != uid) {
      throw Exception('Unauthorized: Only the owner of this product can edit it.');
    }

    final Map<String, dynamic> updateData = {
      'name': name.trim(),
      'brand': brand.trim(),
      'model': model.trim(),
      'category': category.trim(),
      'serialNumber': serialNumber.trim().toUpperCase(),
      'condition': condition.trim(),
      'purchaseDate': purchaseDate.trim(),
      'price': price.trim(),
      'seller': seller.trim(),
      'warrantyStart': warrantyStart.trim(),
      'warrantyEnd': warrantyEnd.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (imageBase64 != null && imageBase64.isNotEmpty) {
      updateData['imageBase64'] = imageBase64;
    }

    await _productsCollection.doc(productId).update(updateData);
  }

  // Add document to an existing product
  Future<void> addDocumentToProduct({
    required String productId,
    required Map<String, dynamic> document,
  }) async {
    await _productsCollection.doc(productId).update({
      'documents': FieldValue.arrayUnion([document]),
    });
  }

  // Add service record to an existing product
  Future<void> addServiceRecordToProduct({
    required String productId,
    required Map<String, dynamic> serviceRecord,
  }) async {
    await _productsCollection.doc(productId).update({
      'serviceRecords': FieldValue.arrayUnion([serviceRecord]),
    });
  }
}
