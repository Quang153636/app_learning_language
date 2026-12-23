import 'dart:convert';

import 'package:app_learning_language/core/design_system/tokens/app_colors.dart';
import 'package:app_learning_language/core/design_system/tokens/app_spacing.dart';
import 'package:app_learning_language/core/design_system/tokens/app_typography.dart';
import 'package:app_learning_language/features/auth/presentation/validators/auth_validators.dart';
import 'package:app_learning_language/features/auth/domain/registration_repository.dart';
import 'package:app_learning_language/features/auth/presentation/registration_flow.dart';
import 'package:app_learning_language/features/auth/presentation/local_registration_policy.dart';
import 'package:app_learning_language/l10n/app_localizations.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({
    required this.onBack,
    required this.onLogin,
    this.localRepository,
    super.key,
  });

  final VoidCallback onBack;
  final VoidCallback onLogin;
  final RegistrationRepository? localRepository;

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmationController = TextEditingController();
  final _nameFocus = FocusNode();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();
  final _confirmationFocus = FocusNode();
  bool _obscurePassword = true;
  bool _obscureConfirmation = true;
  bool _termsAccepted = false;
  bool _privacyAcknowledged = false;
  bool _showConsentError = false;
  RegistrationFlow? _flow;

  @override
  void initState() {
    super.initState();
    if (widget.localRepository != null) {
      _flow = RegistrationFlow(widget.localRepository!);
      _flow!.addListener(_refresh);
    }
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _flow?.removeListener(_refresh);
    _flow?.dispose();
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmationController.dispose();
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
                    onDisposeAction: widget.localRepository == null
                        ? AutofillContextAction.commit
                        : AutofillContextAction.cancel,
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
                            onPressed:
                                _flow?.state.phase == RegistrationPhase.starting
                                ? null
                                : () => _submit(context, strings),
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
        controller: _nameController,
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
        controller: _emailController,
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
        validator: (value) {
          if (value == null || value.trim().isEmpty) {
            return strings.registerPasswordRequired;
          }
          if (widget.localRepository != null && !_localPasswordShape(value)) {
            return 'Mật khẩu cần 15–256 ký tự, tối đa 1024 byte và không có ký tự điều khiển.';
          }
          return null;
        },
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
        controller: _confirmationController,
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
              onChanged: (value) {
                if (widget.localRepository != null && value == true) {
                  _reviewPolicies();
                } else {
                  setState(() {
                    _termsAccepted = value ?? false;
                    _showConsentError = false;
                  });
                }
              },
            ),
            const SizedBox(width: AppSpacing.xxs),
            Expanded(
              child: Semantics(
                button: true,
                label: strings.registerPolicyLinksSemantics,
                child: InkWell(
                  key: const ValueKey('register-policy-link'),
                  onTap: widget.localRepository == null
                      ? () => _showMessage(
                          context,
                          strings.registerPoliciesPending,
                        )
                      : _reviewPolicies,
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
        if (widget.localRepository != null)
          Padding(
            padding: const EdgeInsets.only(left: AppSpacing.xs),
            child: Text(
              _privacyAcknowledged
                  ? 'Đã xác nhận đọc Thông báo quyền riêng tư local.'
                  : 'Cần đọc và xác nhận Thông báo quyền riêng tư local riêng biệt.',
              style: AppTypography.caption,
            ),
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
    final policyReady =
        _termsAccepted &&
        (widget.localRepository == null || _privacyAcknowledged);
    setState(() => _showConsentError = !policyReady);
    if (!validFields || !policyReady) return;
    FocusScope.of(context).unfocus();
    if (widget.localRepository == null) {
      _showMessage(context, strings.registerSubmissionPending);
      return;
    }
    _submitLocal();
  }

  bool _localPasswordShape(String value) {
    final points = value.runes.toList();
    return points.length >= 15 &&
        points.length <= 256 &&
        utf8.encode(value).length <= 1024 &&
        points.every((point) => point >= 32 && point != 127);
  }

  Future<void> _reviewPolicies() async {
    if (widget.localRepository == null) return;
    if (!_termsAccepted) {
      final terms = await _policyDialog(
        localTermsVersion,
        localTermsText,
        'Tôi đồng ý Điều khoản',
      );
      if (!mounted || terms != true) return;
      setState(() {
        _termsAccepted = true;
        _showConsentError = false;
      });
    }
    if (!_privacyAcknowledged) {
      final privacy = await _policyDialog(
        localPrivacyVersion,
        localPrivacyText,
        'Tôi đã đọc Thông báo',
      );
      if (!mounted || privacy != true) return;
      setState(() {
        _privacyAcknowledged = true;
        _showConsentError = false;
      });
    }
  }

  Future<bool?> _policyDialog(String version, String content, String action) {
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(version),
        content: SizedBox(
          width: 480,
          child: SingleChildScrollView(
            child: SelectableText(content, style: AppTypography.body),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(action),
          ),
        ],
      ),
    );
  }

  Future<void> _submitLocal() async {
    final flow = _flow!;
    await flow.start(
      email: _emailController.text.trim(),
      displayName: _nameController.text.trim(),
      password: _passwordController.text,
      termsVersion: localTermsVersion,
      privacyVersion: localPrivacyVersion,
      termsAccepted: _termsAccepted,
      privacyAcknowledged: _privacyAcknowledged,
    );
    _passwordController.clear();
    _confirmationController.clear();
    if (!mounted) return;
    if (flow.state.phase == RegistrationPhase.otpPending) {
      await _showOtpDialog(flow);
    } else if (flow.state.errorCode != null) {
      setState(() {
        _termsAccepted = false;
        _privacyAcknowledged = false;
      });
      _showMessage(context, _registrationError(flow.state.errorCode!));
    }
  }

  Future<void> _showOtpDialog(RegistrationFlow flow) async {
    final codeController = TextEditingController();
    final inputError = ValueNotifier<String?>(null);
    try {
      final route = DialogRoute<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AnimatedBuilder(
          animation: flow,
          builder: (_, _) {
            final phase = flow.state.phase;
            final busy =
                phase == RegistrationPhase.verifying ||
                phase == RegistrationPhase.completing;
            return AlertDialog(
              title: const Text('Xác minh email local'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Nhập mã 6 chữ số từ Mailpit local. Không gửi mã qua chat.',
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    TextField(
                      key: const ValueKey('d10-otp-input'),
                      controller: codeController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(6),
                      ],
                      obscureText: true,
                      enableSuggestions: false,
                      autocorrect: false,
                      decoration: const InputDecoration(labelText: 'Mã OTP'),
                    ),
                    ValueListenableBuilder<String?>(
                      valueListenable: inputError,
                      builder: (_, message, _) => message == null
                          ? const SizedBox.shrink()
                          : Text(
                              message,
                              style: AppTypography.caption.copyWith(
                                color: Theme.of(dialogContext)
                                    .colorScheme
                                    .error,
                              ),
                            ),
                    ),
                    if (flow.state.errorCode != null)
                      Text(
                        _registrationError(flow.state.errorCode!),
                        style: AppTypography.caption.copyWith(
                          color: Theme.of(dialogContext).colorScheme.error,
                        ),
                      ),
                    if (busy) const LinearProgressIndicator(),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: busy ? null : () => Navigator.pop(dialogContext),
                  child: const Text('Hủy'),
                ),
                TextButton(
                  onPressed: phase == RegistrationPhase.otpPending && !busy
                      ? flow.resendOtp
                      : null,
                  child: const Text('Gửi lại mã'),
                ),
                TextButton(
                  onPressed:
                      (phase == RegistrationPhase.otpPending ||
                              phase == RegistrationPhase.verified) &&
                          !busy
                      ? () async {
                          if (phase == RegistrationPhase.otpPending) {
                            if (!RegExp(r'^\d{6}$')
                                .hasMatch(codeController.text)) {
                              inputError.value = 'Nhập đủ 6 chữ số.';
                              return;
                            }
                            inputError.value = null;
                            await flow.verifyOtp(codeController.text);
                            codeController.clear();
                          }
                          if (flow.state.phase == RegistrationPhase.verified) {
                            await flow.complete(
                              termsVersion: localTermsVersion,
                              privacyVersion: localPrivacyVersion,
                              termsAccepted: _termsAccepted,
                              privacyAcknowledged: _privacyAcknowledged,
                            );
                          }
                          if (dialogContext.mounted &&
                              flow.state.phase == RegistrationPhase.complete) {
                            Navigator.pop(dialogContext);
                          }
                        }
                      : null,
                  child: Text(
                    phase == RegistrationPhase.verified
                        ? 'Hoàn tất đăng ký'
                        : 'Xác minh và hoàn tất',
                  ),
                ),
              ],
            );
          },
        ),
      );
      await Navigator.of(context).push(route);
      // The push future resolves on pop, while the exit animation can still
      // build the dialog. Keep its controllers alive through route disposal.
      await route.completed;
    } finally {
      codeController.dispose();
      inputError.dispose();
    }
    if (!mounted) return;
    if (flow.state.phase == RegistrationPhase.complete) {
      widget.onLogin();
    } else {
      flow.cancel();
      setState(() {
        _termsAccepted = false;
        _privacyAcknowledged = false;
      });
    }
  }

  String _registrationError(String code) => switch (code) {
    'POLICY_REQUIRED' => 'Cần xác nhận Điều khoản và Thông báo riêng biệt.',
    'POLICY_CHANGED' || 'POLICY_CHANGED_LOCAL' => 'Chính sách đã thay đổi. Dừng đăng ký và đọc bản hiện hành trước khi bắt đầu lại.',
    'PASSWORD_POLICY' =>
      'Mật khẩu không đạt chính sách hoặc đã xuất hiện trong dữ liệu lộ.',
    'DEPENDENCY_UNAVAILABLE' =>
      'HIBP hoặc Mailpit không khả dụng. Đăng ký đã dừng.',
    'OTP_INVALID_OR_EXPIRED' =>
      'Mã OTP sai hoặc hết hạn. Kiểm tra Mailpit hoặc gửi lại mã.',
    'RATE_LIMITED' => 'Đã quá giới hạn. Chờ theo thông báo của Backend.',
    'VALIDATION' =>
      'Thông tin đăng ký không hợp lệ hoặc email đã được sử dụng.',
    'timeout' || 'network' || 'serverError' => 'Kết quả chưa rõ. Không tự gửi lại; vui lòng kiểm tra trạng thái trước khi bắt đầu mới.',
    _ => 'Không thể hoàn tất đăng ký local. Vui lòng kiểm tra Backend.',
  };

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}
