import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:trusttag_application/features/auth/services/auth_service.dart';
import 'package:trusttag_application/resource/resource.dart';
import 'package:trusttag_application/features/auth/presentation/login_screen.dart';
import 'package:trusttag_application/features/auth/presentation/edit_profile_screen.dart';
import 'package:trusttag_application/features/auth/presentation/settings_screen.dart';
import 'package:trusttag_application/features/services/presentation/help_support_screen.dart';
import 'package:trusttag_application/features/services/presentation/alerts_screen.dart';

class ProfileScreen extends StatelessWidget {
  final Function(int)? onTabChange;

  const ProfileScreen({super.key, this.onTabChange});

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Profile',
          style: TextStyle(color: isDark ? Colors.white : Colors.black, fontWeight: FontWeight.bold, fontSize: 24),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.settings_outlined, color: isDark ? Colors.white : Colors.black),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SettingsScreen()),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppLayout.screenPadding),
        child: Column(
          children: [
            StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              stream: AuthService().getUserProfileStream(),
              builder: (context, snapshot) {
                final data = snapshot.data?.data();
                final String? photoBase64 = data?['photoBase64'] as String?;
                final name = (data != null && (data['name'] as String?)?.isNotEmpty == true)
                    ? data['name'] as String
                    : (FirebaseAuth.instance.currentUser?.displayName?.isNotEmpty == true
                        ? FirebaseAuth.instance.currentUser!.displayName!
                        : (FirebaseAuth.instance.currentUser?.email ?? 'TrustTag User'));
                final email = (data != null && (data['email'] as String?)?.isNotEmpty == true)
                    ? data['email'] as String
                    : (FirebaseAuth.instance.currentUser?.email ?? '');

                return Column(
                  children: [
                    Center(
                      child: Stack(
                        children: [
                          Container(
                            width: 110,
                            height: 110,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: isDark ? Colors.white10 : Colors.white, width: 4),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.1),
                                  blurRadius: 12,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: ClipOval(
                              child: (photoBase64 != null && photoBase64.isNotEmpty)
                                  ? Image.memory(
                                      base64Decode(photoBase64),
                                      fit: BoxFit.cover,
                                      errorBuilder: (context, error, stackTrace) => Container(
                                        color: isDark ? Colors.white10 : Colors.blue.shade50,
                                        child: Icon(Icons.person_outline, size: 60, color: isDark ? Colors.white70 : Colors.blue),
                                      ),
                                    )
                                  : Container(
                                      color: isDark ? const Color(0xFF2C2C2C) : Colors.blue.shade50,
                                      child: Icon(
                                        Icons.person_outline,
                                        size: 60,
                                        color: isDark ? Colors.white54 : Colors.blue.shade300,
                                      ),
                                    ),
                            ),
                          ),
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: GestureDetector(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (context) => const EditProfileScreen()),
                                );
                              },
                              child: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: const BoxDecoration(
                                  color: AppColors.accentBlue,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.edit, color: Colors.white, size: 16),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      name,
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black),
                    ),
                    if (email.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        email,
                        style: TextStyle(
                          fontSize: 14,
                          color: isDark ? Colors.white60 : Colors.black54,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ],
                );
              },
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.green.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Icon(Icons.verified, color: Colors.green, size: 14),
                  SizedBox(width: 4),
                  Text(
                    'ID Verified',
                    style: TextStyle(color: Colors.green, fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Account Sections
            _buildSectionHeader('PREFERENCES'),
            _buildActionItem(
              context,
              Icons.person_outline, 
              'Personal Details',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const EditProfileScreen()),
                );
              },
            ),
            _buildActionItem(
              context,
              Icons.notifications_none_outlined, 
              'Notifications',
              onTap: () {
                if (onTabChange != null) {
                  onTabChange!(3); // Switch to Alerts / Notifications tab (index 3)
                } else {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const AlertsScreen(isTab: false)),
                  );
                }
              },
            ),
            _buildActionItem(
              context,
              Icons.help_outline, 
              'Help & Support',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const HelpSupportScreen()),
                );
              },
            ),
            
            const SizedBox(height: 20),
            _buildActionItem(
              context,
              Icons.logout, 
              'Logout', 
              color: Colors.red, 
              isLast: true,
              onTap: () async {
                await AuthService().signOut();
                if (!context.mounted) return;
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (context) => const LoginScreen()),
                  (route) => false,
                );
              },
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 12),
        child: Text(
          title,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey, letterSpacing: 1.1),
        ),
      ),
    );
  }

  Widget _buildActionItem(BuildContext context, IconData icon, String title, {String? sub, Widget? trailing, Color? color, bool isLast = false, VoidCallback? onTap}) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final defaultTitleColor = isDark ? Colors.white : Colors.black87;
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(AppLayout.cardRadius - 4),
        border: Border.all(color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.05)),
      ),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color == Colors.red ? Colors.red.withValues(alpha: 0.1) : (isDark ? Colors.white.withValues(alpha: 0.05) : Colors.blue.withValues(alpha: 0.05)),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color ?? (isDark ? Colors.white70 : Colors.blue), size: 20),
        ),
        title: Text(title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: color ?? defaultTitleColor)),
        subtitle: sub != null ? Text(sub, style: const TextStyle(fontSize: 12, color: Colors.orange, fontWeight: FontWeight.w500)) : null,
        trailing: trailing ?? const Icon(Icons.chevron_right, color: Colors.grey, size: 20),
        onTap: onTap,
      ),
    );
  }
}
