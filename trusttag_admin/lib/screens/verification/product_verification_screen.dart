import 'package:flutter/material.dart';
import 'package:trusttag_admin/models/product_model.dart';
import 'package:trusttag_admin/resource/resource.dart';
import 'package:trusttag_admin/services/firestore_service.dart';
import 'package:trusttag_admin/widgets/base64_image_widget.dart';
import 'package:trusttag_admin/widgets/header_widget.dart';
import 'package:trusttag_admin/widgets/passport_detail_modal.dart';
import 'package:trusttag_admin/widgets/sidebar_widget.dart';

class ProductVerificationScreen extends StatefulWidget {
  final ValueChanged<NavItem> onItemSelected;
  final VoidCallback? onNotificationTap;

  const ProductVerificationScreen({
    super.key,
    required this.onItemSelected,
    this.onNotificationTap,
  });

  @override
  State<ProductVerificationScreen> createState() =>
      _ProductVerificationScreenState();
}

class _ProductVerificationScreenState
    extends State<ProductVerificationScreen> {
  final FirestoreService _firestore = FirestoreService();

  Future<void> _verifyProduct(ProductModel product) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Verify & Approve Product'),
        content: Text(
          'Approve product "${product.name}"? '
          'The status will update to "Verified", publishing it live on the Explore page. '
          'A notification will be sent to owner ${product.owner}.',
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

  Future<void> _rejectProduct(ProductModel product) async {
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
              'The owner will be alerted via notification with this explanation.',
            ),
            const SizedBox(height: AppSizes.md),
            TextField(
              controller: reasonController,
              decoration: const InputDecoration(
                labelText: 'Rejection Reason',
                hintText: 'Enter reason for rejection...',
                border: OutlineInputBorder(),
              ),
              maxLines: 2,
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
            content: Text('Failed to reject product: $e'),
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
          // Left Sidebar
          SidebarWidget(
            activeItem: NavItem.verification,
            onItemSelected: widget.onItemSelected,
          ),

          // Main Area
          Expanded(
            child: Column(
              children: [
                HeaderWidget(
                  title: AppStrings.productVerificationTitle,
                  subtitle: AppStrings.productVerificationSubtitle,
                  onNotificationTap: widget.onNotificationTap,
                ),

                // Pending Verification Cards List
                Expanded(
                  child: StreamBuilder<List<ProductModel>>(
                    stream: _firestore.streamPendingProducts(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      if (snapshot.hasError) {
                        return Center(
                          child: Text(
                            'Error loading pending products: ${snapshot.error}',
                            style: const TextStyle(color: AppColors.error),
                          ),
                        );
                      }

                      final pendingProducts = snapshot.data ?? [];

                      if (pendingProducts.isEmpty) {
                        return Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 72,
                                height: 72,
                                decoration: const BoxDecoration(
                                  color: AppColors.approvedBannerBg,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.check_circle_outline,
                                  color: AppColors.success,
                                  size: 40,
                                ),
                              ),
                              const SizedBox(height: AppSizes.md),
                              const Text(
                                'All Passports Verified!',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: AppSizes.xs),
                              const Text(
                                'There are currently no product passports waiting for administrator review.',
                                style: TextStyle(color: AppColors.textMuted),
                              ),
                            ],
                          ),
                        );
                      }

                      return ListView.separated(
                        padding: const EdgeInsets.all(AppSizes.xl),
                        itemCount: pendingProducts.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: AppSizes.md),
                        itemBuilder: (context, index) {
                          final product = pendingProducts[index];
                          return _buildPendingProductCard(product);
                        },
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

  Widget _buildPendingProductCard(ProductModel product) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.lg),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Thumbnail
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                border: Border.all(color: AppColors.border),
                color: AppColors.background,
              ),
              clipBehavior: Clip.antiAlias,
              child: Base64ImageWidget(
                base64String: product.imageBase64,
                fit: BoxFit.cover,
                enableZoomOnClick: true,
                previewTitle: '${product.name} (Photo)',
              ),
            ),
            const SizedBox(width: AppSizes.lg),

            // Product Information
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        product.name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(width: AppSizes.sm),
                      Chip(
                        label: Text(product.category),
                        padding: EdgeInsets.zero,
                        labelStyle: const TextStyle(fontSize: 11),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSizes.sm,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.pendingBg,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          'Pending Review',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: AppColors.pendingText,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSizes.xs),
                  Text(
                    'Brand: ${product.brand} • Model: ${product.model} • IMEI/Serial: ${product.serialNumber}',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Registered by ${product.owner} (UID: ${product.ownerId})',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Documents: ${product.documents.length} attached • Condition: ${product.condition}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSizes.lg),

            // Action Buttons
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                OutlinedButton.icon(
                  onPressed: () => PassportDetailModal.show(context, product),
                  icon: const Icon(Icons.open_in_new, size: 15),
                  label: const Text('View Full Dossier'),
                ),
                const SizedBox(height: AppSizes.sm),
                Row(
                  children: [
                    ElevatedButton.icon(
                      onPressed: () => _rejectProduct(product),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.error,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSizes.md,
                          vertical: AppSizes.xs,
                        ),
                      ),
                      icon: const Icon(Icons.close, size: 15),
                      label: const Text('Reject / Request Changes'),
                    ),
                    const SizedBox(width: AppSizes.xs),
                    ElevatedButton.icon(
                      onPressed: () => _verifyProduct(product),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.success,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSizes.md,
                          vertical: AppSizes.xs,
                        ),
                      ),
                      icon: const Icon(Icons.check, size: 15),
                      label: const Text('Verify & Approve'),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
