import 'package:flutter/material.dart';
import 'package:trusttag_admin/resource/resource.dart';
import 'package:trusttag_admin/services/auth_service.dart';
import 'package:trusttag_admin/widgets/common_widgets.dart';

class ForgotPasswordScreen extends StatefulWidget {
  final VoidCallback onNavigateToLogin;

  const ForgotPasswordScreen({
    super.key,
    required this.onNavigateToLogin,
  });

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  bool _isSubmitted = false;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _handleReset() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      await AuthService().sendPasswordReset(_emailController.text);
      if (mounted) {
        setState(() {
          _isSubmitted = true;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString().replaceFirst('Exception: ', '');
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          // Top Header Bar
          Container(
            height: 64,
            padding: const EdgeInsets.symmetric(horizontal: AppSizes.xl),
            color: AppColors.surface,
            alignment: Alignment.centerLeft,
            child: const TrustTagBrandHeader(),
          ),

          // Main Centered Content
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSizes.xl),
                child: SizedBox(
                  width: AppSizes.authCardWidth,
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSizes.xl),
                      child: _isSubmitted
                          ? _buildSuccessView()
                          : _buildResetFormView(),
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Bottom Footer
          const AuthFooterWidget(),
        ],
      ),
    );
  }

  Widget _buildResetFormView() {
    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.lock_reset_outlined,
              color: AppColors.primary,
              size: 28,
            ),
          ),
          const SizedBox(height: AppSizes.md),
          const Text(
            AppStrings.forgotPasswordTitle,
            style: AppStyles.headingLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSizes.xs),
          const Text(
            AppStrings.forgotPasswordSubtitle,
            style: AppStyles.subtitle,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSizes.lg),
          if (_errorMessage != null) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSizes.md),
              decoration: BoxDecoration(
                color: AppColors.rejectedBannerBg,
                borderRadius: BorderRadius.circular(AppSizes.radiusMd),
              ),
              child: Text(
                _errorMessage!,
                style: const TextStyle(color: AppColors.error, fontSize: 13),
              ),
            ),
            const SizedBox(height: AppSizes.md),
          ],
          CustomInputField(
            label: AppStrings.workEmail,
            hintText: AppStrings.workEmailHint,
            controller: _emailController,
            prefixIcon: Icons.email_outlined,
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return AppStrings.valEmailRequired;
              }
              if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$')
                  .hasMatch(value.trim())) {
                return AppStrings.valEmailInvalid;
              }
              return null;
            },
          ),
          const SizedBox(height: AppSizes.lg),
          SizedBox(
            width: double.infinity,
            height: AppSizes.buttonHeight,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _handleReset,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
              child: _isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : const Text(
                      AppStrings.sendResetLinkBtn,
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
            ),
          ),
          const SizedBox(height: AppSizes.lg),
          TextButton.icon(
            onPressed: widget.onNavigateToLogin,
            icon: const Icon(Icons.arrow_back, size: 16),
            label: const Text(AppStrings.backToLogin),
          ),
        ],
      ),
    );
  }

  Widget _buildSuccessView() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: AppColors.approvedBannerBg,
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(
            Icons.mark_email_read_outlined,
            color: AppColors.success,
            size: 28,
          ),
        ),
        const SizedBox(height: AppSizes.md),
        const Text(
          AppStrings.resetLinkSentTitle,
          style: AppStyles.headingLarge,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSizes.xs),
        Text(
          'We have sent a password reset link to ${_emailController.text}. Please check your inbox.',
          style: AppStyles.subtitle,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSizes.lg),
        SizedBox(
          width: double.infinity,
          height: AppSizes.buttonHeight,
          child: ElevatedButton(
            onPressed: widget.onNavigateToLogin,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            child: const Text(
              AppStrings.backToLogin,
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ],
    );
  }
}
