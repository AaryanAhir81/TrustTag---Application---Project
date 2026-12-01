import 'package:flutter/material.dart';
import 'package:trusttag_application/features/product/models/product_model.dart';
export 'package:trusttag_application/features/product/models/product_model.dart';

class MockData {
  static final List<Product> products = [
    Product(
      name: 'Iphone 15 Pro',
      model: 'Apple . M301',
      status: 'Verified',
      statusColor: Colors.green,
      condition: 'Excellent',
      owner: 'TrustTag Owner',
      assetPath: 'assets/images/iphone15.png',
    ),
    Product(
      name: 'Dell Latitude 7490',
      model: 'Dell . M302',
      status: 'Verified',
      statusColor: Colors.green,
      condition: 'Excellent',
      owner: 'TrustTag Owner',
      assetPath: 'assets/images/laptop.png',
    ),
    Product(
      name: 'Samsung Galaxy S24',
      model: 'Samsung . S24',
      status: 'Pending',
      statusColor: Colors.amber,
      condition: 'Excellent',
      owner: 'TrustTag Owner',
      assetPath: 'assets/images/iphone15.png',
    ),
  ];
}
