import 'package:app_learning_language/core/design_system/tokens/app_colors.dart';
import 'package:app_learning_language/core/design_system/tokens/app_spacing.dart';
import 'package:app_learning_language/core/design_system/tokens/app_typography.dart';
import 'package:app_learning_language/features/auth/presentation/validators/auth_validators.dart';
import 'package:app_learning_language/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({required this.onBack, required this.onLogin, super.key});

  final VoidCallback onBack;
  final VoidCallback onLogin;

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  final _nameFocus = FocusNode();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();
  final _confirmationFocus = FocusNode();
  bool _obscurePassword = true;
  bool _obscureConfirmation = true;
  bool _termsAccepted = false;
  bool _showConsentError = false;

  @override
  void dispose() {
    _passwordController.dispose();
    _nameFocus.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    _confirmationFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);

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
                  child: AutofillGroup(
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildHeader(strings),
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            strings.registerTitle,
                            style: Theme.of(context).textTheme.headlineMedium,
                          ),
                          const SizedBox(height: AppSpacing.xxs),
                          Text(
                            strings.registerDescription,
                            style: AppTypography.body.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          _buildNameField(context, strings),
                          const SizedBox(height: AppSpacing.sm),
                          _buildEmailField(context, strings),
                          const SizedBox(height: AppSpacing.sm),
                          _buildPasswordField(context, strings),
                          const SizedBox(height: AppSpacing.sm),
                          _buildConfirmationField(context, strings),
                          const SizedBox(height: AppSpacing.sm),
                          _buildConsent(context, strings),
                          const SizedBox(height: AppSpacing.sm),
                          ElevatedButton(
                            onPressed: () => _submit(context, strings),
                            child: Text(strings.registerSubmit),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          _buildDivider(strings),
                          const SizedBox(height: AppSpacing.sm),
                          OutlinedButton.icon(
                            onPressed: () => _showMessage(
                              context,
                              strings.registerGooglePending,
                            ),
                            icon: Icon(
                              Icons.account_circle_outlined,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                            label: Text(strings.registerGoogle),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Center(
                            child: Wrap(
                              alignment: WrapAlignment.center,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  strings.registerHasAccount,
                                  style: AppTypography.body.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                  ),
                                ),
                                TextButton(
                                  onPressed: widget.onLogin,
                                  child: Text(strings.registerLogin),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                        ],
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

  Widget _buildHeader(AppLocalizations strings) {
    return Row(
      children: [
        SizedBox(
          width: 48,
          height: 48,
          child: IconButton(
            onPressed: widget.onBack,
            tooltip: strings.registerBack,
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
            strings.registerHeader,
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

  Widget _buildNameField(BuildContext context, AppLocalizations strings) {
    return _labeledField(
      label: strings.registerNameLabel,
      child: TextFormField(
        key: const ValueKey('register-name'),
        focusNode: _nameFocus,
        autofillHints: const [AutofillHints.name],
        textInputAction: TextInputAction.next,
        textCapitalization: TextCapitalization.words,
        decoration: _decoration(
          hint: strings.registerNameHint,
          icon: Icons.person_outline,
        ),
        validator: (value) => value == null || value.trim().isEmpty
            ? strings.registerNameRequired
            : null,
        onFieldSubmitted: (_) => _emailFocus.requestFocus(),
      ),
    );
  }

  Widget _buildEmailField(BuildContext context, AppLocalizations strings) {
    return _labeledField(
      label: strings.registerEmailLabel,
      child: TextFormField(
        key: const ValueKey('register-email'),
        focusNode: _emailFocus,
        autofillHints: const [AutofillHints.email],
        keyboardType: TextInputType.emailAddress,
        textInputAction: TextInputAction.next,
        autocorrect: false,
        decoration: _decoration(
          hint: strings.registerEmailHint,
          icon: Icons.mail_outline,
        ),
        validator: (value) {
          final email = value?.trim() ?? '';
          if (email.isEmpty) return strings.registerEmailRequired;
          if (!isValidEmailAddress(email)) {
            return strings.registerEmailInvalid;
          }
          return null;
        },
        onFieldSubmitted: (_) => _passwordFocus.requestFocus(),
      ),
    );
  }

  Widget _buildPasswordField(BuildContext context, AppLocalizations strings) {
    return _labeledField(
      label: strings.registerPasswordLabel,
      child: TextFormField(
        key: const ValueKey('register-password'),
        controller: _passwordController,
        focusNode: _passwordFocus,
        autofillHints: const [AutofillHints.newPassword],
        obscureText: _obscurePassword,
        enableSuggestions: false,
        autocorrect: false,
        textInputAction: TextInputAction.next,
        decoration: _decoration(
          hint: strings.registerPasswordHint,
          icon: Icons.lock_outline,
          suffix: IconButton(
            tooltip: _obscurePassword
                ? strings.registerShowPassword
                : strings.registerHidePassword,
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
        validator: (value) => value == null || value.trim().isEmpty
            ? strings.registerPasswordRequired
            : null,
        onFieldSubmitted: (_) => _confirmationFocus.requestFocus(),
      ),
    );
  }

  Widget _buildConfirmationField(
    BuildContext context,
    AppLocalizations strings,
  ) {
    return _labeledField(
      label: strings.registerConfirmationLabel,
      child: TextFormField(
        key: const ValueKey('register-confirmation'),
        focusNode: _confirmationFocus,
        autofillHints: const [AutofillHints.newPassword],
        obscureText: _obscureConfirmation,
        enableSuggestions: false,
        autocorrect: false,
        textInputAction: TextInputAction.done,
        decoration: _decoration(
          hint: strings.registerConfirmationHint,
          icon: Icons.verified_user_outlined,
          suffix: IconButton(
            tooltip: _obscureConfirmation
                ? strings.registerShowPassword
                : strings.registerHidePassword,
            onPressed: () => setState(() {
              _obscureConfirmation = !_obscureConfirmation;
            }),
            icon: Icon(
              _obscureConfirmation
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
            ),
          ),
        ),
        validator: (value) {
          if (value == null || value.trim().isEmpty) {
            return strings.registerConfirmationRequired;
          }
          if (value != _passwordController.text) {
            return strings.registerPasswordsDoNotMatch;
          }
          return null;
        },
        onFieldSubmitted: (_) => FocusScope.of(context).unfocus(),
      ),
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

  Widget _buildConsent(BuildContext context, AppLocalizations strings) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Checkbox(
              value: _termsAccepted,
              onChanged: (value) => setState(() {
                _termsAccepted = value ?? false;
                _showConsentError = false;
              }),
            ),
            const SizedBox(width: AppSpacing.xxs),
            Expanded(
              child: Semantics(
                button: true,
                label: strings.registerPolicyLinksSemantics,
                child: InkWell(
                  onTap: () =>
                      _showMessage(context, strings.registerPoliciesPending),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.xxs,
                    ),
                    child: Text.rich(
                      TextSpan(
                        style: AppTypography.caption.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                        children: [
                          TextSpan(text: strings.registerConsentPrefix),
                          TextSpan(
                            text: strings.registerTermsLabel,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                          TextSpan(text: strings.registerConsentConnector),
                          TextSpan(
                            text: strings.registerPrivacyLabel,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                          TextSpan(text: strings.registerConsentSuffix),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        if (_showConsentError)
          Padding(
            padding: const EdgeInsets.only(left: AppSpacing.xs),
            child: Text(
              strings.registerConsentRequired,
              style: AppTypography.caption.copyWith(
                color: Theme.of(context).colorScheme.error,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildDivider(AppLocalizations strings) {
    return Row(
      children: [
        const Expanded(child: Divider()),
        Flexible(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            child: Text(
              strings.registerOrContinue,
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

  void _submit(BuildContext context, AppLocalizations strings) {
    final validFields = _formKey.currentState?.validate() ?? false;
    setState(() => _showConsentError = !_termsAccepted);
    if (!validFields || !_termsAccepted) return;
    FocusScope.of(context).unfocus();
    _showMessage(context, strings.registerSubmissionPending);
  }

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}
