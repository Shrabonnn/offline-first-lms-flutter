import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/models/auth_models.dart';
import '../../res/app_colors.dart';
import '../../routes/routes_name.dart';
import '../../utils/app_size.dart';
import '../../viewmodel/auth_viewmodel.dart';
import '../../widgets/app_button.dart';

class LoginView extends StatefulWidget {
  const LoginView({super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  bool _hidePass = true;
  String? _errorMsg;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _onLogin() async {
    FocusScope.of(context).unfocus();
    final authVm = context.read<AuthViewModel>();
    if (authVm.loading) return;

    setState(() => _errorMsg = null);
    authVm.clearError();

    if (!(_formKey.currentState?.validate() ?? false)) return;

    final error = await authVm.loginApi(
      LoginRequest(email: _emailCtrl.text, password: _passCtrl.text),
    );
    if (!mounted) return;

    if (error != null) {
      setState(() => _errorMsg = error);
      return;
    }

    Navigator.pushNamedAndRemoveUntil(
      context,
      RoutesName.homeScreen,
          (route) => false,
    );
  }

  void _clearErrors() {
    if (_errorMsg != null) setState(() => _errorMsg = null);
    context.read<AuthViewModel>().clearError();
  }

  @override
  Widget build(BuildContext context) {
    final authVm = context.watch<AuthViewModel>();
    final isOffline = authVm.isOfflineError;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: AppSizes.authPadding,
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(AppSizes.buttonRadius),
                    ),
                    child: const Icon(
                      Icons.school_rounded,
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                ),
                const SizedBox(height: AppSizes.sectionGap),
                Text(
                  'Welcome back',
                  style: TextStyle(
                    fontSize: AppSizes.fit(context, AppSizes.display),
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSizes.smallGap),
                const Text(
                  'Sign in to continue your lessons.',
                  style: TextStyle(
                    fontSize: AppSizes.body,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSizes.sectionGap),

                TextFormField(
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  onChanged: (_) => _clearErrors(),
                  decoration: InputDecoration(
                    labelText: 'Email',
                    hintText: 'student@lms.test',
                    errorText: authVm.emailError,
                    prefixIcon: const Icon(
                      Icons.email_outlined,
                      size: AppSizes.icon,
                    ),
                  ),
                  validator: (v) {
                    final text = v?.trim() ?? '';
                    if (text.isEmpty) return 'Email is required';
                    if (!text.contains('@')) return 'Enter a valid email';
                    return null;
                  },
                ),
                const SizedBox(height: AppSizes.itemGap),

                TextFormField(
                  controller: _passCtrl,
                  obscureText: _hidePass,
                  textInputAction: TextInputAction.done,
                  onChanged: (_) => _clearErrors(),
                  onFieldSubmitted: (_) => _onLogin(),
                  decoration: InputDecoration(
                    labelText: 'Password',
                    hintText: 'Enter your password',
                    errorText: authVm.passwordError,
                    prefixIcon: const Icon(
                      Icons.lock_outline_rounded,
                      size: AppSizes.icon,
                    ),
                    suffixIcon: IconButton(
                      onPressed: () => setState(() => _hidePass = !_hidePass),
                      icon: Icon(
                        _hidePass
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        size: AppSizes.icon,
                      ),
                    ),
                  ),
                  validator: (v) {
                    if (v == null || v.length < 6) {
                      return 'Minimum 6 characters';
                    }
                    return null;
                  },
                ),

                // Error banner placed below fields, right above the Sign in button
                if (_errorMsg != null) ...[
                  const SizedBox(height: AppSizes.itemGap),
                  Container(
                    padding: const EdgeInsets.all(AppSizes.cardPadding),
                    decoration: BoxDecoration(
                      color: isOffline ? AppColors.warningBg : AppColors.errorBg,
                      borderRadius: BorderRadius.circular(AppSizes.inputRadius),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          isOffline
                              ? Icons.wifi_off_rounded
                              : Icons.error_outline_rounded,
                          size: AppSizes.icon,
                          color: isOffline ? AppColors.warning : AppColors.error,
                        ),
                        const SizedBox(width: AppSizes.smallPadding),
                        Expanded(
                          child: Text(
                            _errorMsg!,
                            style: TextStyle(
                              color: isOffline
                                  ? AppColors.warning
                                  : AppColors.error,
                              fontSize: AppSizes.label,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: AppSizes.sectionGap),

                AppButton(
                  text: 'Sign in',
                  isLoading: authVm.loading,
                  onPressed: _onLogin,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}