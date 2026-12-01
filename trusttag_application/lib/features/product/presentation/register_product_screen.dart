import 'dart:convert';
import 'package:image_picker/image_picker.dart';
import 'package:trusttag_application/features/product/services/product_service.dart';
import 'package:trusttag_application/resource/resource.dart';

class RegisterProductScreen extends StatefulWidget {
  const RegisterProductScreen({super.key});

  @override
  State<RegisterProductScreen> createState() => _RegisterProductScreenState();
}

class _RegisterProductScreenState extends State<RegisterProductScreen> {
  int _currentStep = 1;
  final PageController _pageController = PageController();
  final _productService = ProductService();
  final ImagePicker _picker = ImagePicker();
  bool _isSaving = false;

  final _nameController = TextEditingController();
  final _brandController = TextEditingController();
  final _modelController = TextEditingController();
  final _categoryController = TextEditingController(text: 'Phones');
  final _serialController = TextEditingController();
  String _selectedCondition = 'Excellent';

  final _purchaseDateController = TextEditingController();
  final _priceController = TextEditingController();
  final _sellerController = TextEditingController();
  final _warrantyStartController = TextEditingController();
  final _warrantyEndController = TextEditingController();

  String? _productImageBase64;
  final Map<String, Map<String, dynamic>> _uploadedDocs = {};

  Future<void> _pickDocument(String docType) async {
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
        final base64Str = base64Encode(bytes);
        final sizeKb = (bytes.length / 1024).toStringAsFixed(0);

        setState(() {
          if (docType == 'Product Photos') {
            _productImageBase64 = base64Str;
          }
          _uploadedDocs[docType] = {
            'name': docType,
            'fileName': file.name,
            'base64': base64Str,
            'size': '$sizeKb KB',
            'type': 'Image',
            'uploadedAt': DateTime.now().toString().split(' ')[0],
          };
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('$docType uploaded successfully ($sizeKb KB)!'),
              backgroundColor: Colors.green.shade700,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Upload failed or cancelled: $e')),
        );
      }
    }
  }

  Future<void> _handleRegisterProduct() async {
    final name = _nameController.text.trim();
    final brand = _brandController.text.trim();
    final serial = _serialController.text.trim().toUpperCase();

    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a product name in Step 1')),
      );
      return;
    }

    if (serial.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please provide a Serial Number / IMEI in Step 1')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      // Validate unique serial number
      final isUnique = await _productService.isSerialNumberUnique(brand, serial);
      if (!isUnique) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('A product with serial number "$serial" is already registered in TrustTag.'),
            backgroundColor: Colors.orange.shade800,
            duration: const Duration(seconds: 4),
          ),
        );
        return;
      }

      await _productService.registerProduct(
        name: name,
        brand: brand,
        model: _modelController.text.trim(),
        category: _categoryController.text.trim(),
        serialNumber: serial,
        condition: _selectedCondition,
        purchaseDate: _purchaseDateController.text.trim(),
        price: _priceController.text.trim(),
        seller: _sellerController.text.trim(),
        warrantyStart: _warrantyStartController.text.trim(),
        warrantyEnd: _warrantyEndController.text.trim(),
        imageBase64: _productImageBase64,
        documents: _uploadedDocs.values.toList(),
      );
      if (!mounted) return;
      _showSuccess();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to register product: $e'),
          backgroundColor: Colors.red.shade700,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _selectDate(BuildContext context, TextEditingController controller) async {
    DateTime initial = DateTime.now();
    if (controller.text.trim().isNotEmpty) {
      try {
        final parts = controller.text.trim().split('-');
        if (parts.length == 3) {
          if (parts[0].length == 4) {
            initial = DateTime(int.parse(parts[0]), int.parse(parts[1]), int.parse(parts[2]));
          } else if (parts[2].length == 4) {
            initial = DateTime(int.parse(parts[2]), int.parse(parts[1]), int.parse(parts[0]));
          }
        }
      } catch (_) {}
    }

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      builder: (context, child) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return Theme(
          data: isDark
              ? ThemeData.dark().copyWith(
                  colorScheme: const ColorScheme.dark(
                    primary: AppColors.accentBlue,
                    onPrimary: Colors.white,
                    surface: Color(0xFF1E1E1E),
                    onSurface: Colors.white,
                  ),
                )
              : ThemeData.light().copyWith(
                  colorScheme: const ColorScheme.light(
                    primary: AppColors.accentBlue,
                    onPrimary: Colors.white,
                  ),
                ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      final formatted =
          '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
      setState(() {
        controller.text = formatted;
        // If selecting Warranty Start and Warranty End is empty, automatically suggest 1 year ahead
        if (controller == _warrantyStartController && _warrantyEndController.text.isEmpty) {
          final oneYearLater = DateTime(picked.year + 1, picked.month, picked.day);
          _warrantyEndController.text =
              '${oneYearLater.year}-${oneYearLater.month.toString().padLeft(2, '0')}-${oneYearLater.day.toString().padLeft(2, '0')}';
        }
      });
    }
  }

  void _nextPage() {
    if (_currentStep < 3) {
      setState(() {
        _currentStep++;
      });
      _pageController.animateToPage(
        _currentStep - 1,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  void _previousPage() {
    if (_currentStep > 1) {
      setState(() {
        _currentStep--;
      });
      _pageController.animateToPage(
        _currentStep - 1,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.all(8.0),
          child: CircleAvatar(
            backgroundColor: Colors.blue.withValues(alpha: 0.1),
            child: IconButton(
              icon: Icon(Icons.arrow_back, color: isDark ? Colors.white : Colors.black, size: 20),
              onPressed: _previousPage,
            ),
          ),
        ),
        title: Text(
          'Register Product',
          style: TextStyle(color: isDark ? Colors.white : Colors.black, fontWeight: FontWeight.bold, fontSize: 20),
        ),
      ),
      body: Column(
        children: [
          _buildStepIndicator(),
          Expanded(
            child: PageView(
              controller: _pageController,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                _buildStep1(),
                _buildStep2(),
                _buildStep3(),
              ],
            ),
          ),
          _buildBottomButton(),
        ],
      ),
    );
  }

  Widget _buildStepIndicator() {
    String stepTitle = '';
    if (_currentStep == 1) stepTitle = 'Basic Info';
    if (_currentStep == 2) stepTitle = 'Purchase Details';
    if (_currentStep == 3) stepTitle = 'Documents';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Step $_currentStep of 3',
                style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.w500),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  stepTitle,
                  textAlign: TextAlign.right,
                  style: const TextStyle(color: AppColors.secondaryBlue, fontWeight: FontWeight.bold),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _buildProgressBar(active: _currentStep >= 1),
              const SizedBox(width: 8),
              _buildProgressBar(active: _currentStep >= 2),
              const SizedBox(width: 8),
              _buildProgressBar(active: _currentStep >= 3),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProgressBar({required bool active}) {
    return Expanded(
      child: Container(
        height: 6,
        decoration: BoxDecoration(
          color: active ? Colors.blue : Colors.grey.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );
  }

  Widget _buildStep1() {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildFieldLabel('Product Name'),
          _buildTextField(_nameController, 'e.g Iphone 15 pro'),
          const SizedBox(height: 16),
          _buildFieldLabel('Brand'),
          _buildTextField(_brandController, 'e.g Apple'),
          const SizedBox(height: 16),
          _buildFieldLabel('Model'),
          _buildTextField(_modelController, 'e.g A3290'),
          const SizedBox(height: 16),
          _buildFieldLabel('Category'),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF2C2C2C) : Colors.grey.shade100,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.black.withValues(alpha: 0.05)),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: ['Phones', 'Laptops', 'Audio', 'Appliances', 'Cameras', 'Tablets'].contains(_categoryController.text)
                    ? _categoryController.text
                    : 'Phones',
                isExpanded: true,
                dropdownColor: isDark ? const Color(0xFF2C2C2C) : Colors.white,
                style: TextStyle(
                  color: isDark ? Colors.white : Colors.black,
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
                items: ['Phones', 'Laptops', 'Audio', 'Appliances', 'Cameras', 'Tablets']
                    .map((cat) => DropdownMenuItem(
                          value: cat,
                          child: Text(cat),
                        ))
                    .toList(),
                onChanged: (val) {
                  if (val != null) {
                    setState(() {
                      _categoryController.text = val;
                    });
                  }
                },
              ),
            ),
          ),
          const SizedBox(height: 16),
          _buildFieldLabel('Serial Number'),
          _buildTextField(_serialController, 'e.g D23X6GDSF8H'),
          const SizedBox(height: 16),
          _buildFieldLabel('Condition'),
          Row(
            children: [
              _buildConditionOption('Excellent'),
              const SizedBox(width: 10),
              _buildConditionOption('Good'),
              const SizedBox(width: 10),
              _buildConditionOption('Fair'),
            ],
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildStep2() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildFieldLabel('Purchase Date'),
          _buildDateField(_purchaseDateController, 'Select purchase date (YYYY-MM-DD)'),
          const SizedBox(height: 16),
          _buildFieldLabel('Purchase Price'),
          _buildTextField(_priceController, 'e.g \$999'),
          const SizedBox(height: 16),
          _buildFieldLabel('Seller / Store'),
          _buildTextField(_sellerController, 'e.g Apple Store'),
          const SizedBox(height: 16),
          _buildFieldLabel('Warranty Start'),
          _buildDateField(_warrantyStartController, 'Select warranty start date (YYYY-MM-DD)'),
          const SizedBox(height: 16),
          _buildFieldLabel('Warranty End'),
          _buildDateField(_warrantyEndController, 'Select warranty end date (YYYY-MM-DD)'),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildStep3() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Upload supporting documents to strengthen your product\'s verification.',
            style: TextStyle(color: AppColors.textGrey, fontSize: 14, height: 1.5),
          ),
          const SizedBox(height: 24),
          _buildDocUploadTile(Icons.description_outlined, 'Purchase Invoice', 'Required - PDF , JPG , PNG'),
          const SizedBox(height: 16),
          _buildDocUploadTile(Icons.verified_user_outlined, 'Warranty Card', 'Required - PDF , JPG , PNG'),
          const SizedBox(height: 16),
          _buildDocUploadTile(Icons.camera_alt_outlined, 'Product Photos', 'Optimal - PDF , JPG , PNG'),
          const SizedBox(height: 16),
          _buildDocUploadTile(Icons.handyman_outlined, 'Service Documents', 'Optimal - PDF , JPG , PNG'),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildFieldLabel(String label) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Text(
        label,
        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: isDark ? Colors.white70 : Colors.black87),
      ),
    );
  }

  Widget _buildTextField(TextEditingController controller, String hint) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isDark ? Colors.white10 : Colors.black12),
      ),
      child: TextField(
        controller: controller,
        style: TextStyle(color: isDark ? Colors.white : Colors.black),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(color: Colors.grey, fontSize: 14),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        ),
      ),
    );
  }

  Widget _buildDateField(TextEditingController controller, String hint) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isDark ? Colors.white10 : Colors.black12),
      ),
      child: TextField(
        controller: controller,
        readOnly: true,
        onTap: () => _selectDate(context, controller),
        style: TextStyle(color: isDark ? Colors.white : Colors.black),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(color: Colors.grey, fontSize: 14),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          suffixIcon: IconButton(
            icon: const Icon(Icons.calendar_month_outlined, color: AppColors.accentBlue, size: 20),
            onPressed: () => _selectDate(context, controller),
          ),
        ),
      ),
    );
  }

  Widget _buildConditionOption(String title) {
    bool selected = _selectedCondition == title;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _selectedCondition = title;
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: selected ? Colors.blue : (isDark ? Colors.white10 : Colors.black12)),
          ),
          child: Center(
            child: Text(
              title,
              style: TextStyle(
                color: selected ? Colors.blue : Colors.grey,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDocUploadTile(IconData icon, String title, String subtitle) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final bool isUploaded = _uploadedDocs.containsKey(title);
    final docInfo = _uploadedDocs[title];

    return InkWell(
      onTap: () => _pickDocument(title),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isUploaded ? Colors.green : (isDark ? Colors.white10 : Colors.black12),
            width: isUploaded ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isUploaded
                    ? Colors.green.withValues(alpha: 0.1)
                    : Colors.blue.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(15),
              ),
              child: Icon(
                isUploaded ? Icons.check_circle : icon,
                color: isUploaded ? Colors.green : Colors.blue,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: isDark ? Colors.white : Colors.black,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isUploaded
                        ? 'Uploaded: ${docInfo?['fileName'] ?? ''} (${docInfo?['size'] ?? ''})'
                        : subtitle,
                    style: TextStyle(
                      color: isUploaded ? Colors.green : Colors.grey,
                      fontSize: 12,
                      fontWeight: isUploaded ? FontWeight.w500 : FontWeight.normal,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              isUploaded ? Icons.done : Icons.file_upload_outlined,
              color: isUploaded ? Colors.green : Colors.blue,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomButton() {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        border: Border(top: BorderSide(color: isDark ? Colors.white10 : Colors.black12, width: 0.5)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ElevatedButton(
            onPressed: _isSaving
                ? null
                : () {
                    if (_currentStep < 3) {
                      _nextPage();
                    } else {
                      _handleRegisterProduct();
                    }
                  },
            style: ElevatedButton.styleFrom(
              backgroundColor: _currentStep == 3 ? Colors.green : const Color(0xFF525CFF),
              foregroundColor: Colors.white,
              minimumSize: const Size(double.infinity, 56),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              elevation: 0,
            ),
            child: _isSaving
                ? const SizedBox(
                    height: 24,
                    width: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (_currentStep == 3) const Icon(Icons.check_circle_outline),
                      if (_currentStep == 3) const SizedBox(width: 8),
                      Text(
                        _currentStep == 3 ? 'Register Product' : 'Continue',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      if (_currentStep < 3) const SizedBox(width: 8),
                      if (_currentStep < 3) const Icon(Icons.arrow_forward, size: 18),
                    ],
                  ),
          ),
          if (_currentStep > 1) ...[
            const SizedBox(height: 12),
            TextButton(
              onPressed: _previousPage,
              child: const Text('Back', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
            ),
          ],
        ],
      ),
    );
  }

  void _showSuccess() {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.check_circle, color: Colors.green, size: 80),
                const SizedBox(height: 24),
                Text(
                  'Success!',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Your product has been submitted for admin verification. Once verified by the administrator, it will be visible in the Explore catalogue.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                    Navigator.of(context).pop();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF525CFF),
                    minimumSize: const Size(double.infinity, 50),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Go to Home', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
