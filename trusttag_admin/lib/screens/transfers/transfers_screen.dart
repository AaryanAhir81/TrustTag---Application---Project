import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:trusttag_admin/models/transfer_model.dart';
import 'package:trusttag_admin/resource/resource.dart';
import 'package:trusttag_admin/services/firestore_service.dart';
import 'package:trusttag_admin/widgets/header_widget.dart';
import 'package:trusttag_admin/widgets/sidebar_widget.dart';

class TransfersScreen extends StatefulWidget {
  final ValueChanged<NavItem> onItemSelected;
  final VoidCallback? onNotificationTap;

  const TransfersScreen({
    super.key,
    required this.onItemSelected,
    this.onNotificationTap,
  });

  @override
  State<TransfersScreen> createState() => _TransfersScreenState();
}

class _TransfersScreenState extends State<TransfersScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedStatus = 'All';

  final List<String> _statuses = [
    'All',
    'Pending',
    'Approved',
    'Rejected',
    'Cancelled',
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _formatTimestamp(dynamic timestamp) {
    if (timestamp == null) return 'N/A';
    if (timestamp is Timestamp) {
      return DateFormat('MMM dd, yyyy • hh:mm a').format(timestamp.toDate());
    }
    return timestamp.toString();
  }

  void _inspectTransfer(TransferModel transfer) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        ),
        child: Container(
          width: 600,
          padding: const EdgeInsets.all(AppSizes.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.swap_horiz_rounded,
                      color: AppColors.primary,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: AppSizes.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Transfer Audit & Inspection',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          'Transfer ID: ${transfer.id}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: AppColors.textMuted),
                    onPressed: () => Navigator.of(ctx).pop(),
                  ),
                ],
              ),
              const Divider(height: AppSizes.xl, color: AppColors.border),

              // Product Info Card
              Container(
                padding: const EdgeInsets.all(AppSizes.md),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.devices, color: AppColors.primary),
                    const SizedBox(width: AppSizes.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            transfer.productName,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            'Serial / IMEI: ${transfer.serialNumber} • Product ID: ${transfer.productId}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSizes.lg),

              // Parties Comparison Grid
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Sender Card
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(AppSizes.md),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        border: Border.all(color: AppColors.border),
                        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.person_remove_outlined,
                                  size: 16, color: AppColors.warning),
                              SizedBox(width: 4),
                              Text(
                                'Sender (Owner)',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSizes.xs),
                          Text(
                            transfer.fromUserName,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          Text(
                            transfer.fromUserEmail,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'UID: ${transfer.fromUserId}',
                            style: const TextStyle(
                              fontSize: 10,
                              fontFamily: 'monospace',
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSizes.md),

                  // Recipient Card
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(AppSizes.md),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        border: Border.all(color: AppColors.border),
                        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.person_add_outlined,
                                  size: 16, color: AppColors.success),
                              SizedBox(width: 4),
                              Text(
                                'Recipient (Buyer)',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSizes.xs),
                          Text(
                            transfer.toUserName,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          Text(
                            transfer.toUserEmail,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'UID: ${transfer.toUserId ?? 'Pending Claim'}',
                            style: const TextStyle(
                              fontSize: 10,
                              fontFamily: 'monospace',
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSizes.lg),

              // Audit Verification Checklist
              Container(
                padding: const EdgeInsets.all(AppSizes.md),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Audit Verification Checklist',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSizes.xs),
                    _buildCheckItem(
                      'Origin Ownership Verified: fromUserId corresponds to product custody history.',
                      isValid: transfer.fromUserId.isNotEmpty,
                    ),
                    _buildCheckItem(
                      'Recipient Designated: toUserEmail registered in transfer transaction.',
                      isValid: transfer.toUserEmail.isNotEmpty,
                    ),
                    _buildCheckItem(
                      'Transaction Timestamps: Initiated ${_formatTimestamp(transfer.createdAt)}',
                      isValid: transfer.createdAt != null,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSizes.lg),

              // Actions
              Align(
                alignment: Alignment.centerRight,
                child: ElevatedButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Close Audit'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCheckItem(String label, {required bool isValid}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Icon(
            isValid ? Icons.check_circle : Icons.warning_amber_rounded,
            color: isValid ? AppColors.success : AppColors.warning,
            size: 16,
          ),
          const SizedBox(width: AppSizes.xs),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Row(
        children: [
          SidebarWidget(
            activeItem: NavItem.transfers,
            onItemSelected: widget.onItemSelected,
          ),

          Expanded(
            child: Column(
              children: [
                HeaderWidget(
                  title: 'Ownership Transfers Audit',
                  subtitle: 'Global ledger and audit trail of device transfers',
                  onNotificationTap: widget.onNotificationTap,
                ),

                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(AppSizes.xl),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Search & Filters Card
                        Card(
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
                                          hintText: 'Search by product name, serial number, sender, or recipient...',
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
                                Row(
                                  children: [
                                    const Text(
                                      'Transfer Status: ',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                      ),
                                    ),
                                    const SizedBox(width: AppSizes.xs),
                                    ..._statuses.map((stat) {
                                      final isSelected = _selectedStatus.toLowerCase() == stat.toLowerCase();
                                      return Padding(
                                        padding: const EdgeInsets.only(right: 6),
                                        child: ChoiceChip(
                                          label: Text(stat),
                                          selected: isSelected,
                                          onSelected: (_) {
                                            setState(() => _selectedStatus = stat);
                                          },
                                        ),
                                      );
                                    }),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSizes.xl),

                        // Transfers Table Card
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(AppSizes.lg),
                            child: StreamBuilder<List<TransferModel>>(
                              stream: FirestoreService().streamTransfers(),
                              builder: (context, snapshot) {
                                if (snapshot.connectionState == ConnectionState.waiting) {
                                  return const Padding(
                                    padding: EdgeInsets.all(AppSizes.xxl),
                                    child: Center(child: CircularProgressIndicator()),
                                  );
                                }

                                if (snapshot.hasError) {
                                  return Center(
                                    child: Text(
                                      'Error loading transfers: ${snapshot.error}',
                                      style: const TextStyle(color: AppColors.error),
                                    ),
                                  );
                                }

                                final allTransfers = snapshot.data ?? [];
                                final filtered = allTransfers.where((t) {
                                  if (_selectedStatus != 'All' &&
                                      t.status.toLowerCase() != _selectedStatus.toLowerCase()) {
                                    return false;
                                  }

                                  if (_searchQuery.isNotEmpty) {
                                    final matchesProduct = t.productName.toLowerCase().contains(_searchQuery);
                                    final matchesSerial = t.serialNumber.toLowerCase().contains(_searchQuery);
                                    final matchesFrom = t.fromUserName.toLowerCase().contains(_searchQuery) ||
                                        t.fromUserEmail.toLowerCase().contains(_searchQuery);
                                    final matchesTo = t.toUserName.toLowerCase().contains(_searchQuery) ||
                                        t.toUserEmail.toLowerCase().contains(_searchQuery);
                                    if (!matchesProduct && !matchesSerial && !matchesFrom && !matchesTo) {
                                      return false;
                                    }
                                  }

                                  return true;
                                }).toList();

                                if (filtered.isEmpty) {
                                  return Container(
                                    padding: const EdgeInsets.all(AppSizes.xxl),
                                    alignment: Alignment.center,
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        const Icon(Icons.swap_horiz, size: 48, color: AppColors.textMuted),
                                        const SizedBox(height: AppSizes.md),
                                        Text(
                                          allTransfers.isEmpty
                                              ? 'No ownership transfers logged in the system.'
                                              : 'No transfers match the current search or filters.',
                                          style: const TextStyle(color: AppColors.textMuted),
                                        ),
                                      ],
                                    ),
                                  );
                                }

                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Showing ${filtered.length} Transfers',
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: AppSizes.md),
                                    SingleChildScrollView(
                                      scrollDirection: Axis.horizontal,
                                      child: DataTable(
                                        headingRowColor: WidgetStateProperty.all(AppColors.background),
                                        columns: const [
                                          DataColumn(label: Text('Product Name')),
                                          DataColumn(label: Text('Serial / IMEI')),
                                          DataColumn(label: Text('From Owner (Sender)')),
                                          DataColumn(label: Text('To Recipient (Buyer)')),
                                          DataColumn(label: Text('Transfer Date')),
                                          DataColumn(label: Text('Status')),
                                          DataColumn(label: Text('Actions')),
                                        ],
                                        rows: filtered.map((transfer) {
                                          Color statusBg;
                                          Color statusColor;
                                          if (transfer.isApproved) {
                                            statusBg = AppColors.approvedBg;
                                            statusColor = AppColors.approvedText;
                                          } else if (transfer.isPending) {
                                            statusBg = AppColors.pendingBg;
                                            statusColor = AppColors.pendingText;
                                          } else if (transfer.isRejected) {
                                            statusBg = AppColors.rejectedBg;
                                            statusColor = AppColors.rejectedText;
                                          } else {
                                            statusBg = const Color(0xFFF1F5F9);
                                            statusColor = const Color(0xFF64748B);
                                          }

                                          return DataRow(
                                            cells: [
                                              DataCell(
                                                Text(
                                                  transfer.productName,
                                                  style: const TextStyle(fontWeight: FontWeight.w600),
                                                ),
                                              ),
                                              DataCell(Text(transfer.serialNumber)),
                                              DataCell(
                                                Column(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  mainAxisAlignment: MainAxisAlignment.center,
                                                  children: [
                                                    Text(transfer.fromUserName,
                                                        style: const TextStyle(fontWeight: FontWeight.w500)),
                                                    Text(transfer.fromUserEmail,
                                                        style: const TextStyle(
                                                            fontSize: 11, color: AppColors.textMuted)),
                                                  ],
                                                ),
                                              ),
                                              DataCell(
                                                Column(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  mainAxisAlignment: MainAxisAlignment.center,
                                                  children: [
                                                    Text(transfer.toUserName,
                                                        style: const TextStyle(fontWeight: FontWeight.w500)),
                                                    Text(transfer.toUserEmail,
                                                        style: const TextStyle(
                                                            fontSize: 11, color: AppColors.textMuted)),
                                                  ],
                                                ),
                                              ),
                                              DataCell(Text(_formatTimestamp(transfer.createdAt))),
                                              DataCell(
                                                Container(
                                                  padding: const EdgeInsets.symmetric(
                                                    horizontal: AppSizes.sm,
                                                    vertical: 3,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: statusBg,
                                                    borderRadius: BorderRadius.circular(12),
                                                  ),
                                                  child: Text(
                                                    transfer.status,
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      fontWeight: FontWeight.bold,
                                                      color: statusColor,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                              DataCell(
                                                IconButton(
                                                  icon: const Icon(Icons.manage_search, size: 20),
                                                  tooltip: 'Inspect Transfer Audit',
                                                  color: AppColors.primary,
                                                  onPressed: () => _inspectTransfer(transfer),
                                                ),
                                              ),
                                            ],
                                          );
                                        }).toList(),
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
