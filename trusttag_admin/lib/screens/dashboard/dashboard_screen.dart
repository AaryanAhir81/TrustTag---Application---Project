import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:trusttag_admin/models/product_model.dart';
import 'package:trusttag_admin/models/transfer_model.dart';
import 'package:trusttag_admin/resource/resource.dart';
import 'package:trusttag_admin/services/firestore_service.dart';
import 'package:trusttag_admin/widgets/base64_image_widget.dart';
import 'package:trusttag_admin/widgets/broadcast_alert_dialog.dart';
import 'package:trusttag_admin/widgets/header_widget.dart';
import 'package:trusttag_admin/widgets/sidebar_widget.dart';

class DashboardScreen extends StatelessWidget {
  final ValueChanged<NavItem> onItemSelected;
  final VoidCallback? onNotificationTap;

  const DashboardScreen({
    super.key,
    required this.onItemSelected,
    this.onNotificationTap,
  });

  void _showBroadcastModal(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => const BroadcastAlertDialog(),
    );
  }

  String _formatTimestamp(dynamic timestamp) {
    if (timestamp == null) return 'N/A';
    if (timestamp is Timestamp) {
      return DateFormat('MMM dd, yyyy • hh:mm a').format(timestamp.toDate());
    }
    return timestamp.toString();
  }

  @override
  Widget build(BuildContext context) {
    final firestore = FirestoreService();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Row(
        children: [
          // Left Navigation Sidebar
          SidebarWidget(
            activeItem: NavItem.dashboard,
            onItemSelected: onItemSelected,
          ),

          // Main Dashboard Content Area
          Expanded(
            child: Column(
              children: [
                // Top Header Bar
                HeaderWidget(
                  title: AppStrings.dashboardTitle,
                  subtitle: AppStrings.welcomeBackAdmin,
                  onNotificationTap: onNotificationTap,
                ),

                // Scrollable Dashboard Body
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(AppSizes.xl),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Quick Action Buttons Bar
                        _buildQuickActionsBar(context),
                        const SizedBox(height: AppSizes.xl),

                        // 1. Metric Stat Cards Grid (5 Live Firestore Streams)
                        _buildMetricsGrid(firestore),
                        const SizedBox(height: AppSizes.xl),

                        // 2. Real-time Live Transfers Table
                        _buildLiveTransfersCard(context, firestore),
                        const SizedBox(height: AppSizes.xl),

                        // 3. Real-time Pending Verifications Table
                        _buildPendingVerificationsCard(context, firestore),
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

  Widget _buildQuickActionsBar(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSizes.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          const Icon(Icons.flash_on_rounded, color: AppColors.warning, size: 22),
          const SizedBox(width: AppSizes.sm),
          const Text(
            'Quick Actions:',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(width: AppSizes.md),
          Wrap(
            spacing: AppSizes.sm,
            runSpacing: AppSizes.xs,
            children: [
              ActionChip(
                avatar: const Icon(Icons.verified_user_outlined, size: 16, color: AppColors.primary),
                label: const Text('Verify Passports'),
                onPressed: () => onItemSelected(NavItem.verification),
              ),
              ActionChip(
                avatar: const Icon(Icons.swap_horiz, size: 16, color: AppColors.accentTag),
                label: const Text('Audit Transfers'),
                onPressed: () => onItemSelected(NavItem.transfers),
              ),
              ActionChip(
                avatar: const Icon(Icons.people_outline, size: 16, color: AppColors.success),
                label: const Text('User Directory'),
                onPressed: () => onItemSelected(NavItem.users),
              ),
              ActionChip(
                avatar: const Icon(Icons.campaign_outlined, size: 16, color: AppColors.warning),
                label: const Text('Broadcast Alert'),
                onPressed: () => _showBroadcastModal(context),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetricsGrid(FirestoreService firestore) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > 1100;
        final count = isWide ? 5 : (constraints.maxWidth > 700 ? 3 : 2);

        return GridView.count(
          crossAxisCount: count,
          crossAxisSpacing: AppSizes.md,
          mainAxisSpacing: AppSizes.md,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: isWide ? 1.7 : 1.35,
          children: [
            // 1. Total Users
            StreamBuilder<int>(
              stream: firestore.streamTotalUsersCount(),
              builder: (context, snapshot) {
                return _StatCard(
                  icon: Icons.groups_rounded,
                  iconBgColor: AppColors.statUsersBg,
                  value: snapshot.hasData ? '${snapshot.data}' : '...',
                  label: AppStrings.statTotalUsers,
                  onTap: () => onItemSelected(NavItem.users),
                );
              },
            ),

            // 2. Total Passports
            StreamBuilder<int>(
              stream: firestore.streamTotalProductsCount(),
              builder: (context, snapshot) {
                return _StatCard(
                  icon: Icons.inventory_2,
                  iconBgColor: AppColors.statProductsBg,
                  value: snapshot.hasData ? '${snapshot.data}' : '...',
                  label: AppStrings.statTotalProducts,
                  onTap: () => onItemSelected(NavItem.products),
                );
              },
            ),

            // 3. Verified Passports
            StreamBuilder<int>(
              stream: firestore.streamVerifiedProductsCount(),
              builder: (context, snapshot) {
                return _StatCard(
                  icon: Icons.verified,
                  iconBgColor: AppColors.statVerifiedBg,
                  value: snapshot.hasData ? '${snapshot.data}' : '...',
                  label: AppStrings.statVerified,
                  onTap: () => onItemSelected(NavItem.products),
                );
              },
            ),

            // 4. Pending Verification
            StreamBuilder<int>(
              stream: firestore.streamPendingProductsCount(),
              builder: (context, snapshot) {
                return _StatCard(
                  icon: Icons.access_time_filled,
                  iconBgColor: AppColors.statPendingBg,
                  value: snapshot.hasData ? '${snapshot.data}' : '...',
                  label: AppStrings.statPendingReview,
                  onTap: () => onItemSelected(NavItem.verification),
                );
              },
            ),

            // 5. Active Transfers (Pending)
            StreamBuilder<int>(
              stream: firestore.streamActiveTransfersCount(),
              builder: (context, snapshot) {
                return _StatCard(
                  icon: Icons.swap_horiz_rounded,
                  iconBgColor: const Color(0xFF8B5CF6),
                  value: snapshot.hasData ? '${snapshot.data}' : '...',
                  label: 'Active Transfers',
                  onTap: () => onItemSelected(NavItem.transfers),
                );
              },
            ),
          ],
        );
      },
    );
  }

  Widget _buildLiveTransfersCard(BuildContext context, FirestoreService firestore) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    Icon(Icons.swap_horizontal_circle_outlined,
                        color: AppColors.primary, size: 20),
                    SizedBox(width: AppSizes.sm),
                    Text(
                      'Live Transfers Stream',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
                TextButton.icon(
                  onPressed: () => onItemSelected(NavItem.transfers),
                  icon: const Icon(Icons.arrow_forward, size: 16),
                  label: const Text('View All Transfers'),
                ),
              ],
            ),
            const SizedBox(height: AppSizes.md),
            StreamBuilder<List<TransferModel>>(
              stream: firestore.streamRecentTransfers(limit: 6),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Padding(
                    padding: EdgeInsets.all(AppSizes.xl),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }

                final transfers = snapshot.data ?? [];
                if (transfers.isEmpty) {
                  return Container(
                    padding: const EdgeInsets.all(AppSizes.xl),
                    alignment: Alignment.center,
                    child: const Text(
                      'No ownership transfers recorded yet.',
                      style: TextStyle(color: AppColors.textMuted),
                    ),
                  );
                }

                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    columns: const [
                      DataColumn(label: Text('Product Name')),
                      DataColumn(label: Text('Serial / IMEI')),
                      DataColumn(label: Text('From Owner')),
                      DataColumn(label: Text('To Recipient')),
                      DataColumn(label: Text('Status')),
                      DataColumn(label: Text('Created At')),
                    ],
                    rows: transfers.map((t) {
                      Color statusBg;
                      Color statusColor;
                      if (t.isApproved) {
                        statusBg = AppColors.approvedBg;
                        statusColor = AppColors.approvedText;
                      } else if (t.isPending) {
                        statusBg = AppColors.pendingBg;
                        statusColor = AppColors.pendingText;
                      } else {
                        statusBg = AppColors.rejectedBg;
                        statusColor = AppColors.rejectedText;
                      }

                      return DataRow(
                        cells: [
                          DataCell(Text(t.productName,
                              style: const TextStyle(fontWeight: FontWeight.w600))),
                          DataCell(Text(t.serialNumber)),
                          DataCell(Text(t.fromUserName)),
                          DataCell(Text(t.toUserName)),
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
                                t.status,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: statusColor,
                                ),
                              ),
                            ),
                          ),
                          DataCell(Text(_formatTimestamp(t.createdAt))),
                        ],
                      );
                    }).toList(),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPendingVerificationsCard(BuildContext context, FirestoreService firestore) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    Icon(Icons.pending_actions,
                        color: AppColors.warning, size: 20),
                    SizedBox(width: AppSizes.sm),
                    Text(
                      AppStrings.recentRequestsTitle,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
                TextButton.icon(
                  onPressed: () => onItemSelected(NavItem.verification),
                  icon: const Icon(Icons.arrow_forward, size: 16),
                  label: const Text('Review All'),
                ),
              ],
            ),
            const SizedBox(height: AppSizes.md),
            StreamBuilder<List<ProductModel>>(
              stream: firestore.streamPendingProducts(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Padding(
                    padding: EdgeInsets.all(AppSizes.xl),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }

                final products = snapshot.data ?? [];
                if (products.isEmpty) {
                  return Container(
                    padding: const EdgeInsets.all(AppSizes.xl),
                    alignment: Alignment.center,
                    child: const Text(
                      'No pending products waiting for verification.',
                      style: TextStyle(color: AppColors.textMuted),
                    ),
                  );
                }

                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    columns: const [
                      DataColumn(label: Text('Preview')),
                      DataColumn(label: Text('Product Name')),
                      DataColumn(label: Text('Brand / Model')),
                      DataColumn(label: Text('Serial / IMEI')),
                      DataColumn(label: Text('Registered Owner')),
                      DataColumn(label: Text('Status')),
                      DataColumn(label: Text('Action')),
                    ],
                    rows: products.take(5).map((p) {
                      return DataRow(
                        cells: [
                          DataCell(
                            Container(
                              width: 34,
                              height: 34,
                              clipBehavior: Clip.antiAlias,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(6),
                                color: AppColors.background,
                              ),
                              child: Base64ImageWidget(
                                base64String: p.imageBase64,
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                          DataCell(Text(p.name,
                              style: const TextStyle(fontWeight: FontWeight.w600))),
                          DataCell(Text('${p.brand} ${p.model}')),
                          DataCell(Text(p.serialNumber)),
                          DataCell(Text(p.owner)),
                          DataCell(
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSizes.sm,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.pendingBg,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Text(
                                'Pending',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.pendingText,
                                ),
                              ),
                            ),
                          ),
                          DataCell(
                            ElevatedButton(
                              onPressed: () =>
                                  onItemSelected(NavItem.verification),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSizes.md,
                                  vertical: AppSizes.xs,
                                ),
                              ),
                              child: const Text('Review'),
                            ),
                          ),
                        ],
                      );
                    }).toList(),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Metric Stat Card
class _StatCard extends StatelessWidget {
  final IconData icon;
  final Color iconBgColor;
  final String value;
  final String label;
  final VoidCallback? onTap;

  const _StatCard({
    required this.icon,
    required this.iconBgColor,
    required this.value,
    required this.label,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        child: Padding(
          padding: const EdgeInsets.all(AppSizes.md),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: iconBgColor,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(height: AppSizes.xs),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
