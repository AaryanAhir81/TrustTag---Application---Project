import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:trusttag_admin/models/notification_model.dart';
import 'package:trusttag_admin/resource/resource.dart';
import 'package:trusttag_admin/services/firestore_service.dart';
import 'package:trusttag_admin/widgets/broadcast_alert_dialog.dart';
import 'package:trusttag_admin/widgets/header_widget.dart';
import 'package:trusttag_admin/widgets/sidebar_widget.dart';

class NotificationsScreen extends StatefulWidget {
  final ValueChanged<NavItem> onItemSelected;
  final VoidCallback? onNotificationTap;

  const NotificationsScreen({
    super.key,
    required this.onItemSelected,
    this.onNotificationTap,
  });

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedType = 'All';

  final List<String> _types = [
    'All',
    'system_alert',
    'transfer_request',
    'transfer_approved',
    'transfer_rejected',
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

  void _openBroadcastDialog() {
    showDialog(
      context: context,
      builder: (context) => const BroadcastAlertDialog(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final firestore = FirestoreService();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Row(
        children: [
          SidebarWidget(
            activeItem: NavItem.notifications,
            onItemSelected: widget.onItemSelected,
          ),

          Expanded(
            child: Column(
              children: [
                HeaderWidget(
                  title: 'System Alerts & Broadcast Notifications',
                  subtitle: 'Broadcast platform notices and inspect system-wide alert history',
                  onNotificationTap: widget.onNotificationTap,
                ),

                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(AppSizes.xl),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Top Action & Filter Card
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(AppSizes.lg),
                            child: Column(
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
                                          hintText: 'Search alerts by title, description, or recipient...',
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
                                    const SizedBox(width: AppSizes.md),
                                    ElevatedButton.icon(
                                      onPressed: _openBroadcastDialog,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppColors.primary,
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: AppSizes.lg,
                                          vertical: AppSizes.md + 2,
                                        ),
                                      ),
                                      icon: const Icon(Icons.campaign, size: 18),
                                      label: const Text('New Broadcast Alert'),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: AppSizes.md),
                                Row(
                                  children: [
                                    const Text(
                                      'Filter by Type: ',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                      ),
                                    ),
                                    const SizedBox(width: AppSizes.xs),
                                    ..._types.map((type) {
                                      final isSelected = _selectedType == type;
                                      return Padding(
                                        padding: const EdgeInsets.only(right: 6),
                                        child: ChoiceChip(
                                          label: Text(type == 'All'
                                              ? 'All Types'
                                              : type.replaceAll('_', ' ').toUpperCase()),
                                          selected: isSelected,
                                          onSelected: (_) {
                                            setState(() => _selectedType = type);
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

                        // Notifications Stream Card
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(AppSizes.lg),
                            child: StreamBuilder<List<NotificationModel>>(
                              stream: firestore.streamNotifications(),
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
                                      'Error loading notifications: ${snapshot.error}',
                                      style: const TextStyle(color: AppColors.error),
                                    ),
                                  );
                                }

                                final allNotifs = snapshot.data ?? [];
                                final filtered = allNotifs.where((n) {
                                  if (_selectedType != 'All' && n.type != _selectedType) {
                                    return false;
                                  }

                                  if (_searchQuery.isNotEmpty) {
                                    final matchesTitle = n.title.toLowerCase().contains(_searchQuery);
                                    final matchesDesc = n.description.toLowerCase().contains(_searchQuery);
                                    final matchesEmail = n.userEmail.toLowerCase().contains(_searchQuery);
                                    final matchesUid = n.userId.toLowerCase().contains(_searchQuery);
                                    if (!matchesTitle && !matchesDesc && !matchesEmail && !matchesUid) {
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
                                        const Icon(Icons.notifications_off_outlined,
                                            size: 48, color: AppColors.textMuted),
                                        const SizedBox(height: AppSizes.md),
                                        Text(
                                          allNotifs.isEmpty
                                              ? 'No system alerts or notifications found.'
                                              : 'No notifications match the current search or filter.',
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
                                      'Showing ${filtered.length} Alerts & Notifications',
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: AppSizes.md),
                                    ListView.separated(
                                      shrinkWrap: true,
                                      physics: const NeverScrollableScrollPhysics(),
                                      itemCount: filtered.length,
                                      separatorBuilder: (_, _) =>
                                          const Divider(height: 1, color: AppColors.border),
                                      itemBuilder: (context, index) {
                                        final item = filtered[index];
                                        return _buildNotificationTile(item, firestore);
                                      },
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

  Widget _buildNotificationTile(NotificationModel item, FirestoreService firestore) {
    IconData icon;
    Color iconColor;
    Color iconBg;

    switch (item.type) {
      case 'system_alert':
        icon = Icons.campaign_rounded;
        iconColor = AppColors.primary;
        iconBg = AppColors.primaryLight;
        break;
      case 'transfer_approved':
        icon = Icons.check_circle_outline;
        iconColor = AppColors.success;
        iconBg = AppColors.approvedBannerBg;
        break;
      case 'transfer_rejected':
        icon = Icons.cancel_outlined;
        iconColor = AppColors.error;
        iconBg = AppColors.rejectedBannerBg;
        break;
      case 'transfer_request':
        icon = Icons.swap_horiz;
        iconColor = AppColors.warning;
        iconBg = AppColors.pendingBg;
        break;
      default:
        icon = Icons.notifications_outlined;
        iconColor = AppColors.textSecondary;
        iconBg = AppColors.background;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSizes.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: iconBg,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(width: AppSizes.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      item.title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: item.isUnread ? FontWeight.bold : FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(width: AppSizes.sm),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Text(
                        item.type.replaceAll('_', ' '),
                        style: const TextStyle(fontSize: 10, color: AppColors.textMuted),
                      ),
                    ),
                    if (item.isUnread) ...[
                      const SizedBox(width: AppSizes.xs),
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  item.description,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Recipient: ${item.userEmail.isNotEmpty ? item.userEmail : (item.userId == 'all' ? 'All Users (Broadcast)' : 'UID: ${item.userId}')} • ${_formatTimestamp(item.createdAt)}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          if (item.isUnread)
            IconButton(
              icon: const Icon(Icons.mark_email_read_outlined, size: 18),
              tooltip: 'Mark as read',
              color: AppColors.textMuted,
              onPressed: () => firestore.markNotificationAsRead(item.id),
            ),
        ],
      ),
    );
  }
}
