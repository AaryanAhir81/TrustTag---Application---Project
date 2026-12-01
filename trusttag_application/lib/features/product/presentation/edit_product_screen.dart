import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:trusttag_application/features/product/models/product_model.dart';
import 'package:trusttag_application/features/product/services/product_service.dart';
import 'package:trusttag_application/resource/resource.dart';

class EditProductScreen extends StatefulWidget {
  final Product product;

  const EditProductScreen({super.key, required this.product});

  @override
  State<EditProductScreen> createState() => _EditProductScreenState();
}

class _EditProductScreenState extends State<EditProductScreen> {
  final _formKey = GlobalKey<FormState>();
  final _productService = ProductService();
  final ImagePicker _picker = ImagePicker();

  late TextEditingController _nameController;
  late TextEditingController _brandController;
  late TextEditingController _modelController;
  late TextEditingController _categoryController;
  late TextEditingController _serialController;
  late TextEditingController _purchaseDateController;
  late TextEditingController _priceController;
  late TextEditingController _sellerController;
  late TextEditingController _warrantyStartController;
  late TextEditingController _warrantyEndController;

  late String _selectedCondition;
  String? _productImageBase64;
  bool _isSaving = false;

  final List<String> _categories = [
    'Phones',
    'Laptops',
    'Audio',
    'Appliances',
    'Cameras',
    'Electronics',
    'Other',
  ];

  final List<String> _conditions = [
    'Brand New',
    'Like New',
    'Excellent',
    'Good',
    'Fair',
  ];

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    _nameController = TextEditingController(text: p.name);
    _brandController = TextEditingController(text: p.brand);
    _modelController = TextEditingController(text: p.model);
    _categoryController = TextEditingController(
      text: p.category.isNotEmpty ? p.category : 'Phones',
    );
    _serialController = TextEditingController(text: p.serialNumber);
    _purchaseDateController = TextEditingController(text: p.purchaseDate ?? '');
    _priceController = TextEditingController(
      text: (p.price ?? '').replaceAll('\$', ''),
    );
    _sellerController = TextEditingController(text: p.seller ?? '');
    _warrantyStartController = TextEditingController(text: p.warrantyStart ?? '');
    _warrantyEndController = TextEditingController(text: p.warrantyEnd ?? '');

    _selectedCondition = p.condition.isNotEmpty ? p.condition : 'Excellent';
    if (!_conditions.contains(_selectedCondition)) {
      _selectedCondition = 'Excellent';
    }
    _productImageBase64 = p.imageBase64;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _brandController.dispose();
    _modelController.dispose();
    _categoryController.dispose();
    _serialController.dispose();
    _purchaseDateController.dispose();
    _priceController.dispose();
    _sellerController.dispose();
    _warrantyStartController.dispose();
    _warrantyEndController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined, color: AppColors.accentBlue),
              title: const Text('Take Photo from Camera'),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined, color: AppColors.accentBlue),
              title: const Text('Choose from Gallery'),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );

    if (source == null) return;

    try {
      final XFile? file = await _picker.pickImage(
        source: source,
        imageQuality: 70,
        maxWidth: 1024,
        maxHeight: 1024,
      );
      if (file != null) {
        final bytes = await file.readAsBytes();
        setState(() {
          _productImageBase64 = base64Encode(bytes);
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to pick image: $e')),
        );
      }
    }
  }

  Future<void> _selectDate(BuildContext context, TextEditingController controller) async {
    DateTime initial = DateTime.now();
    if (controller.text.trim().isNotEmpty) {
      try {
        final parts = controller.text.trim().split('-');
        if (parts.length == 3) {
          initial = DateTime(int.parse(parts[0]), int.parse(parts[1]), int.parse(parts[2]));
        }
      } catch (_) {}
    }

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );

    if (picked != null) {
      final formatted =
          '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
      setState(() {
        controller.text = formatted;
      });
    }
  }

  Future<void> _handleSave() async {
    if (widget.product.id == null || widget.product.id!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Error: Invalid product ID.')),
      );
      return;
    }

    if (_nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a product name.')),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      await _productService.updateProduct(
        productId: widget.product.id!,
        name: _nameController.text.trim(),
        brand: _brandController.text.trim(),
        model: _modelController.text.trim(),
        category: _categoryController.text.trim(),
        serialNumber: _serialController.text.trim(),
        condition: _selectedCondition,
        purchaseDate: _purchaseDateController.text.trim(),
        price: _priceController.text.trim(),
        seller: _sellerController.text.trim(),
        warrantyStart: _warrantyStartController.text.trim(),
        warrantyEnd: _warrantyEndController.text.trim(),
        imageBase64: _productImageBase64,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Product updated successfully!'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$e'.replaceAll('Exception: ', '')),
          backgroundColor: Colors.red.shade700,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = isDark ? const Color(0xFF1E1E1E) : Colors.white;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: surfaceColor,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: isDark ? Colors.white : Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Edit Product',
          style: TextStyle(
            color: isDark ? Colors.white : Colors.black,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Product Image Preview & Change button
              Center(
                child: Column(
                  children: [
                    Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        color: surfaceColor,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isDark ? Colors.white10 : Colors.black12,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.05),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: Padding(
                          padding: const EdgeInsets.all(6.0),
                          child: (_productImageBase64 != null && _productImageBase64!.isNotEmpty)
                              ? Image.memory(
                                  base64Decode(_productImageBase64!),
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, _, _) => Image.asset(
                                    widget.product.assetPath,
                                    fit: BoxFit.contain,
                                  ),
                                )
                              : Image.asset(
                                  widget.product.assetPath,
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, _, _) => const Icon(
                                    Icons.image_outlined,
                                    size: 40,
                                    color: Colors.grey,
                                  ),
                                ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextButton.icon(
                      onPressed: _pickImage,
                      icon: const Icon(Icons.camera_alt, size: 18, color: AppColors.accentBlue),
                      label: const Text(
                        'Change Product Photo',
                        style: TextStyle(color: AppColors.accentBlue, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              Text(
                'BASIC DETAILS',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white60 : Colors.grey,
                  letterSpacing: 1.1,
                ),
              ),
              const SizedBox(height: 16),

              _buildTextField(
                controller: _nameController,
                label: 'Product Name',
                hint: 'e.g. iPhone 15 Pro',
                icon: Icons.label_outline,
                isDark: isDark,
                surfaceColor: surfaceColor,
              ),
              const SizedBox(height: 14),

              _buildTextField(
                controller: _brandController,
                label: 'Brand',
                hint: 'e.g. Apple',
                icon: Icons.branding_watermark_outlined,
                isDark: isDark,
                surfaceColor: surfaceColor,
              ),
              const SizedBox(height: 14),

              _buildTextField(
                controller: _modelController,
                label: 'Model / Variant',
                hint: 'e.g. A3106 / 256GB',
                icon: Icons.devices_other_outlined,
                isDark: isDark,
                surfaceColor: surfaceColor,
              ),
              const SizedBox(height: 14),

              // Category dropdown
              DropdownButtonFormField<String>(
                value: _categories.contains(_categoryController.text)
                    ? _categoryController.text
                    : 'Other',
                decoration: InputDecoration(
                  labelText: 'Category',
                  labelStyle: const TextStyle(color: Colors.grey, fontSize: 13),
                  prefixIcon: const Icon(Icons.category_outlined, color: AppColors.accentBlue),
                  filled: true,
                  fillColor: surfaceColor,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: isDark ? Colors.white10 : Colors.black12),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: isDark ? Colors.white10 : Colors.black12),
                  ),
                ),
                dropdownColor: surfaceColor,
                items: _categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                onChanged: (val) {
                  if (val != null) {
                    setState(() => _categoryController.text = val);
                  }
                },
              ),
              const SizedBox(height: 14),

              _buildTextField(
                controller: _serialController,
                label: 'Serial Number / IMEI',
                hint: 'Unique device serial',
                icon: Icons.qr_code_outlined,
                isDark: isDark,
                surfaceColor: surfaceColor,
              ),
              const SizedBox(height: 14),

              // Condition Dropdown
              DropdownButtonFormField<String>(
                value: _selectedCondition,
                decoration: InputDecoration(
                  labelText: 'Condition',
                  labelStyle: const TextStyle(color: Colors.grey, fontSize: 13),
                  prefixIcon: const Icon(Icons.health_and_safety_outlined, color: AppColors.accentBlue),
                  filled: true,
                  fillColor: surfaceColor,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: isDark ? Colors.white10 : Colors.black12),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: isDark ? Colors.white10 : Colors.black12),
                  ),
                ),
                dropdownColor: surfaceColor,
                items: _conditions.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                onChanged: (val) {
                  if (val != null) {
                    setState(() => _selectedCondition = val);
                  }
                },
              ),

              const SizedBox(height: 28),
              Text(
                'PURCHASE & WARRANTY',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white60 : Colors.grey,
                  letterSpacing: 1.1,
                ),
              ),
              const SizedBox(height: 16),

              _buildDateField(
                controller: _purchaseDateController,
                label: 'Purchase Date',
                icon: Icons.calendar_today_outlined,
                isDark: isDark,
                surfaceColor: surfaceColor,
              ),
              const SizedBox(height: 14),

              _buildTextField(
                controller: _priceController,
                label: 'Purchase Price (\$)',
                hint: 'e.g. 999',
                icon: Icons.attach_money_outlined,
                keyboardType: TextInputType.number,
                isDark: isDark,
                surfaceColor: surfaceColor,
              ),
              const SizedBox(height: 14),

              _buildTextField(
                controller: _sellerController,
                label: 'Seller / Store',
                hint: 'e.g. Apple Official Store',
                icon: Icons.storefront_outlined,
                isDark: isDark,
                surfaceColor: surfaceColor,
              ),
              const SizedBox(height: 14),

              Row(
                children: [
                  Expanded(
                    child: _buildDateField(
                      controller: _warrantyStartController,
                      label: 'Warranty Start',
                      icon: Icons.verified_outlined,
                      isDark: isDark,
                      surfaceColor: surfaceColor,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildDateField(
                      controller: _warrantyEndController,
                      label: 'Warranty End',
                      icon: Icons.event_available_outlined,
                      isDark: isDark,
                      surfaceColor: surfaceColor,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 36),
              ElevatedButton(
                onPressed: _isSaving ? null : _handleSave,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accentBlue,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 54),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 0,
                ),
                child: _isSaving
                    ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : const Text(
                        'Save Changes',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    required bool isDark,
    required Color surfaceColor,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      style: TextStyle(color: isDark ? Colors.white : Colors.black),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.grey, fontSize: 13),
        hintText: hint,
        hintStyle: const TextStyle(color: Colors.grey, fontSize: 13),
        prefixIcon: Icon(icon, color: AppColors.accentBlue),
        filled: true,
        fillColor: surfaceColor,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: isDark ? Colors.white10 : Colors.black12),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: isDark ? Colors.white10 : Colors.black12),
        ),
      ),
    );
  }

  Widget _buildDateField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required bool isDark,
    required Color surfaceColor,
  }) {
    return TextFormField(
      controller: controller,
      readOnly: true,
      onTap: () => _selectDate(context, controller),
      style: TextStyle(color: isDark ? Colors.white : Colors.black),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.grey, fontSize: 13),
        prefixIcon: Icon(icon, color: AppColors.accentBlue),
        suffixIcon: const Icon(Icons.arrow_drop_down, color: Colors.grey),
        filled: true,
        fillColor: surfaceColor,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: isDark ? Colors.white10 : Colors.black12),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: isDark ? Colors.white10 : Colors.black12),
        ),
      ),
    );
  }
}
