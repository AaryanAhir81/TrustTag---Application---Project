import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:trusttag_application/features/ownership/models/transfer_model.dart';
import 'package:trusttag_application/features/ownership/presentation/ownership_transfer_screen.dart';
import 'package:trusttag_application/features/ownership/services/transfer_service.dart';
import 'package:trusttag_application/features/product/services/product_service.dart';
import 'package:trusttag_application/resource/resource.dart';

class ProductPassportScreen extends StatefulWidget {
  final String productName;
  final String model;
  final String assetPath;
  final Product? product;
  final bool isPublicView;

  const ProductPassportScreen({
    super.key,
    required this.productName,
    required this.model,
    this.assetPath = 'assets/images/iphone15.png',
    this.product,
    this.isPublicView = false,
  });

  @override
  State<ProductPassportScreen> createState() => _ProductPassportScreenState();
}

class _ProductPassportScreenState extends State<ProductPassportScreen> {
  int _activeTab = 0; // 0: Info, 1: Service, 2: Documents
  final ProductService _productService = ProductService();
  final TransferService _transferService = TransferService();
  final ImagePicker _picker = ImagePicker();
  late List<Map<String, dynamic>> _documents;
  late List<Map<String, dynamic>> _serviceRecords;
  bool _isRequesting = false;

  @override
  void initState() {
    super.initState();
    _documents = List<Map<String, dynamic>>.from(
      widget.product?.documents ?? [],
    );
    _serviceRecords = List<Map<String, dynamic>>.from(
      widget.product?.serviceRecords ?? [],
    );
  }

  Future<void> _handleRequestOwnershipAction(Product product) async {
    setState(() => _isRequesting = true);
    try {
      await _transferService.requestOwnership(product: product);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Ownership request sent to ${product.owner}! You will be notified upon approval.'),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 4),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$e'.replaceAll('Exception: ', '')),
          backgroundColor: Colors.orange.shade800,
        ),
      );
    } finally {
      if (mounted) setState(() => _isRequesting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUid = FirebaseAuth.instance.currentUser?.uid;

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: (widget.product?.id != null && widget.product!.id!.isNotEmpty)
          ? FirebaseFirestore.instance.collection('products').doc(widget.product!.id).snapshots()
          : null,
      builder: (context, productSnapshot) {
        Product currentProduct = widget.product ?? Product(
          name: widget.productName,
          model: widget.model,
          brand: 'Apple',
          category: 'Electronics',
          serialNumber: '',
          assetPath: widget.assetPath,
          status: 'Verified',
          statusColor: const Color(0xFF4CAF50),
          condition: 'Excellent',
          owner: 'TrustTag Owner',
        );

        if (productSnapshot.hasData && productSnapshot.data != null && productSnapshot.data!.exists) {
          currentProduct = Product.fromFirestore(productSnapshot.data!);
        }

        final isOwner = currentProduct.ownerId == currentUid;

        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: (currentProduct.id != null && currentProduct.id!.isNotEmpty)
              ? FirebaseFirestore.instance
                  .collection('transfers')
                  .where('productId', isEqualTo: currentProduct.id)
                  .where('status', isEqualTo: 'Approved')
                  .snapshots()
              : const Stream.empty(),
          builder: (context, transferSnapshot) {
            final approvedTransfers = transferSnapshot.data?.docs
                    .map((doc) => TransferRequest.fromFirestore(doc))
                    .toList() ??
                [];

            return Scaffold(
              backgroundColor: Theme.of(context).scaffoldBackgroundColor,
              body: Column(
                children: [
                  _buildHeader(context, currentProduct),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        children: [
                          const SizedBox(height: 20),
                          _buildStatusCards(currentProduct, approvedTransfers.length),
                          const SizedBox(height: 24),
                          _buildTabs(),
                          const SizedBox(height: 24),
                          _buildTabContent(currentProduct, approvedTransfers, isOwner),
                          const SizedBox(height: 32),
                          if (currentProduct.id != null && currentProduct.id!.isNotEmpty) ...[
                            if (isOwner)
                              ElevatedButton.icon(
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => OwnershipTransferScreen(
                                        product: currentProduct,
                                      ),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.swap_horiz, color: Colors.white),
                                label: const Text(
                                  'Initiate Ownership Transfer',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                  ),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.accentBlue,
                                  minimumSize: const Size(double.infinity, 52),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                              )
                            else
                              ElevatedButton.icon(
                                onPressed: _isRequesting
                                    ? null
                                    : () => _handleRequestOwnershipAction(currentProduct),
                                icon: _isRequesting
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                      )
                                    : const Icon(Icons.swap_horiz, color: Colors.white),
                                label: Text(
                                  _isRequesting
                                      ? 'Sending Request...'
                                      : 'Request Ownership from ${currentProduct.owner.isNotEmpty ? currentProduct.owner : 'Owner'}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                  ),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF4CAF50),
                                  minimumSize: const Size(double.infinity, 52),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                              ),
                          ],
                          const SizedBox(height: 32),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context, Product currentProduct) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.only(top: 50, bottom: 30, left: 16, right: 16),
      decoration: const BoxDecoration(
        color: Color(0xFF525CFF),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(30),
          bottomRight: Radius.circular(30),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: Colors.white.withValues(alpha: 0.2),
                child: IconButton(
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
              const SizedBox(width: 16),
              const Text(
                'Digital Passport',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Hero(
                tag: 'product-${currentProduct.id ?? currentProduct.name}',
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Padding(
                      padding: const EdgeInsets.all(4.0),
                      child:
                          (currentProduct.imageBase64 != null &&
                              currentProduct.imageBase64!.isNotEmpty)
                          ? Image.memory(
                              base64Decode(currentProduct.imageBase64!),
                              fit: BoxFit.contain,
                              errorBuilder: (context, error, stackTrace) =>
                                  Image.asset(
                                    currentProduct.assetPath,
                                    fit: BoxFit.contain,
                                  ),
                            )
                          : (currentProduct.imageUrl != null &&
                                currentProduct.imageUrl!.isNotEmpty)
                          ? Image.network(
                              currentProduct.imageUrl!,
                              fit: BoxFit.contain,
                              errorBuilder: (context, error, stackTrace) =>
                                  Image.asset(
                                    currentProduct.assetPath,
                                    fit: BoxFit.contain,
                                  ),
                            )
                          : Image.asset(
                              currentProduct.assetPath,
                              fit: BoxFit.contain,
                              errorBuilder: (context, error, stackTrace) =>
                                  Container(
                                    color: Colors.grey.shade100,
                                    child: const Icon(
                                      Icons.image,
                                      color: Colors.grey,
                                    ),
                                  ),
                            ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: currentProduct.status.toLowerCase() == 'verified'
                            ? Colors.greenAccent.shade100.withValues(alpha: 0.85)
                            : (currentProduct.status.toLowerCase() == 'pending'
                                ? Colors.amber.shade100.withValues(alpha: 0.9)
                                : Colors.red.shade100.withValues(alpha: 0.9)),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            currentProduct.status.toLowerCase() == 'verified'
                                ? Icons.check_circle
                                : (currentProduct.status.toLowerCase() == 'pending'
                                    ? Icons.hourglass_top
                                    : Icons.cancel),
                            color: currentProduct.statusColor,
                            size: 14,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            currentProduct.status,
                            style: TextStyle(
                              color: currentProduct.statusColor,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      currentProduct.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      currentProduct.model,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.8),
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatusCards(Product product, int approvedTransfersCount) {
    final warranty = (product.warrantyEnd?.isNotEmpty == true)
        ? 'Active'
        : 'Active';
    final totalOwners = 1 + approvedTransfersCount;
    final ownerText = '$totalOwners ${totalOwners == 1 ? 'Owner' : 'Owners'}';

    return RepaintBoundary(
      child: Row(
        children: [
          _buildStatusItem('Excellent', 'Condition', Colors.green),
          const SizedBox(width: 8),
          _buildStatusItem(ownerText, 'Owners', Colors.blue),
          const SizedBox(width: 8),
          _buildStatusItem(warranty, 'Warranty', Colors.green),
        ],
      ),
    );
  }

  Widget _buildStatusItem(String value, String label, Color color) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 4),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isDark
                ? Colors.white.withValues(alpha: 0.05)
                : Colors.black.withValues(alpha: 0.05),
          ),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                color: isDark
                    ? (color == Colors.green
                          ? Colors.greenAccent
                          : Colors.blue.shade200)
                    : color,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(color: Colors.grey, fontSize: 10),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabs() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Colors.black.withValues(alpha: 0.05)),
      ),
      child: Row(
        children: [
          _buildTabItem(0, 'Info'),
          _buildTabItem(1, 'Service'),
          _buildTabItem(2, 'Documents'),
        ],
      ),
    );
  }

  Widget _buildTabItem(int index, String title) {
    bool isSelected = _activeTab == index;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _activeTab = index),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected
                ? (isDark ? const Color(0xFF2C2C2C) : Colors.white)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(25),
            border: isSelected
                ? Border.all(color: Colors.black.withValues(alpha: 0.05))
                : null,
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Center(
            child: Text(
              title,
              style: TextStyle(
                color: isSelected
                    ? (isDark ? Colors.white : Colors.black)
                    : Colors.grey,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                fontSize: 14,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTabContent(Product product, List<TransferRequest> approvedTransfers, bool isOwner) {
    switch (_activeTab) {
      case 0:
        return _buildInfoContent(product, approvedTransfers, isOwner);
      case 1:
        return _buildServiceContent();
      case 2:
        return _buildDocumentsContent();
      default:
        return const SizedBox();
    }
  }

  Widget _buildInfoContent(Product prod, List<TransferRequest> transfers, bool isOwner) {
    final String serial =
        (prod.serialNumber.isNotEmpty)
        ? prod.serialNumber
        : 'DNPXC2K4MN8F';
    final String category =
        (prod.category.isNotEmpty)
        ? prod.category
        : 'Phone';
    final String purchaseDate = (prod.purchaseDate?.isNotEmpty == true)
        ? prod.purchaseDate!
        : '2024-03-15';
    final String price = (prod.price?.isNotEmpty == true)
        ? (prod.price!.startsWith('\$') ? prod.price! : '\$${prod.price}')
        : '\$999';
    final String warranty = (prod.warrantyEnd?.isNotEmpty == true)
        ? prod.warrantyEnd!
        : '2025-03-15';
    final String currentOwnerName = prod.owner.isNotEmpty ? prod.owner : 'Verified Owner';

    return Column(
      children: [
        _buildSectionCard(
          title: 'Product Detail',
          child: Column(
            children: [
              _buildDetailRow('Current Owner', currentOwnerName),
              const Divider(height: 32, thickness: 1, color: Colors.black12),
              _buildDetailRow('Serial Number', serial),
              const Divider(height: 32, thickness: 1, color: Colors.black12),
              _buildDetailRow('Category', category),
              const Divider(height: 32, thickness: 1, color: Colors.black12),
              _buildDetailRow('Purchase Date', purchaseDate),
              const Divider(height: 32, thickness: 1, color: Colors.black12),
              _buildDetailRow('Purchase Price', price),
              const Divider(height: 32, thickness: 1, color: Colors.black12),
              _buildDetailRow('Warranty Until', warranty),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _buildSectionCard(
          title: 'Ownership Timeline',
          child: Column(
            children: [
              _buildTimelineItem(
                title: 'Current Owner: $currentOwnerName',
                subtitle: 'Present Verified Owner',
                isCurrent: true,
                isLast: transfers.isEmpty,
                badgeLabel: isOwner ? 'You (Current Owner)' : 'Current Owner',
              ),
              ...transfers.map((t) {
                final isLastItem = transfers.indexOf(t) == transfers.length - 1;
                final dateStr = t.resolvedAt != null
                    ? t.resolvedAt.toString().split(' ')[0]
                    : (t.createdAt != null ? t.createdAt.toString().split(' ')[0] : 'Transferred');
                return _buildTimelineItem(
                  title: 'Previous Owner: ${t.fromUserName}',
                  subtitle: 'Transferred on $dateStr to ${t.toUserName}',
                  isCurrent: false,
                  isLast: isLastItem,
                );
              }),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildServiceContent() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_serviceRecords.isNotEmpty)
          ..._serviceRecords.map(
            (s) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _buildServiceCard(
                s['title'] as String? ?? 'Service',
                s['provider'] as String? ?? 'Service Center',
                s['date'] as String? ?? 'Recent',
              ),
            ),
          )
        else
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.black.withValues(alpha: 0.05)),
            ),
            child: Column(
              children: [
                Icon(
                  Icons.build_circle_outlined,
                  size: 48,
                  color: Colors.blue.withValues(alpha: 0.5),
                ),
                const SizedBox(height: 12),
                Text(
                  'No Service History',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: isDark ? Colors.white : Colors.black,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Log repairs, battery replacements, or maintenance performed on this product.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey, fontSize: 13),
                ),
              ],
            ),
          ),
        const SizedBox(height: 16),
        ElevatedButton.icon(
          onPressed: _addServiceRecordDialog,
          icon: const Icon(Icons.add_circle_outline, size: 20),
          label: const Text(
            'Log Service / Repair Record',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF525CFF),
            foregroundColor: Colors.white,
            minimumSize: const Size(double.infinity, 50),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDocumentsContent() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_documents.isNotEmpty)
          ..._documents.map(
            (doc) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _buildDocTile(doc: doc, onView: () => _viewDocument(doc)),
            ),
          )
        else
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.black.withValues(alpha: 0.05)),
            ),
            child: Column(
              children: [
                Icon(
                  Icons.description_outlined,
                  size: 48,
                  color: Colors.blue.withValues(alpha: 0.5),
                ),
                const SizedBox(height: 12),
                Text(
                  'No Documents Uploaded',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: isDark ? Colors.white : Colors.black,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Upload purchase invoices, warranty receipts, or certificates for this product.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey, fontSize: 13),
                ),
              ],
            ),
          ),
        const SizedBox(height: 16),
        ElevatedButton.icon(
          onPressed: _pickAndUploadDocument,
          icon: const Icon(Icons.upload_file, size: 20),
          label: const Text(
            'Upload Supporting Document',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.accentBlue,
            foregroundColor: Colors.white,
            minimumSize: const Size(double.infinity, 50),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSectionCard({required String title, required Widget child}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.black.withValues(alpha: 0.05)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: isDark ? Colors.white70 : const Color(0xFF1A237E),
            ),
          ),
          const SizedBox(height: 20),
          child,
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 14)),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
              color: isDark ? Colors.white : Colors.black,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTimelineItem({
    required String title,
    required String subtitle,
    bool isCurrent = false,
    bool isLast = false,
    String? badgeLabel,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Icon(
              Icons.circle,
              size: 12,
              color: isCurrent ? Colors.blue : Colors.grey,
            ),
            if (!isLast) Container(width: 2, height: 40, color: Colors.black12),
          ],
        ),
        const SizedBox(width: 16),
        Column(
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
            Text(
              subtitle,
              style: const TextStyle(color: Colors.grey, fontSize: 13),
            ),
            if (isCurrent && badgeLabel != null) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.blue.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  badgeLabel,
                  style: const TextStyle(
                    color: Colors.blue,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
            if (!isLast) const SizedBox(height: 16),
          ],
        ),
      ],
    );
  }

  Widget _buildServiceCard(String title, String provider, String date) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.black.withValues(alpha: 0.05)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: isDark ? Colors.white : Colors.black,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  provider,
                  style: const TextStyle(color: Colors.grey, fontSize: 13),
                ),
                const SizedBox(height: 8),
                Text(
                  date,
                  style: const TextStyle(
                    color: Colors.blue,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.green.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              'Completed',
              style: TextStyle(
                color: Colors.green,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickAndUploadDocument() async {
    final titleController = TextEditingController();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final String? docName = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        title: Text(
          'Upload Document',
          style: TextStyle(
            color: isDark ? Colors.white : Colors.black,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: TextField(
          controller: titleController,
          autofocus: true,
          style: TextStyle(color: isDark ? Colors.white : Colors.black),
          decoration: const InputDecoration(
            labelText: 'Document Name',
            hintText: 'e.g. Purchase Invoice, Warranty Certificate',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, titleController.text.trim()),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.accentBlue,
            ),
            child: const Text(
              'Choose Photo / File',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );

    if (docName == null || docName.isEmpty) return;

    try {
      final XFile? file = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 70,
        maxWidth: 1024,
        maxHeight: 1024,
      );
      if (file != null) {
        final bytes = await file.readAsBytes();
        final base64Str = base64Encode(bytes);
        final sizeKb = (bytes.length / 1024).toStringAsFixed(0);
        final newDoc = {
          'name': docName,
          'fileName': file.name,
          'base64': base64Str,
          'size': '$sizeKb KB',
          'type': 'Image/Doc',
          'uploadedAt': DateTime.now().toString().split(' ')[0],
        };

        setState(() {
          _documents.add(newDoc);
        });

        if (widget.product?.id != null) {
          await _productService.addDocumentToProduct(
            productId: widget.product!.id!,
            document: newDoc,
          );
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('$docName uploaded successfully ($sizeKb KB)!'),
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

  void _viewDocument(Map<String, dynamic> doc) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final String title = doc['name'] as String? ?? 'Document';
    final String size = doc['size'] as String? ?? '';
    final String date = doc['uploadedAt'] as String? ?? '';
    final String? base64Str = doc['base64'] as String?;

    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : Colors.black,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      Icons.close,
                      color: isDark ? Colors.white : Colors.black,
                    ),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              Text(
                'Date: $date   Size: $size',
                style: const TextStyle(color: Colors.grey, fontSize: 12),
              ),
              const SizedBox(height: 16),
              if (base64Str != null && base64Str.isNotEmpty)
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 320),
                    child: Image.memory(
                      base64Decode(base64Str),
                      fit: BoxFit.contain,
                    ),
                  ),
                )
              else
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(32),
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white10 : Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: const [
                      Icon(Icons.description, size: 48, color: Colors.blue),
                      SizedBox(height: 8),
                      Text(
                        'Digital Document Verified',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accentBlue,
                  minimumSize: const Size(double.infinity, 44),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Close',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _addServiceRecordDialog() async {
    final titleController = TextEditingController();
    final providerController = TextEditingController();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        title: Text(
          'Log Service Record',
          style: TextStyle(
            color: isDark ? Colors.white : Colors.black,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleController,
              style: TextStyle(color: isDark ? Colors.white : Colors.black),
              decoration: const InputDecoration(
                labelText: 'Service Name',
                hintText: 'e.g. Battery Replacement, Screen Repair',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: providerController,
              style: TextStyle(color: isDark ? Colors.white : Colors.black),
              decoration: const InputDecoration(
                labelText: 'Service Center / Provider',
                hintText: 'e.g. Apple Care, Authorised Service',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.accentBlue,
            ),
            child: const Text(
              'Save Record',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );

    if (result == true && titleController.text.trim().isNotEmpty) {
      final newRecord = {
        'title': titleController.text.trim(),
        'provider': providerController.text.trim().isNotEmpty
            ? providerController.text.trim()
            : 'Authorized Service Center',
        'date': DateTime.now().toString().split(' ')[0],
      };

      setState(() {
        _serviceRecords.add(newRecord);
      });

      if (widget.product?.id != null) {
        await _productService.addServiceRecordToProduct(
          productId: widget.product!.id!,
          serviceRecord: newRecord,
        );
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Service record added successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    }
  }

  Widget _buildDocTile({
    required Map<String, dynamic> doc,
    required VoidCallback onView,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final String title = doc['name'] as String? ?? 'Document';
    final String size = doc['size'] as String? ?? '';
    final String date = doc['uploadedAt'] as String? ?? '';
    final String subtitle =
        '$size${size.isNotEmpty && date.isNotEmpty ? ' · ' : ''}$date';

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.black.withValues(alpha: 0.05)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.blue.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.description_outlined,
              color: Colors.blue,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: isDark ? Colors.white : Colors.black,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  subtitle,
                  style: const TextStyle(color: Colors.grey, fontSize: 11),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          IconButton(
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
            icon: const Icon(
              Icons.visibility_outlined,
              color: Colors.blue,
              size: 22,
            ),
            onPressed: onView,
          ),
        ],
      ),
    );
  }
}
