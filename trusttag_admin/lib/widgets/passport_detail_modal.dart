import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:trusttag_admin/models/product_model.dart';
import 'package:trusttag_admin/models/service_history_model.dart';
import 'package:trusttag_admin/models/transfer_model.dart';
import 'package:trusttag_admin/resource/resource.dart';
import 'package:trusttag_admin/services/firestore_service.dart';
import 'package:trusttag_admin/widgets/base64_image_widget.dart';

class PassportDetailModal extends StatefulWidget {
  final ProductModel product;
  final VoidCallback? onStatusChanged;

  const PassportDetailModal({
    super.key,
    required this.product,
    this.onStatusChanged,
  });

  static Future<void> show(
    BuildContext context,
    ProductModel product, {
    VoidCallback? onStatusChanged,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => PassportDetailModal(
        product: product,
        onStatusChanged: onStatusChanged,
      ),
    );
  }

  @override
  State<PassportDetailModal> createState() => _PassportDetailModalState();
}

class _PassportDetailModalState extends State<PassportDetailModal> {
  late ProductModel _product;
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    _product = widget.product;
  }

  String _formatTimestamp(dynamic timestamp) {
    if (timestamp == null) return 'N/A';
    if (timestamp is Timestamp) {
      return DateFormat('MMM dd, yyyy • hh:mm a').format(timestamp.toDate());
    }
    return timestamp.toString();
  }

  Future<void> _handleVerify() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Verify & Approve Product'),
        content: Text(
          'Are you sure you want to approve "${_product.name}"? '
          'Its status will update to "Verified", allowing it to go live on the user Explore page. '
          'A notification will be sent to owner ${_product.owner}.',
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

    setState(() => _isProcessing = true);
    try {
      await FirestoreService().verifyProduct(
        _product.id,
        ownerId: _product.ownerId,
        productName: _product.name,
      );

      setState(() {
        _product = ProductModel(
          id: _product.id,
          name: _product.name,
          brand: _product.brand,
          model: _product.model,
          category: _product.category,
          serialNumber: _product.serialNumber,
          status: 'Verified',
          condition: _product.condition,
          owner: _product.owner,
          ownerId: _product.ownerId,
          purchaseDate: _product.purchaseDate,
          price: _product.price,
          seller: _product.seller,
          warrantyStart: _product.warrantyStart,
          warrantyEnd: _product.warrantyEnd,
          imageBase64: _product.imageBase64,
          documents: _product.documents,
          serviceRecords: _product.serviceRecords,
          rejectionReason: null,
          createdAt: _product.createdAt,
        );
      });

      widget.onStatusChanged?.call();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Product verified and approved! Live on Explore.'),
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
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _handleReject() async {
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
              'Rejecting this product will set its status to "Rejected" and record the rejection reason. '
              'The owner will receive a notification with this explanation.',
            ),
            const SizedBox(height: AppSizes.md),
            TextField(
              controller: reasonController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Rejection Reason',
                hintText: 'Explain why the verification could not be approved...',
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

    setState(() => _isProcessing = true);
    try {
      final reason = reasonController.text.trim();
      await FirestoreService().rejectProduct(
        _product.id,
        ownerId: _product.ownerId,
        productName: _product.name,
        reason: reason,
      );

      setState(() {
        _product = ProductModel(
          id: _product.id,
          name: _product.name,
          brand: _product.brand,
          model: _product.model,
          category: _product.category,
          serialNumber: _product.serialNumber,
          status: 'Rejected',
          condition: _product.condition,
          owner: _product.owner,
          ownerId: _product.ownerId,
          purchaseDate: _product.purchaseDate,
          price: _product.price,
          seller: _product.seller,
          warrantyStart: _product.warrantyStart,
          warrantyEnd: _product.warrantyEnd,
          imageBase64: _product.imageBase64,
          documents: _product.documents,
          serviceRecords: _product.serviceRecords,
          rejectionReason: reason,
          createdAt: _product.createdAt,
        );
      });

      widget.onStatusChanged?.call();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Product rejected and owner notified.'),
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
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    Color statusBg;
    Color statusColor;
    if (_product.isVerified) {
      statusBg = AppColors.approvedBg;
      statusColor = AppColors.approvedText;
    } else if (_product.isPending) {
      statusBg = AppColors.pendingBg;
      statusColor = AppColors.pendingText;
    } else if (_product.isRejected) {
      statusBg = AppColors.rejectedBg;
      statusColor = AppColors.rejectedText;
    } else {
      statusBg = const Color(0xFFEDE9FE);
      statusColor = const Color(0xFF6D28D9);
    }

    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
      ),
      insetPadding: const EdgeInsets.symmetric(horizontal: 40, vertical: 30),
      child: Container(
        width: 880,
        constraints: const BoxConstraints(maxHeight: 780),
        child: Column(
          children: [
            // Top Modal Header Bar
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSizes.xl,
                vertical: AppSizes.md,
              ),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: AppColors.border)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(AppSizes.xs),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.qr_code_2_rounded,
                      color: AppColors.primary,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: AppSizes.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _product.name,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          'ID: ${_product.id} • Serial: ${_product.serialNumber}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSizes.md,
                      vertical: AppSizes.xs,
                    ),
                    decoration: BoxDecoration(
                      color: statusBg,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      _product.status.toUpperCase(),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: statusColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSizes.md),
                  IconButton(
                    icon: const Icon(Icons.close, color: AppColors.textMuted),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),

            // Modal Body
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSizes.xl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Rejection Banner if Rejected
                    if (_product.isRejected) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(AppSizes.md),
                        decoration: BoxDecoration(
                          color: AppColors.rejectedBannerBg,
                          borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                          border: Border.all(
                            color: AppColors.error.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.cancel_outlined,
                                color: AppColors.error, size: 20),
                            const SizedBox(width: AppSizes.sm),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Product Verification Rejected',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.rejectedText,
                                      fontSize: 13,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _product.rejectionReason != null &&
                                            _product.rejectionReason!.isNotEmpty
                                        ? 'Reason: ${_product.rejectionReason!}'
                                        : 'This product passport was rejected by system administrator.',
                                    style: const TextStyle(
                                      color: AppColors.textSecondary,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSizes.lg),
                    ],

                    // Overview: Image & Key Specs
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Base64 Product Image with zoom
                        ClipRRect(
                          borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                          child: Container(
                            width: 180,
                            height: 180,
                            decoration: BoxDecoration(
                              color: AppColors.background,
                              border: Border.all(color: AppColors.border),
                              borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                            ),
                            child: Base64ImageWidget(
                              base64String: _product.imageBase64,
                              fit: BoxFit.contain,
                              enableZoomOnClick: true,
                              previewTitle: '${_product.name} (Photo)',
                              placeholderIcon: Icons.image_outlined,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSizes.xl),

                        // Specs Grid
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildSpecItem('Brand / Model', '${_product.brand} ${_product.model}'),
                              _buildSpecItem('Category', _product.category),
                              _buildSpecItem('Condition', _product.condition),
                              _buildSpecItem('Registered Owner', _product.owner),
                              _buildSpecItem('Owner UID', _product.ownerId),
                              _buildSpecItem('Purchase Date', _product.purchaseDate.isNotEmpty ? _product.purchaseDate : 'N/A'),
                              _buildSpecItem('Purchase Price', _product.price.isNotEmpty ? _product.price : 'N/A'),
                              _buildSpecItem('Store / Seller', _product.seller.isNotEmpty ? _product.seller : 'N/A'),
                              _buildSpecItem('Warranty Period', '${_product.warrantyStart} to ${_product.warrantyEnd}'),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: AppSizes.xxl, color: AppColors.border),

                    // Section: Documents & Receipts
                    Row(
                      children: [
                        const Icon(Icons.description_outlined,
                            color: AppColors.primary, size: 20),
                        const SizedBox(width: AppSizes.sm),
                        const Text(
                          'Attached Documents & Proof of Purchase',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(width: AppSizes.sm),
                        Chip(
                          label: Text('${_product.documents.length} Files'),
                          padding: EdgeInsets.zero,
                          labelStyle: const TextStyle(fontSize: 11),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSizes.md),
                    _buildDocumentsSection(),
                    const Divider(height: AppSizes.xxl, color: AppColors.border),

                    // Section: Ownership Timeline & Custody History
                    Row(
                      children: [
                        const Icon(Icons.timeline,
                            color: AppColors.accentTag, size: 20),
                        const SizedBox(width: AppSizes.sm),
                        const Text(
                          'Chain of Custody & Ownership Timeline',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSizes.md),
                    _buildCustodyTimeline(),
                    const Divider(height: AppSizes.xxl, color: AppColors.border),

                    // Section: Service Records
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.build_outlined,
                                color: Color(0xFFF97316), size: 20),
                            SizedBox(width: AppSizes.sm),
                            Text(
                              'Maintenance & Service Records',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                        TextButton.icon(
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.primary,
                          ),
                          onPressed: _showAddServiceRecordDialog,
                          icon: const Icon(Icons.add_circle_outline, size: 16),
                          label: const Text('Add Service Record'),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSizes.md),
                    _buildServiceRecordsSection(),
                  ],
                ),
              ),
            ),

            // Bottom Action Bar
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSizes.xl,
                vertical: AppSizes.md,
              ),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Close Details'),
                  ),
                  Row(
                    children: [
                      // Reject Button
                      ElevatedButton.icon(
                        onPressed: (_isProcessing || _product.isRejected)
                            ? null
                            : _handleReject,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.error,
                          foregroundColor: Colors.white,
                        ),
                        icon: const Icon(Icons.cancel_outlined, size: 16),
                        label: Text(_product.isRejected
                            ? 'Already Rejected'
                            : 'Reject / Request Changes'),
                      ),
                      const SizedBox(width: AppSizes.md),

                      // Verify Button
                      ElevatedButton.icon(
                        onPressed: (_isProcessing || _product.isVerified)
                            ? null
                            : _handleVerify,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.success,
                          foregroundColor: Colors.white,
                        ),
                        icon: _isProcessing
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.verified, size: 16),
                        label: Text(_product.isVerified
                            ? 'Already Verified'
                            : 'Verify & Approve Product'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSpecItem(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textMuted,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDocumentsSection() {
    if (_product.documents.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(AppSizes.lg),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(AppSizes.radiusMd),
          border: Border.all(color: AppColors.border),
        ),
        child: const Center(
          child: Text(
            'No documents attached to this passport.',
            style: TextStyle(color: AppColors.textMuted),
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        return Wrap(
          spacing: AppSizes.md,
          runSpacing: AppSizes.md,
          children: _product.documents.map((doc) {
            final docName = doc['name'] ?? doc['fileName'] ?? 'Document';
            final docType = (doc['type'] as String? ?? 'file').toLowerCase();
            final base64Content = doc['base64'] as String?;
            final hasImage = base64Content != null && base64Content.isNotEmpty;

            return InkWell(
              onTap: hasImage
                  ? () {
                      final bytes = Base64ImageWidget.decodeBase64(base64Content);
                      if (bytes != null) {
                        showDialog(
                          context: context,
                          builder: (ctx) => Dialog(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                AppBar(
                                  title: Text(docName),
                                  actions: [
                                    IconButton(
                                      icon: const Icon(Icons.close),
                                      onPressed: () => Navigator.of(ctx).pop(),
                                    ),
                                  ],
                                ),
                                Padding(
                                  padding: const EdgeInsets.all(AppSizes.lg),
                                  child: InteractiveViewer(
                                    child: Image.memory(bytes),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }
                    }
                  : null,
              borderRadius: BorderRadius.circular(AppSizes.radiusMd),
              child: Container(
                width: 250,
                padding: const EdgeInsets.all(AppSizes.md),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  border: Border.all(color: AppColors.border),
                  borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: docType.contains('pdf')
                            ? const Color(0xFFFEE2E2)
                            : AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: hasImage
                          ? Base64ImageWidget(
                              base64String: base64Content,
                              fit: BoxFit.cover,
                            )
                          : Icon(
                              docType.contains('pdf')
                                  ? Icons.picture_as_pdf_outlined
                                  : Icons.description_outlined,
                              color: docType.contains('pdf')
                                  ? AppColors.error
                                  : AppColors.primary,
                            ),
                    ),
                    const SizedBox(width: AppSizes.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            docName,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            hasImage ? 'Click to inspect' : 'Document attached',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildCustodyTimeline() {
    return StreamBuilder<List<TransferModel>>(
      stream: FirestoreService().streamTransfers(),
      builder: (context, snapshot) {
        final allTransfers = snapshot.data ?? [];
        final productTransfers = allTransfers
            .where((t) => t.productId == _product.id)
            .toList();

        return Container(
          padding: const EdgeInsets.all(AppSizes.md),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(AppSizes.radiusMd),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Event 1: Origin creation
              _buildTimelineStep(
                icon: Icons.add_circle_outline,
                iconColor: AppColors.primary,
                title: 'Passport Minted & Registered',
                subtitle: 'Registered by initial owner ${_product.owner}',
                dateStr: _formatTimestamp(_product.createdAt),
                isLast: productTransfers.isEmpty,
              ),

              // Events 2+: Transfer chain
              ...productTransfers.map((t) {
                final isLast = productTransfers.last == t;
                return _buildTimelineStep(
                  icon: t.isApproved
                      ? Icons.check_circle_outline
                      : (t.isPending ? Icons.pending_outlined : Icons.cancel_outlined),
                  iconColor: t.isApproved
                      ? AppColors.success
                      : (t.isPending ? AppColors.warning : AppColors.error),
                  title: 'Ownership Transfer (${t.status})',
                  subtitle: 'From ${t.fromUserName} (${t.fromUserEmail}) → To ${t.toUserName} (${t.toUserEmail})',
                  dateStr: _formatTimestamp(t.createdAt),
                  isLast: isLast,
                );
              }),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTimelineStep({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required String dateStr,
    required bool isLast,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Icon(icon, color: iconColor, size: 20),
            if (!isLast)
              Container(
                width: 2,
                height: 34,
                color: AppColors.border,
                margin: const EdgeInsets.symmetric(vertical: 4),
              ),
          ],
        ),
        const SizedBox(width: AppSizes.md),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(bottom: AppSizes.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      dateStr,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildServiceRecordsSection() {
    if (_product.serviceRecords.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(AppSizes.lg),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(AppSizes.radiusMd),
          border: Border.all(color: AppColors.border),
        ),
        child: const Center(
          child: Text(
            'No service or repair records logged for this device.',
            style: TextStyle(color: AppColors.textMuted),
          ),
        ),
      );
    }

    return Column(
      children: _product.serviceRecords.asMap().entries.map((entry) {
        final index = entry.key;
        final record = entry.value;

        final title = record['title'] ?? record['serviceType'] ?? 'Service Record';
        final provider = record['provider'] ?? record['serviceCenter'] ?? 'Authorized Service Center';
        final date = record['date'] ?? 'N/A';
        final cost = record['cost'] ?? 'Under Warranty';
        final statusStr = record['status'] as String? ?? 'completed';
        final notes = record['notes'] as String? ?? '';

        Color badgeBg = AppColors.approvedBg;
        Color badgeText = AppColors.approvedText;
        String statusLabel = 'Completed';

        if (statusStr.toLowerCase().contains('progress')) {
          badgeBg = AppColors.primaryLight;
          badgeText = AppColors.primary;
          statusLabel = 'In Progress';
        } else if (statusStr.toLowerCase().contains('pending')) {
          badgeBg = AppColors.pendingBg;
          badgeText = AppColors.pendingText;
          statusLabel = 'Pending';
        }

        return Container(
          margin: const EdgeInsets.only(bottom: AppSizes.sm),
          padding: const EdgeInsets.all(AppSizes.md),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppSizes.radiusMd),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(
                  color: Color(0xFFFFF7ED),
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: Icon(Icons.build_circle, color: Color(0xFFF97316), size: 20),
                ),
              ),
              const SizedBox(width: AppSizes.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSizes.sm,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: badgeBg,
                            borderRadius: BorderRadius.circular(AppSizes.radiusXl),
                          ),
                          child: Text(
                            statusLabel,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: badgeText,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Provider: $provider • $cost',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                    if (notes.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        notes,
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 12,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: AppSizes.md),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    date,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      InkWell(
                        onTap: () => _showEditServiceRecordDialog(index, record),
                        child: const Padding(
                          padding: EdgeInsets.all(4.0),
                          child: Icon(Icons.edit_outlined,
                              size: 16, color: AppColors.textSecondary),
                        ),
                      ),
                      const SizedBox(width: 4),
                      InkWell(
                        onTap: () => _confirmDeleteServiceRecord(index, record),
                        child: const Padding(
                          padding: EdgeInsets.all(4.0),
                          child: Icon(Icons.delete_outline,
                              size: 16, color: AppColors.error),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  void _showAddServiceRecordDialog() {
    final serviceCenterController =
        TextEditingController(text: 'Authorized Service Care');
    final serviceTypeController = TextEditingController();
    final dateController =
        TextEditingController(text: DateTime.now().toString().split(' ')[0]);
    final costController = TextEditingController(text: 'Under Warranty');
    final notesController = TextEditingController();
    ServiceStatus status = ServiceStatus.completed;
    bool isSaving = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('Add Service Record for ${_product.name}'),
          content: SingleChildScrollView(
            child: SizedBox(
              width: 420,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: serviceTypeController,
                    decoration: const InputDecoration(
                      labelText: 'Service Type / Work Done *',
                      hintText: 'e.g. Battery Replacement, Screen Repair',
                    ),
                  ),
                  const SizedBox(height: AppSizes.sm),
                  TextField(
                    controller: serviceCenterController,
                    decoration: const InputDecoration(
                      labelText: 'Service Center / Provider *',
                      hintText: 'e.g. Apple Authorized Care',
                    ),
                  ),
                  const SizedBox(height: AppSizes.sm),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: dateController,
                          decoration: const InputDecoration(
                            labelText: 'Date',
                            hintText: 'YYYY-MM-DD',
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSizes.md),
                      Expanded(
                        child: TextField(
                          controller: costController,
                          decoration: const InputDecoration(
                            labelText: 'Cost / Warranty',
                            hintText: 'Under Warranty',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSizes.md),
                  DropdownButtonFormField<ServiceStatus>(
                    initialValue: status,
                    decoration: const InputDecoration(labelText: 'Status'),
                    items: const [
                      DropdownMenuItem(
                          value: ServiceStatus.completed,
                          child: Text('Completed')),
                      DropdownMenuItem(
                          value: ServiceStatus.inProgress,
                          child: Text('In Progress')),
                      DropdownMenuItem(
                          value: ServiceStatus.pending,
                          child: Text('Pending')),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        setDialogState(() => status = val);
                      }
                    },
                  ),
                  const SizedBox(height: AppSizes.sm),
                  TextField(
                    controller: notesController,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Diagnostic Notes & Work Summary',
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: isSaving ? null : () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
              onPressed: isSaving
                  ? null
                  : () async {
                      if (serviceTypeController.text.trim().isEmpty ||
                          serviceCenterController.text.trim().isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                                'Please provide service type and service center.'),
                            backgroundColor: AppColors.error,
                          ),
                        );
                        return;
                      }

                      setDialogState(() => isSaving = true);

                      final newRecord = ServiceHistoryModel(
                        id: 'SR-${DateTime.now().millisecondsSinceEpoch}',
                        productId: _product.id,
                        productName: _product.name,
                        serialNumber: _product.serialNumber,
                        serviceCenter: serviceCenterController.text.trim(),
                        serviceType: serviceTypeController.text.trim(),
                        date: dateController.text.trim(),
                        cost: costController.text.trim(),
                        status: status,
                        notes: notesController.text.trim(),
                      );

                      try {
                        await FirestoreService().addServiceRecordToProduct(
                          productId: _product.id,
                          record: newRecord,
                          ownerId: _product.ownerId,
                        );

                        final updatedList = List<Map<String, dynamic>>.from(
                            _product.serviceRecords)
                          ..add(newRecord.toJson());

                        if (!mounted) return;
                        setState(() {
                          _product = _product.copyWith(
                            serviceRecords: updatedList,
                          );
                        });

                        widget.onStatusChanged?.call();

                        if (ctx.mounted) {
                          Navigator.of(ctx).pop();
                        }
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Service record added successfully!'),
                              backgroundColor: AppColors.success,
                            ),
                          );
                        }
                      } catch (e) {
                        setDialogState(() => isSaving = false);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Failed to add service record: $e'),
                              backgroundColor: AppColors.error,
                            ),
                          );
                        }
                      }
                    },
              child: isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('Save Record'),
            ),
          ],
        ),
      ),
    );
  }

  void _showEditServiceRecordDialog(int index, Map<String, dynamic> record) {
    final serviceCenterController = TextEditingController(
        text: record['provider'] ?? record['serviceCenter'] ?? '');
    final serviceTypeController = TextEditingController(
        text: record['title'] ?? record['serviceType'] ?? '');
    final dateController =
        TextEditingController(text: record['date'] ?? '');
    final costController =
        TextEditingController(text: record['cost'] ?? 'Under Warranty');
    final notesController =
        TextEditingController(text: record['notes'] ?? '');
    ServiceStatus status = ServiceStatusExtension.fromString(
        record['status'] as String?);
    bool isSaving = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('Edit Service Record (${_product.name})'),
          content: SingleChildScrollView(
            child: SizedBox(
              width: 420,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: serviceTypeController,
                    decoration: const InputDecoration(
                      labelText: 'Service Type / Work Done *',
                    ),
                  ),
                  const SizedBox(height: AppSizes.sm),
                  TextField(
                    controller: serviceCenterController,
                    decoration: const InputDecoration(
                      labelText: 'Service Center / Provider *',
                    ),
                  ),
                  const SizedBox(height: AppSizes.sm),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: dateController,
                          decoration: const InputDecoration(labelText: 'Date'),
                        ),
                      ),
                      const SizedBox(width: AppSizes.md),
                      Expanded(
                        child: TextField(
                          controller: costController,
                          decoration:
                              const InputDecoration(labelText: 'Cost / Warranty'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSizes.md),
                  DropdownButtonFormField<ServiceStatus>(
                    initialValue: status,
                    decoration: const InputDecoration(labelText: 'Status'),
                    items: const [
                      DropdownMenuItem(
                          value: ServiceStatus.completed,
                          child: Text('Completed')),
                      DropdownMenuItem(
                          value: ServiceStatus.inProgress,
                          child: Text('In Progress')),
                      DropdownMenuItem(
                          value: ServiceStatus.pending,
                          child: Text('Pending')),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        setDialogState(() => status = val);
                      }
                    },
                  ),
                  const SizedBox(height: AppSizes.sm),
                  TextField(
                    controller: notesController,
                    maxLines: 2,
                    decoration: const InputDecoration(labelText: 'Notes'),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: isSaving ? null : () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
              onPressed: isSaving
                  ? null
                  : () async {
                      setDialogState(() => isSaving = true);

                      final updatedRecord = ServiceHistoryModel(
                        id: record['id'] ?? 'SR-${_product.id}-$index',
                        productId: _product.id,
                        productName: _product.name,
                        serialNumber: _product.serialNumber,
                        serviceCenter: serviceCenterController.text.trim(),
                        serviceType: serviceTypeController.text.trim(),
                        date: dateController.text.trim(),
                        cost: costController.text.trim(),
                        status: status,
                        notes: notesController.text.trim(),
                        recordIndex: index,
                      );

                      try {
                        await FirestoreService().updateServiceRecordInProduct(
                          productId: _product.id,
                          recordIndex: index,
                          updatedRecord: updatedRecord,
                        );

                        final updatedList = List<Map<String, dynamic>>.from(
                            _product.serviceRecords);
                        if (index < updatedList.length) {
                          updatedList[index] = updatedRecord.toJson();
                        }

                        if (!mounted) return;
                        setState(() {
                          _product = _product.copyWith(
                            serviceRecords: updatedList,
                          );
                        });

                        widget.onStatusChanged?.call();

                        if (ctx.mounted) {
                          Navigator.of(ctx).pop();
                        }
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Service record updated!'),
                              backgroundColor: AppColors.success,
                            ),
                          );
                        }
                      } catch (e) {
                        setDialogState(() => isSaving = false);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Failed to update: $e'),
                              backgroundColor: AppColors.error,
                            ),
                          );
                        }
                      }
                    },
              child: isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('Save Changes'),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDeleteServiceRecord(int index, Map<String, dynamic> record) {
    bool isDeleting = false;
    final title = record['title'] ?? record['serviceType'] ?? 'Service Record';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Delete Service Record?'),
          content: Text(
            'Are you sure you want to delete "$title" from ${_product.name}? This cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: isDeleting ? null : () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.error,
                foregroundColor: Colors.white,
              ),
              onPressed: isDeleting
                  ? null
                  : () async {
                      setDialogState(() => isDeleting = true);

                      try {
                        await FirestoreService().deleteServiceRecordFromProduct(
                          productId: _product.id,
                          recordIndex: index,
                          recordId: record['id'] as String?,
                        );

                        final updatedList = List<Map<String, dynamic>>.from(
                            _product.serviceRecords);
                        if (index < updatedList.length) {
                          updatedList.removeAt(index);
                        }

                        if (!mounted) return;
                        setState(() {
                          _product = _product.copyWith(
                            serviceRecords: updatedList,
                          );
                        });

                        widget.onStatusChanged?.call();

                        if (ctx.mounted) {
                          Navigator.of(ctx).pop();
                        }
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Service record deleted.'),
                              backgroundColor: AppColors.success,
                            ),
                          );
                        }
                      } catch (e) {
                        setDialogState(() => isDeleting = false);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Failed to delete: $e'),
                              backgroundColor: AppColors.error,
                            ),
                          );
                        }
                      }
                    },
              child: isDeleting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('Delete'),
            ),
          ],
        ),
      ),
    );
  }
}
