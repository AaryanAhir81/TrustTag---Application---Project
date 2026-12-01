import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:trusttag_admin/models/product_model.dart';
import 'package:trusttag_admin/models/user_model.dart';
import 'package:trusttag_admin/resource/resource.dart';
import 'package:trusttag_admin/services/firestore_service.dart';
import 'package:trusttag_admin/widgets/base64_image_widget.dart';
import 'package:trusttag_admin/widgets/broadcast_alert_dialog.dart';
import 'package:trusttag_admin/widgets/header_widget.dart';
import 'package:trusttag_admin/widgets/passport_detail_modal.dart';
import 'package:trusttag_admin/widgets/sidebar_widget.dart';

class UsersScreen extends StatefulWidget {
  final ValueChanged<NavItem> onItemSelected;
  final VoidCallback? onNotificationTap;

  const UsersScreen({
    super.key,
    required this.onItemSelected,
    this.onNotificationTap,
  });

  @override
  State<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends State<UsersScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedRoleFilter = 'All'; // 'All', 'Users', 'Admins'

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

  Future<void> _toggleUserRole(UserModel user) async {
    final newRole = user.isAdmin ? 'user' : 'admin';
    final actionName = user.isAdmin ? 'Demote to Regular User' : 'Elevate to Administrator';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(actionName),
        content: Text(
          'Are you sure you want to change ${user.name}\'s (${user.email}) '
          'role from "${user.role}" to "$newRole"? '
          '${newRole == 'admin' ? 'This user will gain full access to the Admin Portal.' : 'This user will lose administrative access.'}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: newRole == 'admin' ? AppColors.primary : AppColors.warning,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text('Confirm Role Change'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await FirestoreService().updateUserRole(user.uid, newRole);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${user.name} role updated to $newRole.'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update role: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  void _inspectUserDevices(UserModel user) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        ),
        child: Container(
          width: 720,
          constraints: const BoxConstraints(maxHeight: 650),
          padding: const EdgeInsets.all(AppSizes.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: user.photoBase64 != null && user.photoBase64!.isNotEmpty
                        ? Base64ImageWidget(
                            base64String: user.photoBase64,
                            placeholderIcon: Icons.person,
                          )
                        : const Icon(Icons.person, color: AppColors.primary),
                  ),
                  const SizedBox(width: AppSizes.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${user.name}\'s Device Passports',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          '${user.email} • UID: ${user.uid}',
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

              // Device Stream List
              Expanded(
                child: StreamBuilder<List<ProductModel>>(
                  stream: FirestoreService().streamUserDevices(user.uid),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    final devices = snapshot.data ?? [];
                    if (devices.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.devices, size: 48, color: AppColors.textMuted),
                            const SizedBox(height: AppSizes.md),
                            Text(
                              '${user.name} does not currently own any registered product passports.',
                              style: const TextStyle(color: AppColors.textMuted),
                            ),
                          ],
                        ),
                      );
                    }

                    return ListView.separated(
                      itemCount: devices.length,
                      separatorBuilder: (_, _) => const SizedBox(height: AppSizes.sm),
                      itemBuilder: (context, index) {
                        final product = devices[index];
                        return Container(
                          padding: const EdgeInsets.all(AppSizes.md),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(8),
                                  color: AppColors.background,
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: Base64ImageWidget(
                                  base64String: product.imageBase64,
                                  fit: BoxFit.cover,
                                ),
                              ),
                              const SizedBox(width: AppSizes.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      product.name,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Text(
                                      '${product.brand} ${product.model} • Serial: ${product.serialNumber}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Chip(
                                label: Text(product.status),
                                padding: EdgeInsets.zero,
                                labelStyle: const TextStyle(fontSize: 11),
                              ),
                              const SizedBox(width: AppSizes.sm),
                              OutlinedButton(
                                onPressed: () {
                                  PassportDetailModal.show(context, product);
                                },
                                child: const Text('View Dossier'),
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _sendDirectAlert(UserModel user) {
    showDialog(
      context: context,
      builder: (context) => BroadcastAlertDialog(targetUser: user),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Row(
        children: [
          SidebarWidget(
            activeItem: NavItem.users,
            onItemSelected: widget.onItemSelected,
          ),

          Expanded(
            child: Column(
              children: [
                HeaderWidget(
                  title: 'User Management & Role Assignment',
                  subtitle: 'Manage platform accounts, role permissions, and owned devices',
                  onNotificationTap: widget.onNotificationTap,
                ),

                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(AppSizes.xl),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Search & Role Filter Card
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
                                          hintText: 'Search user directory by name, email, or UID...',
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
                                      'Filter by Role: ',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                      ),
                                    ),
                                    const SizedBox(width: AppSizes.xs),
                                    ...['All', 'Users', 'Admins'].map((role) {
                                      final isSelected = _selectedRoleFilter == role;
                                      return Padding(
                                        padding: const EdgeInsets.only(right: 6),
                                        child: ChoiceChip(
                                          label: Text(role),
                                          selected: isSelected,
                                          onSelected: (_) {
                                            setState(() => _selectedRoleFilter = role);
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

                        // Users Table Card
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(AppSizes.lg),
                            child: StreamBuilder<List<UserModel>>(
                              stream: FirestoreService().streamUsers(),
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
                                      'Error loading users: ${snapshot.error}',
                                      style: const TextStyle(color: AppColors.error),
                                    ),
                                  );
                                }

                                final allUsers = snapshot.data ?? [];
                                final filtered = allUsers.where((u) {
                                  if (_selectedRoleFilter == 'Users' && u.isAdmin) {
                                    return false;
                                  }
                                  if (_selectedRoleFilter == 'Admins' && !u.isAdmin) {
                                    return false;
                                  }

                                  if (_searchQuery.isNotEmpty) {
                                    final matchesName = u.name.toLowerCase().contains(_searchQuery);
                                    final matchesEmail = u.email.toLowerCase().contains(_searchQuery);
                                    final matchesUid = u.uid.toLowerCase().contains(_searchQuery);
                                    if (!matchesName && !matchesEmail && !matchesUid) {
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
                                        const Icon(Icons.person_off_outlined,
                                            size: 48, color: AppColors.textMuted),
                                        const SizedBox(height: AppSizes.md),
                                        Text(
                                          allUsers.isEmpty
                                              ? 'No registered users in the database.'
                                              : 'No users match the current search or role filter.',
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
                                      'Showing ${filtered.length} Users',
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
                                          DataColumn(label: Text('Avatar')),
                                          DataColumn(label: Text('Name')),
                                          DataColumn(label: Text('Email Address')),
                                          DataColumn(label: Text('Phone')),
                                          DataColumn(label: Text('System Role')),
                                          DataColumn(label: Text('Registered Date')),
                                          DataColumn(label: Text('Actions')),
                                        ],
                                        rows: filtered.map((user) {
                                          return DataRow(
                                            cells: [
                                              // Avatar
                                              DataCell(
                                                Container(
                                                  width: 34,
                                                  height: 34,
                                                  clipBehavior: Clip.antiAlias,
                                                  decoration: BoxDecoration(
                                                    shape: BoxShape.circle,
                                                    color: AppColors.primaryLight,
                                                    border: Border.all(
                                                      color: user.isAdmin
                                                          ? AppColors.primary
                                                          : AppColors.border,
                                                    ),
                                                  ),
                                                  child: user.photoBase64 != null &&
                                                          user.photoBase64!.isNotEmpty
                                                      ? Base64ImageWidget(
                                                          base64String: user.photoBase64,
                                                          placeholderIcon: Icons.person,
                                                        )
                                                      : Center(
                                                          child: Text(
                                                            user.name.isNotEmpty
                                                                ? user.name[0].toUpperCase()
                                                                : '?',
                                                            style: const TextStyle(
                                                              fontWeight: FontWeight.bold,
                                                              color: AppColors.primary,
                                                            ),
                                                          ),
                                                        ),
                                                ),
                                              ),
                                              // Name
                                              DataCell(
                                                Text(
                                                  user.name,
                                                  style: const TextStyle(fontWeight: FontWeight.w600),
                                                ),
                                              ),
                                              // Email
                                              DataCell(Text(user.email)),
                                              // Phone
                                              DataCell(Text(user.phone ?? 'N/A')),
                                              // Role Badge
                                              DataCell(
                                                Container(
                                                  padding: const EdgeInsets.symmetric(
                                                    horizontal: AppSizes.sm,
                                                    vertical: 3,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: user.isAdmin
                                                        ? AppColors.approvedBg
                                                        : AppColors.background,
                                                    border: Border.all(
                                                      color: user.isAdmin
                                                          ? AppColors.success
                                                          : AppColors.border,
                                                    ),
                                                    borderRadius: BorderRadius.circular(12),
                                                  ),
                                                  child: Row(
                                                    mainAxisSize: MainAxisSize.min,
                                                    children: [
                                                      Icon(
                                                        user.isAdmin
                                                            ? Icons.admin_panel_settings
                                                            : Icons.person_outline,
                                                        size: 14,
                                                        color: user.isAdmin
                                                            ? AppColors.approvedText
                                                            : AppColors.textSecondary,
                                                      ),
                                                      const SizedBox(width: 4),
                                                      Text(
                                                        user.role.toUpperCase(),
                                                        style: TextStyle(
                                                          fontSize: 11,
                                                          fontWeight: FontWeight.bold,
                                                          color: user.isAdmin
                                                            ? AppColors.approvedText
                                                            : AppColors.textSecondary,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                              // Created Date
                                              DataCell(Text(_formatTimestamp(user.createdAt))),
                                              // Actions
                                              DataCell(
                                                Row(
                                                  mainAxisSize: MainAxisSize.min,
                                                  children: [
                                                    // Device Inspector
                                                    IconButton(
                                                      icon: const Icon(Icons.devices_other, size: 18),
                                                      tooltip: 'Inspect User Devices',
                                                      color: AppColors.primary,
                                                      onPressed: () => _inspectUserDevices(user),
                                                    ),
                                                    // Role Change
                                                    IconButton(
                                                      icon: Icon(
                                                        user.isAdmin
                                                            ? Icons.arrow_downward
                                                            : Icons.arrow_upward,
                                                        size: 18,
                                                      ),
                                                      tooltip: user.isAdmin
                                                          ? 'Demote to regular user'
                                                          : 'Elevate to administrator',
                                                      color: user.isAdmin
                                                          ? AppColors.warning
                                                          : AppColors.success,
                                                      onPressed: () => _toggleUserRole(user),
                                                    ),
                                                    // Send Alert
                                                    IconButton(
                                                      icon: const Icon(Icons.notification_add_outlined, size: 18),
                                                      tooltip: 'Send Direct Alert',
                                                      color: AppColors.accentTag,
                                                      onPressed: () => _sendDirectAlert(user),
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
