import 'package:flutter/material.dart';
import 'package:trusttag_admin/models/admin_profile_model.dart';
import 'package:trusttag_admin/models/user_model.dart';
import 'package:trusttag_admin/resource/resource.dart';
import 'package:trusttag_admin/screens/profile/admin_profile_dialog.dart';
import 'package:trusttag_admin/services/auth_service.dart';
import 'package:trusttag_admin/widgets/base64_image_widget.dart';

class HeaderWidget extends StatelessWidget {
  final String title;
  final String subtitle;
  final VoidCallback? onNotificationTap;

  const HeaderWidget({
    super.key,
    required this.title,
    required this.subtitle,
    this.onNotificationTap,
  });

  void _openAdminProfileDialog(BuildContext context, UserModel? currentAdmin) {
    final profile = AdminProfileModel(
      name: currentAdmin?.name.isNotEmpty == true
          ? currentAdmin!.name
          : 'Administrator',
      email: currentAdmin?.email.isNotEmpty == true
          ? currentAdmin!.email
          : (AuthService().currentUser?.email ?? 'admin@trusttag.app'),
      phone: currentAdmin?.phone ?? '',
      role: 'System Administrator',
      photoBase64: currentAdmin?.photoBase64,
    );

    showDialog(
      context: context,
      builder: (context) {
        return AdminProfileDialog(
          adminProfile: profile,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<UserModel?>(
      stream: AuthService().streamCurrentAdminUser(),
      initialData: AuthService().currentAdminUser,
      builder: (context, snapshot) {
        final admin = snapshot.data ?? AuthService().currentAdminUser;

        return Container(
          height: AppSizes.headerHeight,
          padding: const EdgeInsets.symmetric(horizontal: AppSizes.xl),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(
              bottom: BorderSide(color: AppColors.border, width: 1.0),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Left Page Title & Subtitle
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSizes.md),

              // Right Notification & Profile Avatar
              Row(
                children: [
                  // Notification Bell Button
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.background,
                      border: Border.all(color: AppColors.border, width: 1.0),
                    ),
                    child: IconButton(
                      padding: EdgeInsets.zero,
                      icon: const Icon(
                        Icons.notifications_none_outlined,
                        size: 20,
                        color: AppColors.textSecondary,
                      ),
                      onPressed: onNotificationTap,
                    ),
                  ),
                  const SizedBox(width: AppSizes.md),

                  // Interactive Admin Avatar Button with Name
                  InkWell(
                    onTap: () => _openAdminProfileDialog(context, admin),
                    borderRadius: BorderRadius.circular(20),
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.primaryLight,
                            border:
                                Border.all(color: AppColors.primary, width: 1.5),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: admin?.photoBase64 != null &&
                                  admin!.photoBase64!.isNotEmpty
                              ? Base64ImageWidget(
                                  base64String: admin.photoBase64,
                                  placeholderIcon: Icons.admin_panel_settings,
                                )
                              : const Center(
                                  child: Icon(
                                    Icons.admin_panel_settings,
                                    size: 20,
                                    color: AppColors.primary,
                                  ),
                                ),
                        ),
                        const SizedBox(width: AppSizes.sm),
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              admin?.name.isNotEmpty == true
                                  ? admin!.name
                                  : 'Admin',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            Text(
                              admin?.phone != null && admin!.phone!.trim().isNotEmpty
                                  ? admin.phone!
                                  : 'Administrator',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
