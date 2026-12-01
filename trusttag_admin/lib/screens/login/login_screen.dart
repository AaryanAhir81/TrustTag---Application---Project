import 'package:flutter/material.dart';
import 'package:trusttag_admin/resource/resource.dart';
import 'package:trusttag_admin/services/auth_service.dart';
import 'package:trusttag_admin/widgets/common_widgets.dart';

class LoginScreen extends StatefulWidget {
  final VoidCallback onNavigateToSignUp;
  final VoidCallback onNavigateToForgotPassword;
  final VoidCallback? onLoginSuccess;

  const LoginScreen({
    super.key,
    required this.onNavigateToSignUp,
    required this.onNavigateToForgotPassword,
    this.onLoginSuccess,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _isPasswordObscured = true;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      await AuthService().signInWithEmailAndPassword(
        email: _emailController.text,
        password: _passwordController.text,
      );

      if (mounted) {
        widget.onLoginSuccess?.call();
      }
    } catch (e) {
      if (mounted) {
        final errText = e.toString().replaceFirst('Exception: ', '');
        setState(() {
          _errorMessage = errText;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errText),
            backgroundColor: AppColors.error,
            duration: const Duration(seconds: 4),
          ),
        );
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
                      child: Form(
                        key: _formKey,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Top Icon Shield Badge
                            Container(
                              width: 52,
                              height: 52,
                              decoration: BoxDecoration(
                                color: AppColors.primaryLight,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Icon(
                                Icons.verified_user_outlined,
                                color: AppColors.primary,
                                size: 28,
                              ),
                            ),
                            const SizedBox(height: AppSizes.md),

                            // Welcome Back Title & Subtitle
                            const Text(
                              AppStrings.welcomeBack,
                              style: AppStyles.headingLarge,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: AppSizes.xs),
                            const Text(
                              AppStrings.loginSubtitle,
                              style: AppStyles.subtitle,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: AppSizes.lg),

                            // Error banner if any
                            if (_errorMessage != null) ...[
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(AppSizes.md),
                                decoration: BoxDecoration(
                                  color: AppColors.rejectedBannerBg,
                                  border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
                                  borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.error_outline, color: AppColors.error, size: 20),
                                    const SizedBox(width: AppSizes.sm),
                                    Expanded(
                                      child: Text(
                                        _errorMessage!,
                                        style: const TextStyle(
                                          color: AppColors.rejectedText,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: AppSizes.md),
                            ],

                            // Work Email Input Field
                            CustomInputField(
                              label: AppStrings.email,
                              hintText: AppStrings.emailHint,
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
                            const SizedBox(height: AppSizes.md),

                            // Password Input Field
                            CustomInputField(
                              label: AppStrings.password,
                              hintText: AppStrings.passwordHint,
                              controller: _passwordController,
                              prefixIcon: Icons.lock_outline,
                              obscureText: _isPasswordObscured,
                              topTrailingWidget: InkWell(
                                onTap: widget.onNavigateToForgotPassword,
                                child: const Text(
                                  AppStrings.forgotPassword,
                                  style: AppStyles.link,
                                ),
                              ),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _isPasswordObscured
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined,
                                  color: AppColors.textMuted,
                                  size: 18,
                                ),
                                onPressed: () {
                                  setState(() {
                                    _isPasswordObscured = !_isPasswordObscured;
                                  });
                                },
                              ),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return AppStrings.valPasswordRequired;
                                }
                                if (value.length < 6) {
                                  return AppStrings.valPasswordTooShort;
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: AppSizes.lg),

                            // Login Action Button
                            SizedBox(
                              width: double.infinity,
                              height: AppSizes.buttonHeight,
                              child: ElevatedButton(
                                onPressed: _isLoading ? null : _handleLogin,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                                  ),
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
                                        AppStrings.loginBtn,
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                              ),
                            ),
                            const SizedBox(height: AppSizes.lg),

                            // Divider with OR
                            Row(
                              children: [
                                const Expanded(
                                  child: Divider(color: AppColors.divider),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSizes.md,
                                  ),
                                  child: Text(
                                    AppStrings.or,
                                    style: AppStyles.subtitle.copyWith(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                                const Expanded(
                                  child: Divider(color: AppColors.divider),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSizes.lg),

                            // Switch to Sign Up
                            Wrap(
                              alignment: WrapAlignment.center,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                const Text(
                                  AppStrings.dontHaveAccount,
                                  style: AppStyles.subtitle,
                                ),
                                InkWell(
                                  onTap: widget.onNavigateToSignUp,
                                  child: const Text(
                                    AppStrings.signUpLink,
                                    style: AppStyles.link,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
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
}
