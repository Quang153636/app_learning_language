import 'package:app_learning_language/core/design_system/tokens/app_colors.dart';
import 'package:app_learning_language/core/design_system/tokens/app_spacing.dart';
import 'package:app_learning_language/core/design_system/tokens/app_typography.dart';
import 'package:app_learning_language/features/auth/presentation/validators/auth_validators.dart';
import 'package:app_learning_language/features/auth/presentation/auth_session_controller.dart';
import 'package:app_learning_language/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({
    required this.onBack,
    required this.onRegister,
    this.onVerified,
    super.key,
  });

  final VoidCallback onBack;
  final VoidCallback onRegister;
  final VoidCallback? onVerified;

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();
  bool _obscurePassword = true;
  bool _rememberMe = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final authPhase = ref.read(localIdentityRuntimeProvider)
        ? ref.watch(authSessionControllerProvider).phase
        : null;

    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final horizontalPadding = constraints.maxWidth >= 600
                ? AppSpacing.pageWide
                : AppSpacing.pageCompact;
            return SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.symmetric(
                horizontal: horizontalPadding,
                vertical: AppSpacing.xs,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight - AppSpacing.sm,
                    ),
                    child: IntrinsicHeight(
                      child: AutofillGroup(
                        onDisposeAction: ref.read(localIdentityRuntimeProvider)
                            ? AutofillContextAction.cancel
                            : AutofillContextAction.commit,
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _LoginHeader(
                                strings: strings,
                                onBack: widget.onBack,
                              ),
                              const SizedBox(height: AppSpacing.md),
                              Text(
                                strings.loginTitle,
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              const SizedBox(height: AppSpacing.xxs),
                              Text(
                                strings.loginDescription,
                                style: AppTypography.caption.copyWith(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                              ),
                              if (authPhase == AuthPhase.logoutUnconfirmed) ...[
                                const SizedBox(height: AppSpacing.sm),
                                Text(
                                  strings.logoutRemoteUnconfirmed,
                                  style: AppTypography.caption.copyWith(
                                    color: Theme.of(context).colorScheme.error,
                                  ),
                                ),
                              ],
                              const SizedBox(height: AppSpacing.md),
                              _buildEmailField(strings),
                              const SizedBox(height: AppSpacing.sm),
                              _buildPasswordField(context, strings),
                              const SizedBox(height: AppSpacing.sm),
                              _buildOptionsRow(strings),
                              const SizedBox(height: AppSpacing.sm),
                              ElevatedButton(
                                onPressed: () => _submit(context, strings),
                                child: Text(strings.loginSubmit),
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              _buildDivider(strings),
                              const SizedBox(height: AppSpacing.sm),
                              OutlinedButton.icon(
                                onPressed: () => _showMessage(
                                  context,
                                  strings.loginGooglePending,
                                ),
                                icon: const Text(
                                  'G',
                                  style: TextStyle(
                                    color: Color(0xFF4285F4),
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                label: Text(strings.loginGoogle),
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              OutlinedButton.icon(
                                onPressed: () => _showMessage(
                                  context,
                                  strings.loginApplePending,
                                ),
                                icon: const Icon(Icons.phone_iphone, size: 18),
                                label: Text(strings.loginApple),
                              ),
                              const Spacer(),
                              Center(
                                child: Wrap(
                                  alignment: WrapAlignment.center,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Text(
                                      strings.loginNoAccount,
                                      style: AppTypography.caption.copyWith(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurfaceVariant,
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: widget.onRegister,
                                      child: Text(strings.loginRegister),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildEmailField(AppLocalizations strings) {
    return _labeledField(
      label: strings.loginEmailLabel,
      child: TextFormField(
        key: const ValueKey('login-email'),
        controller: _emailController,
        focusNode: _emailFocus,
        autofillHints: const [AutofillHints.email],
        keyboardType: TextInputType.emailAddress,
        textInputAction: TextInputAction.next,
        autocorrect: false,
        decoration: _decoration(
          hint: strings.loginEmailHint,
          icon: Icons.mail_outline,
        ),
        validator: (value) {
          final email = value?.trim() ?? '';
          if (email.isEmpty) return strings.loginEmailRequired;
          if (!isValidEmailAddress(email)) return strings.loginEmailInvalid;
          return null;
        },
        onFieldSubmitted: (_) => _passwordFocus.requestFocus(),
      ),
    );
  }

  Widget _buildPasswordField(BuildContext context, AppLocalizations strings) {
    return _labeledField(
      label: strings.loginPasswordLabel,
      child: TextFormField(
        key: const ValueKey('login-password'),
        controller: _passwordController,
        focusNode: _passwordFocus,
        autofillHints: const [AutofillHints.password],
        obscureText: _obscurePassword,
        enableSuggestions: false,
        autocorrect: false,
        textInputAction: TextInputAction.done,
        decoration: _decoration(
          hint: strings.loginPasswordHint,
          icon: Icons.lock_outline,
          suffix: IconButton(
            tooltip: _obscurePassword
                ? strings.loginShowPassword
                : strings.loginHidePassword,
            onPressed: () => setState(() {
              _obscurePassword = !_obscurePassword;
            }),
            icon: Icon(
              _obscurePassword
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
            ),
          ),
        ),
        validator: (value) => value == null || value.isEmpty
            ? strings.loginPasswordRequired
            : null,
        onFieldSubmitted: (_) => _submit(context, strings),
      ),
    );
  }

  Widget _buildOptionsRow(AppLocalizations strings) {
    final media = MediaQuery.of(context);
    final contentWidth =
        media.size.width -
        (media.size.width >= 600
            ? AppSpacing.pageWide * 2
            : AppSpacing.pageCompact * 2);
    final largeText = media.textScaler.scale(1) > 1.3;
    if (contentWidth < 300 || largeText) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _rememberCheckbox(),
              const SizedBox(width: AppSpacing.xxs),
              Expanded(child: _rememberLabel(strings)),
            ],
          ),
          Align(
            alignment: Alignment.centerRight,
            child: _forgotPasswordButton(strings),
          ),
        ],
      );
    }
    return Row(
      children: [
        _rememberCheckbox(),
        const SizedBox(width: AppSpacing.xxs),
        Expanded(child: _rememberLabel(strings)),
        _forgotPasswordButton(strings),
      ],
    );
  }

  Widget _rememberCheckbox() {
    return SizedBox(
      width: 48,
      height: 48,
      child: Checkbox(
        value: _rememberMe,
        onChanged: (value) => setState(() => _rememberMe = value ?? false),
        visualDensity: VisualDensity.compact,
      ),
    );
  }

  Widget _rememberLabel(AppLocalizations strings) {
    return Semantics(
      label: strings.loginRememberMe,
      child: InkWell(
        onTap: () => setState(() => _rememberMe = !_rememberMe),
        child: Text(
          strings.loginRememberMe,
          style: AppTypography.caption.copyWith(
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
      ),
    );
  }

  Widget _forgotPasswordButton(AppLocalizations strings) {
    return TextButton(
      onPressed: () =>
          _showMessage(context, strings.loginForgotPasswordPending),
      child: Text(
        strings.loginForgotPassword,
        style: AppTypography.label.copyWith(
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
    );
  }

  Widget _buildDivider(AppLocalizations strings) {
    return Row(
      children: [
        const Expanded(child: Divider()),
        Flexible(
          flex: 5,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            child: Text(
              strings.loginSocialDivider,
              textAlign: TextAlign.center,
              style: AppTypography.caption.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
        const Expanded(child: Divider()),
      ],
    );
  }

  Widget _labeledField({required String label, required Widget child}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label, style: AppTypography.label),
        const SizedBox(height: AppSpacing.xxs),
        Semantics(label: label, child: child),
      ],
    );
  }

  InputDecoration _decoration({
    required String hint,
    required IconData icon,
    Widget? suffix,
  }) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon),
      suffixIcon: suffix,
      prefixIconColor: Theme.of(context).colorScheme.onSurfaceVariant,
      suffixIconColor: Theme.of(context).colorScheme.onSurfaceVariant,
    );
  }

  Future<void> _submit(BuildContext context, AppLocalizations strings) async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    if (!ref.read(localIdentityRuntimeProvider)) {
      _showMessage(context, strings.loginSubmissionPending);
      return;
    }
    await ref
        .read(authSessionControllerProvider.notifier)
        .signIn(
          email: _emailController.text.trim(),
          password: _passwordController.text,
          rememberMe: _rememberMe,
        );
    if (!context.mounted) return;
    final result = ref.read(authSessionControllerProvider);
    if (result.phase == AuthPhase.authenticated) {
      _passwordController.clear();
      if (widget.onVerified != null) {
        widget.onVerified!();
      } else {
        _showMessage(context, strings.loginSessionVerified);
      }
    } else if (result.failure == AuthFailure.invalidCredentials) {
      _showMessage(context, strings.loginInvalidCredentials);
    } else if (result.phase == AuthPhase.unverified) {
      _showMessage(context, strings.loginSessionUnverified);
    } else {
      _showMessage(context, strings.loginLocalFailure);
    }
  }

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}

class _LoginHeader extends StatelessWidget {
  const _LoginHeader({required this.strings, required this.onBack});

  final AppLocalizations strings;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 48,
          height: 48,
          child: IconButton(
            onPressed: onBack,
            tooltip: strings.loginBack,
            icon: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.border),
              ),
              child: const Icon(Icons.arrow_back, size: 18),
            ),
          ),
        ),
        Expanded(
          child: Text(
            strings.loginHeader,
            textAlign: TextAlign.center,
            style: AppTypography.bodyStrong.copyWith(
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ),
        const SizedBox(width: 48),
      ],
    );
  }
}
