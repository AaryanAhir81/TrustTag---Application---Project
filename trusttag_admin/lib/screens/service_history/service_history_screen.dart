import 'package:flutter/material.dart';
import 'package:trusttag_admin/models/product_model.dart';
import 'package:trusttag_admin/models/service_history_model.dart';
import 'package:trusttag_admin/resource/resource.dart';
import 'package:trusttag_admin/services/firestore_service.dart';
import 'package:trusttag_admin/widgets/header_widget.dart';
import 'package:trusttag_admin/widgets/sidebar_widget.dart';

class ServiceHistoryScreen extends StatefulWidget {
  final ValueChanged<NavItem> onItemSelected;
  final VoidCallback? onNotificationTap;

  const ServiceHistoryScreen({
    super.key,
    required this.onItemSelected,
    this.onNotificationTap,
  });

  @override
  State<ServiceHistoryScreen> createState() => _ServiceHistoryScreenState();
}

class _ServiceHistoryScreenState extends State<ServiceHistoryScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  ServiceStatus? _selectedStatusFilter;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<ServiceHistoryModel> _filterServices(List<ServiceHistoryModel> all) {
    return all.where((service) {
      final matchesSearch = _searchQuery.isEmpty ||
          service.productName
              .toLowerCase()
              .contains(_searchQuery.toLowerCase()) ||
          service.serialNumber
              .toLowerCase()
              .contains(_searchQuery.toLowerCase()) ||
          service.serviceCenter
              .toLowerCase()
              .contains(_searchQuery.toLowerCase()) ||
          service.serviceType
              .toLowerCase()
              .contains(_searchQuery.toLowerCase());

      final matchesFilter = _selectedStatusFilter == null ||
          service.status == _selectedStatusFilter;

      return matchesSearch && matchesFilter;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Row(
        children: [
          // Left Sidebar Navigation
          SidebarWidget(
            activeItem: NavItem.serviceHistory,
            onItemSelected: widget.onItemSelected,
          ),

          // Main Content Area
          Expanded(
            child: Column(
              children: [
                // Top Header Bar
                HeaderWidget(
                  title: 'Service History',
                  subtitle:
                      'Live maintenance records and service logs across products',
                  onNotificationTap: widget.onNotificationTap,
                ),

                // Main Body with Live Firestore Stream
                Expanded(
                  child: StreamBuilder<List<ServiceHistoryModel>>(
                    stream: _firestoreService.streamAllServiceRecords(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(
                          child: CircularProgressIndicator(
                            color: AppColors.primary,
                          ),
                        );
                      }

                      if (snapshot.hasError) {
                        return Center(
                          child: Text(
                            'Error loading service history: ${snapshot.error}',
                            style: const TextStyle(color: AppColors.error),
                          ),
                        );
                      }

                      final allServices = snapshot.data ?? [];
                      final filteredServices = _filterServices(allServices);

                      final totalCount = allServices.length;
                      final completedCount = allServices
                          .where((s) => s.status == ServiceStatus.completed)
                          .length;
                      final inProgressCount = allServices
                          .where((s) => s.status == ServiceStatus.inProgress)
                          .length;
                      final pendingCount = allServices
                          .where((s) => s.status == ServiceStatus.pending)
                          .length;

                      return SingleChildScrollView(
                        padding: const EdgeInsets.all(AppSizes.xl),
                        child: Column(
                          children: [
                            // Search Bar, Filter Button, and Add Record Button
                            Row(
                              children: [
                                Expanded(
                                  child: SizedBox(
                                    height: 44,
                                    child: TextField(
                                      controller: _searchController,
                                      onChanged: (val) {
                                        setState(() {
                                          _searchQuery = val.trim();
                                        });
                                      },
                                      style: AppStyles.body,
                                      decoration: InputDecoration(
                                        hintText:
                                            'Search by product, serial, service center, or type...',
                                        hintStyle: const TextStyle(
                                          fontSize: 13,
                                          color: AppColors.textMuted,
                                        ),
                                        prefixIcon: const Icon(
                                          Icons.search,
                                          size: 20,
                                          color: AppColors.textMuted,
                                        ),
                                        suffixIcon: _searchQuery.isNotEmpty
                                            ? IconButton(
                                                icon: const Icon(Icons.clear,
                                                    size: 18),
                                                onPressed: () {
                                                  _searchController.clear();
                                                  setState(() {
                                                    _searchQuery = '';
                                                  });
                                                },
                                              )
                                            : null,
                                        filled: true,
                                        fillColor: AppColors.surface,
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                          horizontal: AppSizes.md,
                                        ),
                                        enabledBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                              AppSizes.radiusXl),
                                          borderSide: const BorderSide(
                                              color: AppColors.border),
                                        ),
                                        focusedBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                              AppSizes.radiusXl),
                                          borderSide: const BorderSide(
                                            color: AppColors.primary,
                                            width: 1.5,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: AppSizes.md),

                                // Filter Menu Button
                                SizedBox(
                                  height: 44,
                                  child: OutlinedButton.icon(
                                    style: OutlinedButton.styleFrom(
                                      backgroundColor: AppColors.surface,
                                      foregroundColor: AppColors.textPrimary,
                                      side: const BorderSide(
                                          color: AppColors.border),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(
                                            AppSizes.radiusXl),
                                      ),
                                    ),
                                    icon: const Icon(
                                        Icons.filter_list_outlined,
                                        size: 18),
                                    label: Text(_selectedStatusFilter == null
                                        ? 'Filter'
                                        : _selectedStatusFilter!.label),
                                    onPressed: _showFilterMenu,
                                  ),
                                ),
                                const SizedBox(width: AppSizes.md),

                                // Log New Service Record Button
                                SizedBox(
                                  height: 44,
                                  child: ElevatedButton.icon(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.primary,
                                      foregroundColor: Colors.white,
                                      elevation: 0,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(
                                            AppSizes.radiusXl),
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: AppSizes.lg,
                                      ),
                                    ),
                                    icon: const Icon(Icons.add_circle_outline,
                                        size: 18),
                                    label: const Text(
                                      'Log Service Record',
                                      style: TextStyle(
                                          fontWeight: FontWeight.w600),
                                    ),
                                    onPressed: _showAddServiceRecordDialog,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSizes.lg),

                            // Service Records Table Container
                            Container(
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius:
                                    BorderRadius.circular(AppSizes.radiusLg),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Column(
                                children: [
                                  // Table Header Row
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: AppSizes.lg,
                                      vertical: AppSizes.md,
                                    ),
                                    decoration: const BoxDecoration(
                                      color: AppColors.background,
                                      borderRadius: BorderRadius.only(
                                        topLeft:
                                            Radius.circular(AppSizes.radiusLg),
                                        topRight:
                                            Radius.circular(AppSizes.radiusLg),
                                      ),
                                    ),
                                    child: const Row(
                                      children: [
                                        Expanded(
                                          flex: 3,
                                          child: Text(
                                            'PRODUCT & SERIAL',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ),
                                        Expanded(
                                          flex: 3,
                                          child: Text(
                                            'SERVICE CENTER',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ),
                                        Expanded(
                                          flex: 2,
                                          child: Text(
                                            'SERVICE TYPE',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ),
                                        Expanded(
                                          flex: 2,
                                          child: Text(
                                            'DATE',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ),
                                        Expanded(
                                          flex: 2,
                                          child: Text(
                                            'STATUS',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ),
                                        Expanded(
                                          flex: 4,
                                          child: Text(
                                            'ACTION',
                                            textAlign: TextAlign.end,
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Divider(
                                      height: 1, color: AppColors.border),

                                  // Table Rows List
                                  if (filteredServices.isEmpty)
                                    Padding(
                                      padding:
                                          const EdgeInsets.all(AppSizes.xxl),
                                      child: Column(
                                        children: [
                                          Icon(
                                            Icons.build_circle_outlined,
                                            size: 48,
                                            color: AppColors.textMuted
                                                .withValues(alpha: 0.5),
                                          ),
                                          const SizedBox(height: AppSizes.md),
                                          const Text(
                                            'No service records found.',
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                          const SizedBox(height: AppSizes.xs),
                                          const Text(
                                            'Log a new service record or wait for maintenance entries from device owners.',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: AppColors.textMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    )
                                  else
                                    ...filteredServices.map((service) {
                                      return Column(
                                        children: [
                                          _buildServiceRow(service),
                                          const Divider(
                                            height: 1,
                                            color: AppColors.border,
                                          ),
                                        ],
                                      );
                                    }),
                                ],
                              ),
                            ),
                            const SizedBox(height: AppSizes.xl),

                            // Bottom Metric Cards Row
                            Row(
                              children: [
                                Expanded(
                                  child: _buildMetricCard(
                                    value: '$totalCount',
                                    label: 'Total Services',
                                    color: AppColors.primary,
                                    isSelected: _selectedStatusFilter == null,
                                    onTap: () => setState(
                                        () => _selectedStatusFilter = null),
                                  ),
                                ),
                                const SizedBox(width: AppSizes.md),
                                Expanded(
                                  child: _buildMetricCard(
                                    value: '$completedCount',
                                    label: 'Completed',
                                    color: AppColors.success,
                                    isSelected: _selectedStatusFilter ==
                                        ServiceStatus.completed,
                                    onTap: () => setState(() =>
                                        _selectedStatusFilter =
                                            ServiceStatus.completed),
                                  ),
                                ),
                                const SizedBox(width: AppSizes.md),
                                Expanded(
                                  child: _buildMetricCard(
                                    value: '$inProgressCount',
                                    label: 'In Progress',
                                    color: AppColors.primary,
                                    isSelected: _selectedStatusFilter ==
                                        ServiceStatus.inProgress,
                                    onTap: () => setState(() =>
                                        _selectedStatusFilter =
                                            ServiceStatus.inProgress),
                                  ),
                                ),
                                const SizedBox(width: AppSizes.md),
                                Expanded(
                                  child: _buildMetricCard(
                                    value: '$pendingCount',
                                    label: 'Pending',
                                    color: AppColors.warning,
                                    isSelected: _selectedStatusFilter ==
                                        ServiceStatus.pending,
                                    onTap: () => setState(() =>
                                        _selectedStatusFilter =
                                            ServiceStatus.pending),
                                  ),
                                ),
                              ],
                            ),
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

  Widget _buildServiceRow(ServiceHistoryModel service) {
    Color badgeBg;
    Color badgeText;

    switch (service.status) {
      case ServiceStatus.completed:
        badgeBg = AppColors.approvedBg;
        badgeText = AppColors.approvedText;
        break;
      case ServiceStatus.inProgress:
        badgeBg = AppColors.primaryLight;
        badgeText = AppColors.primary;
        break;
      case ServiceStatus.pending:
        badgeBg = AppColors.pendingBg;
        badgeText = AppColors.pendingText;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSizes.lg,
        vertical: AppSizes.md,
      ),
      child: Row(
        children: [
          // Product Name & Serial Number
          Expanded(
            flex: 3,
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: const BoxDecoration(
                    color: AppColors.primaryLight,
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: Icon(Icons.build_outlined,
                        size: 18, color: AppColors.primary),
                  ),
                ),
                const SizedBox(width: AppSizes.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        service.productName,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        'Serial: ${service.serialNumber}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textMuted,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Service Center
          Expanded(
            flex: 3,
            child: Text(
              service.serviceCenter,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),

          // Service Type
          Expanded(
            flex: 2,
            child: Text(
              service.serviceType,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),

          // Date
          Expanded(
            flex: 2,
            child: Text(
              service.date,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),

          // Status Badge Pill
          Expanded(
            flex: 2,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSizes.md,
                  vertical: AppSizes.xs,
                ),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(AppSizes.radiusXl),
                ),
                child: Text(
                  service.status.label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: badgeText,
                  ),
                ),
              ),
            ),
          ),

          // Action Buttons Row (View | Edit | Delete)
          Expanded(
            flex: 4,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                // View Details Button
                Container(
                  width: 32,
                  height: 32,
                  decoration: const BoxDecoration(
                    color: AppColors.primaryLight,
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    tooltip: 'View Details',
                    icon: const Icon(
                      Icons.visibility_outlined,
                      size: 16,
                      color: AppColors.primary,
                    ),
                    onPressed: () => _showServiceDetailsDialog(service),
                  ),
                ),
                const SizedBox(width: AppSizes.xs),

                // Edit Button
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    border: Border.all(color: AppColors.border),
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    tooltip: 'Edit Record',
                    icon: const Icon(
                      Icons.edit_outlined,
                      size: 16,
                      color: AppColors.textSecondary,
                    ),
                    onPressed: () => _showEditServiceDialog(service),
                  ),
                ),
                const SizedBox(width: AppSizes.xs),

                // Delete Button
                Container(
                  width: 32,
                  height: 32,
                  decoration: const BoxDecoration(
                    color: Color(0xFFFEE2E2),
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    tooltip: 'Delete Record',
                    icon: const Icon(
                      Icons.delete_outline,
                      size: 16,
                      color: AppColors.error,
                    ),
                    onPressed: () => _confirmDeleteServiceDialog(service),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricCard({
    required String value,
    required String label,
    required Color color,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSizes.radiusLg),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSizes.lg,
          vertical: AppSizes.md + 2,
        ),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppSizes.radiusLg),
          border: Border.all(
            color: isSelected ? color : AppColors.border,
            width: isSelected ? 2.0 : 1.0,
          ),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isSelected ? color : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showFilterMenu() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(AppSizes.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Filter Service History',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: AppSizes.md),
              ListTile(
                title: const Text('All Services'),
                trailing: _selectedStatusFilter == null
                    ? const Icon(Icons.check, color: AppColors.primary)
                    : null,
                onTap: () {
                  setState(() => _selectedStatusFilter = null);
                  Navigator.pop(context);
                },
              ),
              ListTile(
                title: const Text('Completed'),
                trailing: _selectedStatusFilter == ServiceStatus.completed
                    ? const Icon(Icons.check, color: AppColors.primary)
                    : null,
                onTap: () {
                  setState(
                      () => _selectedStatusFilter = ServiceStatus.completed);
                  Navigator.pop(context);
                },
              ),
              ListTile(
                title: const Text('In Progress'),
                trailing: _selectedStatusFilter == ServiceStatus.inProgress
                    ? const Icon(Icons.check, color: AppColors.primary)
                    : null,
                onTap: () {
                  setState(
                      () => _selectedStatusFilter = ServiceStatus.inProgress);
                  Navigator.pop(context);
                },
              ),
              ListTile(
                title: const Text('Pending'),
                trailing: _selectedStatusFilter == ServiceStatus.pending
                    ? const Icon(Icons.check, color: AppColors.primary)
                    : null,
                onTap: () {
                  setState(
                      () => _selectedStatusFilter = ServiceStatus.pending);
                  Navigator.pop(context);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _showServiceDetailsDialog(ServiceHistoryModel service) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('${service.productName} - Service Record'),
          content: SizedBox(
            width: 440,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildDetailRow('Record ID', service.id),
                _buildDetailRow('Serial Number', service.serialNumber),
                _buildDetailRow('Service Center', service.serviceCenter),
                _buildDetailRow('Service Type', service.serviceType),
                _buildDetailRow('Date', service.date),
                _buildDetailRow('Cost / Warranty', service.cost),
                _buildDetailRow('Status', service.status.label),
                const SizedBox(height: AppSizes.md),
                const Text(
                  'Diagnostic & Service Notes:',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSizes.xs),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppSizes.sm + 4),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Text(
                    service.notes.isEmpty
                        ? 'No additional notes provided.'
                        : service.notes,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.error,
                side: const BorderSide(color: AppColors.border),
              ),
              icon: const Icon(Icons.delete_outline, size: 16),
              label: const Text('Delete'),
              onPressed: () {
                Navigator.of(context).pop();
                _confirmDeleteServiceDialog(service);
              },
            ),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                side: const BorderSide(color: AppColors.border),
              ),
              icon: const Icon(Icons.edit_outlined, size: 16),
              label: const Text('Edit'),
              onPressed: () {
                Navigator.of(context).pop();
                _showEditServiceDialog(service);
              },
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSizes.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              '$label:',
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showAddServiceRecordDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return const _AddServiceRecordDialog();
      },
    );
  }

  void _showEditServiceDialog(ServiceHistoryModel service) {
    final serviceCenterController =
        TextEditingController(text: service.serviceCenter);
    final serviceTypeController =
        TextEditingController(text: service.serviceType);
    final dateController = TextEditingController(text: service.date);
    final costController = TextEditingController(text: service.cost);
    final notesController = TextEditingController(text: service.notes);
    ServiceStatus editedStatus = service.status;
    bool isSaving = false;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text('Edit Service Record (${service.productName})'),
              content: SingleChildScrollView(
                child: SizedBox(
                  width: 440,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Device: ${service.productName} (SN: ${service.serialNumber})',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: AppSizes.md),
                      TextField(
                        controller: serviceCenterController,
                        decoration: const InputDecoration(
                          labelText: 'Service Center / Provider',
                          hintText: 'e.g. Apple Authorized Care',
                        ),
                      ),
                      const SizedBox(height: AppSizes.sm),
                      TextField(
                        controller: serviceTypeController,
                        decoration: const InputDecoration(
                          labelText: 'Service Type / Work Done',
                          hintText: 'e.g. Battery Replacement',
                        ),
                      ),
                      const SizedBox(height: AppSizes.sm),
                      TextField(
                        controller: dateController,
                        decoration: const InputDecoration(
                          labelText: 'Service Date',
                          hintText: 'YYYY-MM-DD',
                        ),
                      ),
                      const SizedBox(height: AppSizes.sm),
                      TextField(
                        controller: costController,
                        decoration: const InputDecoration(
                          labelText: 'Cost / Warranty Info',
                          hintText: 'e.g. Under Warranty or \$85.00',
                        ),
                      ),
                      const SizedBox(height: AppSizes.md),
                      DropdownButtonFormField<ServiceStatus>(
                        initialValue: editedStatus,
                        decoration:
                            const InputDecoration(labelText: 'Service Status'),
                        items: const [
                          DropdownMenuItem(
                            value: ServiceStatus.completed,
                            child: Text('Completed'),
                          ),
                          DropdownMenuItem(
                            value: ServiceStatus.inProgress,
                            child: Text('In Progress'),
                          ),
                          DropdownMenuItem(
                            value: ServiceStatus.pending,
                            child: Text('Pending'),
                          ),
                        ],
                        onChanged: (val) {
                          if (val != null) {
                            setDialogState(() {
                              editedStatus = val;
                            });
                          }
                        },
                      ),
                      const SizedBox(height: AppSizes.sm),
                      TextField(
                        controller: notesController,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Diagnostic Notes & Observations',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed:
                      isSaving ? null : () => Navigator.of(context).pop(),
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
                          if (serviceCenterController.text.trim().isEmpty ||
                              serviceTypeController.text.trim().isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                    'Please provide service center and type.'),
                                backgroundColor: AppColors.error,
                              ),
                            );
                            return;
                          }

                          setDialogState(() => isSaving = true);

                          final updated = service.copyWith(
                            serviceCenter: serviceCenterController.text.trim(),
                            serviceType: serviceTypeController.text.trim(),
                            date: dateController.text.trim(),
                            cost: costController.text.trim(),
                            status: editedStatus,
                            notes: notesController.text.trim(),
                          );

                          try {
                            await _firestoreService.updateServiceRecordInProduct(
                              productId: service.productId,
                              recordIndex: service.recordIndex,
                              updatedRecord: updated,
                            );

                            if (context.mounted) {
                              Navigator.of(context).pop();
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                      'Service record updated for ${service.productName}.'),
                                  backgroundColor: AppColors.success,
                                ),
                              );
                            }
                          } catch (e) {
                            setDialogState(() => isSaving = false);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Failed to update record: $e'),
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
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Save Changes'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _confirmDeleteServiceDialog(ServiceHistoryModel service) {
    bool isDeleting = false;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Delete Service Record?'),
              content: Text(
                'Are you sure you want to delete the service record "${service.serviceType}" for "${service.productName}" (SN: ${service.serialNumber})? This action cannot be undone.',
              ),
              actions: [
                TextButton(
                  onPressed:
                      isDeleting ? null : () => Navigator.of(context).pop(),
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
                            await _firestoreService
                                .deleteServiceRecordFromProduct(
                              productId: service.productId,
                              recordIndex: service.recordIndex,
                              recordId: service.id,
                            );

                            if (context.mounted) {
                              Navigator.of(context).pop();
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                      'Service record deleted for ${service.productName}.'),
                                  backgroundColor: AppColors.success,
                                ),
                              );
                            }
                          } catch (e) {
                            setDialogState(() => isDeleting = false);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Failed to delete record: $e'),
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
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Delete'),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

/// Dialog to select a product and log a new service history record
class _AddServiceRecordDialog extends StatefulWidget {
  const _AddServiceRecordDialog();

  @override
  State<_AddServiceRecordDialog> createState() =>
      _AddServiceRecordDialogState();
}

class _AddServiceRecordDialogState extends State<_AddServiceRecordDialog> {
  final FirestoreService _firestoreService = FirestoreService();
  final TextEditingController _serviceCenterController =
      TextEditingController(text: 'Authorized Service Care');
  final TextEditingController _serviceTypeController = TextEditingController();
  final TextEditingController _dateController = TextEditingController();
  final TextEditingController _costController =
      TextEditingController(text: 'Under Warranty');
  final TextEditingController _notesController = TextEditingController();

  String? _selectedProductId;
  ProductModel? _selectedProduct;
  ServiceStatus _status = ServiceStatus.completed;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _dateController.text = DateTime.now().toString().split(' ')[0];
  }

  @override
  void dispose() {
    _serviceCenterController.dispose();
    _serviceTypeController.dispose();
    _dateController.dispose();
    _costController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Log New Service Record'),
      content: SingleChildScrollView(
        child: SizedBox(
          width: 480,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Product Selector
              StreamBuilder<List<ProductModel>>(
                stream: _firestoreService.streamProducts(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting &&
                      !snapshot.hasData) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: AppSizes.md),
                      child: Center(
                        child: SizedBox(
                          height: 24,
                          width: 24,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                    );
                  }

                  final products = snapshot.data ?? [];
                  if (products.isEmpty) {
                    return Container(
                      padding: const EdgeInsets.all(AppSizes.sm + 2),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.info_outline,
                              size: 18, color: AppColors.warning),
                          SizedBox(width: AppSizes.sm),
                          Expanded(
                            child: Text(
                              'No products registered yet. Register products first before logging service history.',
                              style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary),
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  final bool isValidSelection =
                      products.any((p) => p.id == _selectedProductId);
                  final String? currentDropdownValue =
                      isValidSelection ? _selectedProductId : null;

                  return DropdownButtonFormField<String>(
                    initialValue: currentDropdownValue,
                    decoration: const InputDecoration(
                      labelText: 'Select Product Device *',
                    ),
                    hint: const Text('Choose a device...'),
                    items: products.map((prod) {
                      return DropdownMenuItem<String>(
                        value: prod.id,
                        child: Text(
                          '${prod.name} (SN: ${prod.serialNumber})',
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setState(() {
                          _selectedProductId = val;
                          _selectedProduct =
                              products.firstWhere((p) => p.id == val);
                        });
                      }
                    },
                  );
                },
              ),
              const SizedBox(height: AppSizes.md),

              // Service Type / Title
              TextField(
                controller: _serviceTypeController,
                decoration: const InputDecoration(
                  labelText: 'Service Type / Work Performed *',
                  hintText: 'e.g. Battery Replacement, Screen Calibration',
                ),
              ),
              const SizedBox(height: AppSizes.sm),

              // Service Center
              TextField(
                controller: _serviceCenterController,
                decoration: const InputDecoration(
                  labelText: 'Service Center / Provider *',
                  hintText: 'e.g. Apple Authorized Care, Samsung Hub',
                ),
              ),
              const SizedBox(height: AppSizes.sm),

              // Date & Cost Row
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _dateController,
                      decoration: const InputDecoration(
                        labelText: 'Service Date',
                        hintText: 'YYYY-MM-DD',
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSizes.md),
                  Expanded(
                    child: TextField(
                      controller: _costController,
                      decoration: const InputDecoration(
                        labelText: 'Cost / Warranty Info',
                        hintText: 'e.g. Under Warranty or \$85',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSizes.md),

              // Status Dropdown
              DropdownButtonFormField<ServiceStatus>(
                initialValue: _status,
                decoration: const InputDecoration(
                  labelText: 'Current Service Status',
                ),
                items: const [
                  DropdownMenuItem(
                    value: ServiceStatus.completed,
                    child: Text('Completed'),
                  ),
                  DropdownMenuItem(
                    value: ServiceStatus.inProgress,
                    child: Text('In Progress'),
                  ),
                  DropdownMenuItem(
                    value: ServiceStatus.pending,
                    child: Text('Pending'),
                  ),
                ],
                onChanged: (val) {
                  if (val != null) {
                    setState(() {
                      _status = val;
                    });
                  }
                },
              ),
              const SizedBox(height: AppSizes.sm),

              // Notes
              TextField(
                controller: _notesController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Diagnostic Notes & Work Summary',
                  hintText: 'Optional notes on parts replaced, diagnostics...',
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
          ),
          onPressed: _isSaving ? null : _saveRecord,
          child: _isSaving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('Log Record'),
        ),
      ],
    );
  }

  Future<void> _saveRecord() async {
    final prod = _selectedProduct;
    if (prod == null || prod.id.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a product first.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    if (_serviceTypeController.text.trim().isEmpty ||
        _serviceCenterController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter service type and service center.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    final record = ServiceHistoryModel(
      id: 'SR-${DateTime.now().millisecondsSinceEpoch}',
      productId: prod.id,
      productName: prod.name,
      serialNumber: prod.serialNumber,
      serviceCenter: _serviceCenterController.text.trim(),
      serviceType: _serviceTypeController.text.trim(),
      date: _dateController.text.trim().isNotEmpty
          ? _dateController.text.trim()
          : DateTime.now().toString().split(' ')[0],
      cost: _costController.text.trim().isNotEmpty
          ? _costController.text.trim()
          : 'Under Warranty',
      status: _status,
      notes: _notesController.text.trim(),
    );

    try {
      await _firestoreService.addServiceRecordToProduct(
        productId: prod.id,
        record: record,
        ownerId: prod.ownerId,
      );

      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                'Service record successfully logged for "${prod.name}"!'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving service record: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }
}
