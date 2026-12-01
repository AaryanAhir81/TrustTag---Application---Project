import 'package:flutter/material.dart';
import 'package:trusttag_admin/models/admin_profile_model.dart';
import 'package:trusttag_admin/resource/resource.dart';
import 'package:trusttag_admin/services/auth_service.dart';
import 'package:trusttag_admin/widgets/base64_image_widget.dart';

class AdminProfileDialog extends StatefulWidget {
  final AdminProfileModel adminProfile;
  final VoidCallback? onProfileUpdated;

  const AdminProfileDialog({
    super.key,
    required this.adminProfile,
    this.onProfileUpdated,
  });

  @override
  State<AdminProfileDialog> createState() => _AdminProfileDialogState();
}

class _AdminProfileDialogState extends State<AdminProfileDialog> {
  late AdminProfileModel _profile;

  @override
  void initState() {
    super.initState();
    _profile = widget.adminProfile;
  }

  void _showEditProfileModal() {
    final nameController = TextEditingController(text: _profile.name);
    final emailController = TextEditingController(text: _profile.email);
    final phoneController = TextEditingController(text: _profile.phone);
    final photoBase64Controller =
        TextEditingController(text: _profile.photoBase64 ?? '');
    bool isSaving = false;

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              title: const Text('Edit Admin Profile'),
              content: SingleChildScrollView(
                child: SizedBox(
                  width: 420,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(
                        controller: nameController,
                        decoration: const InputDecoration(
                          labelText: 'Full Name',
                          prefixIcon: Icon(Icons.person_outline, size: 20),
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: AppSizes.md),
                      TextField(
                        controller: emailController,
                        readOnly: true,
                        decoration: const InputDecoration(
                          labelText: 'Email Address (Managed by Auth)',
                          prefixIcon: Icon(Icons.email_outlined, size: 20),
                          border: OutlineInputBorder(),
                          helperText: 'Email is linked to your Firebase login account.',
                        ),
                      ),
                      const SizedBox(height: AppSizes.md),
                      TextField(
                        controller: phoneController,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'Phone Number',
                          hintText: '+1 234 567 8900',
                          prefixIcon: Icon(Icons.phone_outlined, size: 20),
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: AppSizes.md),
                      TextField(
                        controller: photoBase64Controller,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Avatar Photo (Base64 String, Optional)',
                          hintText: 'Paste compressed base64 string here...',
                          prefixIcon: Icon(Icons.image_outlined, size: 20),
                          border: OutlineInputBorder(),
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
                          final newName = nameController.text.trim();
                          final newPhone = phoneController.text.trim();
                          final newPhoto = photoBase64Controller.text.trim();

                          if (newName.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Full name cannot be empty.'),
                                backgroundColor: AppColors.error,
                              ),
                            );
                            return;
                          }

                          setDialogState(() => isSaving = true);

                          try {
                            // Persist updates to Firestore /users/{uid} and Auth profile
                            await AuthService().updateProfile(
                              name: newName,
                              phone: newPhone,
                              photoBase64: newPhoto.isNotEmpty ? newPhoto : null,
                            );

                            setState(() {
                              _profile.name = newName;
                              _profile.phone = newPhone;
                              _profile.photoBase64 = newPhoto.isNotEmpty ? newPhoto : null;
                            });

                            widget.onProfileUpdated?.call();

                            if (ctx.mounted) {
                              Navigator.of(ctx).pop();
                            }

                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Profile updated successfully!'),
                                  backgroundColor: AppColors.success,
                                ),
                              );
                            }
                          } catch (e) {
                            setDialogState(() => isSaving = false);
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Failed to update profile: $e'),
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
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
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

  void _showChangePasswordModal() {
    final currentPasswordController = TextEditingController();
    final newPasswordController = TextEditingController();
    final confirmPasswordController = TextEditingController();
    bool isUpdating = false;

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              title: const Text('Change Password'),
              content: SingleChildScrollView(
                child: SizedBox(
                  width: 380,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(
                        controller: currentPasswordController,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'Current Password',
                          prefixIcon: Icon(Icons.lock_outline, size: 20),
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: AppSizes.md),
                      TextField(
                        controller: newPasswordController,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'New Password',
                          prefixIcon: Icon(Icons.vpn_key_outlined, size: 20),
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: AppSizes.md),
                      TextField(
                        controller: confirmPasswordController,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'Confirm New Password',
                          prefixIcon: Icon(Icons.vpn_key_outlined, size: 20),
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isUpdating ? null : () => Navigator.of(ctx).pop(),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: isUpdating
                      ? null
                      : () async {
                          final currentPass = currentPasswordController.text;
                          final newPass = newPasswordController.text;
                          final confirmPass = confirmPasswordController.text;

                          if (currentPass.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Please enter your current password.'),
                                backgroundColor: AppColors.error,
                              ),
                            );
                            return;
                          }

                          if (newPass.length < 6) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('New password must be at least 6 characters.'),
                                backgroundColor: AppColors.error,
                              ),
                            );
                            return;
                          }

                          if (newPass != confirmPass) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('New passwords do not match!'),
                                backgroundColor: AppColors.error,
                              ),
                            );
                            return;
                          }

                          setDialogState(() => isUpdating = true);

                          try {
                            await AuthService().changePassword(
                              currentPassword: currentPass,
                              newPassword: newPass,
                            );

                            if (ctx.mounted) {
                              Navigator.of(ctx).pop();
                            }

                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Password updated successfully!'),
                                  backgroundColor: AppColors.success,
                                ),
                              );
                            }
                          } catch (e) {
                            setDialogState(() => isUpdating = false);
                            if (mounted) {
                              final errText = e.toString().replaceFirst('Exception: ', '');
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(errText),
                                  backgroundColor: AppColors.error,
                                ),
                              );
                            }
                          }
                        },
                  child: isUpdating
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : const Text('Update Password'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: Container(
        width: 440,
        padding: const EdgeInsets.all(AppSizes.xl),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppSizes.radiusLg),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 20,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Top Large Avatar Icon
            Container(
              width: 80,
              height: 80,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0xFFDBEAFE),
              ),
              clipBehavior: Clip.antiAlias,
              child: _profile.photoBase64 != null && _profile.photoBase64!.isNotEmpty
                  ? Base64ImageWidget(
                      base64String: _profile.photoBase64,
                      placeholderIcon: Icons.admin_panel_settings,
                    )
                  : const Center(
                      child: Icon(
                        Icons.admin_panel_settings,
                        size: 44,
                        color: AppColors.primary,
                      ),
                    ),
            ),
            const SizedBox(height: AppSizes.md),

            // Name
            Text(
              _profile.name,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1E293B),
              ),
            ),
            const SizedBox(height: 2),

            // Role Subtitle
            Text(
              _profile.role,
              style: const TextStyle(
                fontSize: 13,
                color: Color(0xFF94A3B8),
                fontWeight: FontWeight.w400,
              ),
            ),
            const SizedBox(height: AppSizes.lg),

            // Divider Line
            const Divider(height: 1, color: AppColors.border),
            const SizedBox(height: AppSizes.lg),

            // Info Items List
            _buildInfoItem(
              icon: Icons.email_outlined,
              label: 'Email',
              value: _profile.email,
            ),
            const SizedBox(height: AppSizes.md + 2),
            _buildInfoItem(
              icon: Icons.phone_outlined,
              label: 'Phone',
              value: _profile.phone.trim().isNotEmpty
                  ? _profile.phone
                  : 'Not provided (click Edit)',
              isMutedValue: _profile.phone.trim().isEmpty,
            ),
            const SizedBox(height: AppSizes.md + 2),
            _buildInfoItem(
              icon: Icons.verified_user_outlined,
              label: 'Role',
              value: _profile.role,
            ),
            const SizedBox(height: AppSizes.xl),

            // Action Buttons Row
            Row(
              children: [
                // Edit Profile Button
                Expanded(
                  child: SizedBox(
                    height: 44,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        backgroundColor: AppColors.surface,
                        side: const BorderSide(color: AppColors.primary, width: 1.5),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                        ),
                      ),
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label: const Text(
                        'Edit Profile',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      onPressed: _showEditProfileModal,
                    ),
                  ),
                ),
                const SizedBox(width: AppSizes.md),

                // Change Password Button
                Expanded(
                  child: SizedBox(
                    height: 44,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                        ),
                      ),
                      icon: const Icon(Icons.lock_outline, size: 18),
                      label: const Text(
                        'Change Password',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      onPressed: _showChangePasswordModal,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoItem({
    required IconData icon,
    required String label,
    required String value,
    bool isMutedValue = false,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Icon(
            icon,
            size: 18,
            color: const Color(0xFF64748B),
          ),
        ),
        const SizedBox(width: AppSizes.md),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                color: Color(0xFF94A3B8),
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 1),
            Text(
              value,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isMutedValue ? FontWeight.normal : FontWeight.bold,
                color: isMutedValue
                    ? const Color(0xFF94A3B8)
                    : const Color(0xFF1E293B),
                fontStyle: isMutedValue ? FontStyle.italic : FontStyle.normal,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
