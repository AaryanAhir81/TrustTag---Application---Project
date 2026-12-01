import 'package:flutter/material.dart';
import 'package:trusttag_admin/models/user_model.dart';
import 'package:trusttag_admin/resource/resource.dart';
import 'package:trusttag_admin/services/firestore_service.dart';

class BroadcastAlertDialog extends StatefulWidget {
  final UserModel? targetUser;

  const BroadcastAlertDialog({super.key, this.targetUser});

  @override
  State<BroadcastAlertDialog> createState() => _BroadcastAlertDialogState();
}

class _BroadcastAlertDialogState extends State<BroadcastAlertDialog> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _messageController = TextEditingController();
  final TextEditingController _userEmailController = TextEditingController();

  bool _sendToAll = true;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    if (widget.targetUser != null) {
      _sendToAll = false;
      _userEmailController.text = widget.targetUser!.email;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _messageController.dispose();
    _userEmailController.dispose();
    super.dispose();
  }

  Future<void> _handleSend() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _isLoading = true);

    try {
      await FirestoreService().sendBroadcastAlert(
        title: _titleController.text.trim(),
        description: _messageController.text.trim(),
        specificUserId: _sendToAll ? null : (widget.targetUser?.uid),
        specificUserEmail: _sendToAll
            ? null
            : (_userEmailController.text.trim().isNotEmpty
                ? _userEmailController.text.trim().toLowerCase()
                : null),
      );

      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _sendToAll
                  ? 'System announcement broadcasted to all users.'
                  : 'Alert sent successfully to recipient.',
            ),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to send broadcast: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
      ),
      child: Container(
        width: 540,
        padding: const EdgeInsets.all(AppSizes.xl),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.campaign,
                      color: AppColors.primary,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: AppSizes.md),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Broadcast System Alert',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Issue instant alerts to ecosystem participants',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: AppColors.textMuted),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const Divider(height: AppSizes.xl, color: AppColors.border),

              // Target Audience Selector
              const Text(
                'Audience Target',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: AppSizes.xs),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment<bool>(
                      value: true,
                      label: Text('All Registered Users'),
                      icon: Icon(Icons.people_alt_outlined, size: 16),
                    ),
                    ButtonSegment<bool>(
                      value: false,
                      label: Text('Specific User'),
                      icon: Icon(Icons.person_outline, size: 16),
                    ),
                  ],
                  selected: {_sendToAll},
                  onSelectionChanged: (Set<bool> newSelection) {
                    setState(() => _sendToAll = newSelection.first);
                  },
                ),
              ),
              if (!_sendToAll) ...[
                const SizedBox(height: AppSizes.sm),
                TextFormField(
                  controller: _userEmailController,
                  decoration: InputDecoration(
                    labelText: 'User Email Address',
                    hintText: 'user@example.com',
                    prefixIcon: const Icon(Icons.email_outlined, size: 18),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppSizes.md,
                      vertical: AppSizes.sm,
                    ),
                  ),
                  validator: (val) {
                    if (!_sendToAll && (val == null || val.trim().isEmpty)) {
                      return 'Please enter user email address';
                    }
                    return null;
                  },
                ),
              ],
              const SizedBox(height: AppSizes.md),

              // Title Field
              TextFormField(
                controller: _titleController,
                decoration: InputDecoration(
                  labelText: 'Alert Headline / Title',
                  hintText: 'e.g., Scheduled Maintenance or Security Notice',
                  prefixIcon: const Icon(Icons.title, size: 18),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppSizes.md,
                    vertical: AppSizes.sm,
                  ),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Title is required';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSizes.md),

              // Message Body Field
              TextFormField(
                controller: _messageController,
                maxLines: 4,
                decoration: InputDecoration(
                  labelText: 'Message Body',
                  hintText: 'Type your announcement or system message here...',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                  ),
                  alignLabelWithHint: true,
                  contentPadding: const EdgeInsets.all(AppSizes.md),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Message body is required';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSizes.xl),

              // Actions
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed: _isLoading ? null : () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: AppSizes.md),
                  ElevatedButton.icon(
                    onPressed: _isLoading ? null : _handleSend,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSizes.lg,
                        vertical: AppSizes.md,
                      ),
                    ),
                    icon: _isLoading
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.send, size: 16),
                    label: const Text('Send Broadcast'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
