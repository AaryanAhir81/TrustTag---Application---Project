import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:trusttag_admin/models/product_model.dart';
import 'package:trusttag_admin/resource/resource.dart';
import 'package:trusttag_admin/services/firestore_service.dart';
import 'package:trusttag_admin/widgets/base64_image_widget.dart';
import 'package:trusttag_admin/widgets/header_widget.dart';
import 'package:trusttag_admin/widgets/passport_detail_modal.dart';
import 'package:trusttag_admin/widgets/sidebar_widget.dart';

enum ProductFilterTab {
  all,
  pending,
  verified,
  rejected,
}

class ProductsScreen extends StatefulWidget {
  final ValueChanged<NavItem> onItemSelected;
  final VoidCallback? onNotificationTap;

  const ProductsScreen({
    super.key,
    required this.onItemSelected,
    this.onNotificationTap,
  });

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  final TextEditingController _searchController = TextEditingController();
  final FirestoreService _firestore = FirestoreService();

  String _searchQuery = '';
  // Default tab is 'Pending Review' as per specification
  ProductFilterTab _activeTab = ProductFilterTab.pending;
  String _selectedCategory = 'All';

  final List<String> _categories = [
    'All',
    'Smartphones',
    'Phones',
    'Laptops',
    'Audio',
    'Appliances',
    'Cameras',
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _formatTimestamp(dynamic timestamp) {
    if (timestamp == null) return 'N/A';
    if (timestamp is Timestamp) {
      return DateFormat('MMM dd, yyyy').format(timestamp.toDate());
    }
    return timestamp.toString();
  }

  Future<void> _quickApprove(ProductModel product) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Verify & Approve Product'),
        content: Text(
          'Approve product "${product.name}" (${product.serialNumber})? '
          'The status will update to "Verified", publishing it live on the Explore page.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.success,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Verify & Approve'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await _firestore.verifyProduct(
        product.id,
        ownerId: product.ownerId,
        productName: product.name,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Product "${product.name}" verified and published to Explore!'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Verification failed: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _quickReject(ProductModel product) async {
    final reasonController = TextEditingController(
      text: 'Missing or illegible purchase receipt / proof of authenticity.',
    );

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reject / Request Changes'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Rejecting this product will set its status to "Rejected" and record the reason. '
              'The owner will receive a notification with this message.',
            ),
            const SizedBox(height: AppSizes.md),
            TextField(
              controller: reasonController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Rejection Reason',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Reject Product'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      final reason = reasonController.text.trim();
      await _firestore.rejectProduct(
        product.id,
        ownerId: product.ownerId,
        productName: product.name,
        reason: reason,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Product "${product.name}" rejected and owner notified.'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Rejection failed: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _deleteProduct(ProductModel product) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Product Passport'),
        content: Text(
          'Are you sure you want to permanently delete passport for "${product.name}" (${product.serialNumber})? '
          'This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await _firestore.deleteProduct(product.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Passport for "${product.name}" deleted.'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to delete passport: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Row(
        children: [
          SidebarWidget(
            activeItem: NavItem.products,
            onItemSelected: widget.onItemSelected,
          ),

          Expanded(
            child: Column(
              children: [
                HeaderWidget(
                  title: 'Digital Product Passports',
                  subtitle: 'Review, verify, and manage all DPP items across TrustTag',
                  onNotificationTap: widget.onNotificationTap,
                ),

                Expanded(
                  child: StreamBuilder<List<ProductModel>>(
                    stream: _firestore.streamProducts(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      if (snapshot.hasError) {
                        return Center(
                          child: Text(
                            'Error loading products: ${snapshot.error}',
                            style: const TextStyle(color: AppColors.error),
                          ),
                        );
                      }

                      final allProducts = snapshot.data ?? [];

                      // Calculate Tab Counts
                      final countAll = allProducts.length;
                      final countPending =
                          allProducts.where((p) => p.isPending).length;
                      final countVerified =
                          allProducts.where((p) => p.isVerified).length;
                      final countRejected =
                          allProducts.where((p) => p.isRejected).length;

                      // Filter according to Tab
                      final tabFiltered = allProducts.where((p) {
                        switch (_activeTab) {
                          case ProductFilterTab.all:
                            return true;
                          case ProductFilterTab.pending:
                            return p.isPending;
                          case ProductFilterTab.verified:
                            return p.isVerified;
                          case ProductFilterTab.rejected:
                            return p.isRejected;
                        }
                      }).toList();

                      // Apply Category and Search filters
                      final filtered = tabFiltered.where((p) {
                        if (_selectedCategory != 'All' &&
                            !p.category.toLowerCase().contains(_selectedCategory.toLowerCase())) {
                          return false;
                        }

                        if (_searchQuery.isNotEmpty) {
                          final matchesName = p.name.toLowerCase().contains(_searchQuery);
                          final matchesBrand = p.brand.toLowerCase().contains(_searchQuery);
                          final matchesSerial = p.serialNumber.toLowerCase().contains(_searchQuery);
                          final matchesOwner = p.owner.toLowerCase().contains(_searchQuery);
                          if (!matchesName && !matchesBrand && !matchesSerial && !matchesOwner) {
                            return false;
                          }
                        }

                        return true;
                      }).toList();

                      return SingleChildScrollView(
                        padding: const EdgeInsets.all(AppSizes.xl),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // 1. Filter Tabs Bar (All Products | Pending Review (Default) | Verified | Rejected)
                            _buildFilterTabsBar(
                              countAll: countAll,
                              countPending: countPending,
                              countVerified: countVerified,
                              countRejected: countRejected,
                            ),
                            const SizedBox(height: AppSizes.lg),

                            // 2. Search & Category Filter Card
                            _buildSearchAndCategoryCard(),
                            const SizedBox(height: AppSizes.xl),

                            // 3. Products Data Table Card
                            _buildProductsTableCard(filtered, allProducts.isEmpty),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterTabsBar({
    required int countAll,
    required int countPending,
    required int countVerified,
    required int countRejected,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        border: Border.all(color: AppColors.border),
      ),
      padding: const EdgeInsets.all(AppSizes.xs + 2),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildTabButton(
            title: 'Pending Review',
            count: countPending,
            tab: ProductFilterTab.pending,
            highlightColor: AppColors.pendingText,
            highlightBg: AppColors.pendingBg,
          ),
          const SizedBox(width: AppSizes.xs),
          _buildTabButton(
            title: 'All Products',
            count: countAll,
            tab: ProductFilterTab.all,
            highlightColor: AppColors.primary,
            highlightBg: AppColors.primaryLight,
          ),
          const SizedBox(width: AppSizes.xs),
          _buildTabButton(
            title: 'Verified',
            count: countVerified,
            tab: ProductFilterTab.verified,
            highlightColor: AppColors.approvedText,
            highlightBg: AppColors.approvedBg,
          ),
          const SizedBox(width: AppSizes.xs),
          _buildTabButton(
            title: 'Rejected',
            count: countRejected,
            tab: ProductFilterTab.rejected,
            highlightColor: AppColors.rejectedText,
            highlightBg: AppColors.rejectedBg,
          ),
        ],
      ),
    );
  }

  Widget _buildTabButton({
    required String title,
    required int count,
    required ProductFilterTab tab,
    required Color highlightColor,
    required Color highlightBg,
  }) {
    final isSelected = _activeTab == tab;

    return InkWell(
      onTap: () => setState(() => _activeTab = tab),
      borderRadius: BorderRadius.circular(AppSizes.radiusMd),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: AppSizes.lg, vertical: AppSizes.sm + 2),
        decoration: BoxDecoration(
          color: isSelected ? highlightBg : Colors.transparent,
          borderRadius: BorderRadius.circular(AppSizes.radiusMd),
          border: Border.all(
            color: isSelected ? highlightColor.withValues(alpha: 0.3) : Colors.transparent,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected ? highlightColor : AppColors.textSecondary,
              ),
            ),
            const SizedBox(width: AppSizes.xs + 2),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
              decoration: BoxDecoration(
                color: isSelected ? highlightColor : AppColors.background,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$count',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: isSelected ? Colors.white : AppColors.textMuted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchAndCategoryCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    onChanged: (val) {
                      setState(() => _searchQuery = val.trim().toLowerCase());
                    },
                    decoration: InputDecoration(
                      hintText: 'Search by product title, brand, IMEI / serial, or owner...',
                      prefixIcon: const Icon(Icons.search, size: 20),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear, size: 18),
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _searchQuery = '');
                              },
                            )
                          : null,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: AppSizes.md,
                        vertical: AppSizes.sm,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSizes.md),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  const Text(
                    'Category: ',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(width: AppSizes.xs),
                  ..._categories.map((cat) {
                    final isSelected = _selectedCategory.toLowerCase() == cat.toLowerCase();
                    return Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: FilterChip(
                        label: Text(cat),
                        selected: isSelected,
                        onSelected: (_) {
                          setState(() => _selectedCategory = cat);
                        },
                      ),
                    );
                  }),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProductsTableCard(List<ProductModel> products, bool isDatabaseEmpty) {
    if (products.isEmpty) {
      return Card(
        child: Container(
          padding: const EdgeInsets.all(AppSizes.xxl),
          alignment: Alignment.center,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                _activeTab == ProductFilterTab.pending ? Icons.verified_outlined : Icons.search_off,
                size: 54,
                color: AppColors.textMuted,
              ),
              const SizedBox(height: AppSizes.md),
              Text(
                isDatabaseEmpty
                    ? 'No products registered in the database yet.'
                    : (_activeTab == ProductFilterTab.pending
                        ? 'No pending review products! All registered items have been audited.'
                        : 'No products match the selected filters or search criteria.'),
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Displaying ${products.length} Products',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSizes.md),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingRowColor: WidgetStateProperty.all(AppColors.background),
                columns: const [
                  DataColumn(label: Text('Image')),
                  DataColumn(label: Text('Product Name')),
                  DataColumn(label: Text('Brand / Model')),
                  DataColumn(label: Text('Serial / IMEI')),
                  DataColumn(label: Text('Owner Name')),
                  DataColumn(label: Text('Registration Date')),
                  DataColumn(label: Text('Status')),
                  DataColumn(label: Text('Actions')),
                ],
                rows: products.map((product) {
                  // Badge Colors matching specification:
                  // Pending (Amber/Orange), Verified (Green), Rejected (Red)
                  Color statusBg;
                  Color statusColor;
                  if (product.isVerified) {
                    statusBg = AppColors.approvedBg;
                    statusColor = AppColors.approvedText;
                  } else if (product.isPending) {
                    statusBg = AppColors.pendingBg;
                    statusColor = AppColors.pendingText;
                  } else {
                    statusBg = AppColors.rejectedBg;
                    statusColor = AppColors.rejectedText;
                  }

                  return DataRow(
                    cells: [
                      // Product Image from Base64
                      DataCell(
                        Container(
                          width: 40,
                          height: 40,
                          clipBehavior: Clip.antiAlias,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(6),
                            color: AppColors.background,
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Base64ImageWidget(
                            base64String: product.imageBase64,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      // Product Name
                      DataCell(
                        Text(
                          product.name,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      // Brand & Model
                      DataCell(Text('${product.brand} ${product.model}')),
                      // Serial / IMEI
                      DataCell(Text(product.serialNumber)),
                      // Owner Name
                      DataCell(Text(product.owner)),
                      // Date
                      DataCell(Text(_formatTimestamp(product.createdAt))),
                      // Status Badge
                      DataCell(
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSizes.sm + 2,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: statusBg,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: statusColor.withValues(alpha: 0.3)),
                          ),
                          child: Text(
                            product.status.toUpperCase(),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: statusColor,
                            ),
                          ),
                        ),
                      ),
                      // Actions
                      DataCell(
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Quick Approve button (if pending)
                            if (product.isPending) ...[
                              IconButton(
                                icon: const Icon(Icons.check_circle_outline, size: 19),
                                tooltip: 'Approve & Verify',
                                color: AppColors.success,
                                onPressed: () => _quickApprove(product),
                              ),
                              IconButton(
                                icon: const Icon(Icons.cancel_outlined, size: 19),
                                tooltip: 'Reject Product',
                                color: AppColors.error,
                                onPressed: () => _quickReject(product),
                              ),
                            ],
                            // Inspect Details Modal
                            IconButton(
                              icon: const Icon(Icons.visibility_outlined, size: 19),
                              tooltip: 'Inspect Dossier & Documents',
                              color: AppColors.primary,
                              onPressed: () => PassportDetailModal.show(context, product),
                            ),
                            // Delete
                            IconButton(
                              icon: const Icon(Icons.delete_outline, size: 19),
                              tooltip: 'Delete Product',
                              color: AppColors.textMuted,
                              onPressed: () => _deleteProduct(product),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
