import 'package:flutter/material.dart';

import '../data/email_auth_service.dart';
import '../models/app_models.dart';
import '../state/app_controller.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _locationController = TextEditingController();
  final _userIdController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  AccountRole _role = AccountRole.recipient;
  String _bloodGroup = 'O+';
  bool _showPassword = false;
  bool _saving = false;
  bool _isCreatingProfile = false;
  String? _loginError;
  String? _verificationError;

  @override
  void initState() {
    super.initState();
    _isCreatingProfile = widget.controller.users.isEmpty;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _locationController.dispose();
    _userIdController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _createProfile() async {
    if (!_formKey.currentState!.validate()) return;
    final controller = widget.controller;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    try {
      await controller.createProfile(
        name: _nameController.text,
        phone: _phoneController.text,
        location: _locationController.text,
        bloodGroup: _bloodGroup,
        role: _role,
        email: _emailController.text,
        password: _passwordController.text,
      );
      final accountId = controller.pendingVerificationProfile?.id;
      if (accountId != null && mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text('Profile created. Your account ID is $accountId'),
            duration: const Duration(seconds: 8),
          ),
        );
      }
    } on EmailAuthException catch (error) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text(_authErrorMessage(error))),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _login() async {
    if (!_loginFormKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _loginError = null;
    });
    try {
      final success = await widget.controller.login(
        userId: _userIdController.text,
        email: _emailController.text,
        password: _passwordController.text,
      );
      if (!mounted) return;
      setState(() {
        if (!success && !widget.controller.isEmailVerificationPending) {
          _loginError = 'ID, email, or password is incorrect.';
        }
      });
    } on EmailAuthException catch (error) {
      if (mounted) setState(() => _loginError = _authErrorMessage(error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _refreshEmailVerification() async {
    setState(() {
      _saving = true;
      _verificationError = null;
    });
    try {
      final verified = await widget.controller.refreshEmailVerification();
      if (!verified && mounted) {
        setState(() {
          _verificationError =
              'Email is not verified yet. Open the link we sent, then try again.';
        });
      }
    } on EmailAuthException catch (error) {
      if (mounted) {
        setState(() => _verificationError = _authErrorMessage(error));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _resendVerificationEmail() async {
    setState(() {
      _saving = true;
      _verificationError = null;
    });
    try {
      await widget.controller.resendVerificationEmail();
      if (mounted) {
        setState(() {
          _verificationError = 'A new verification email has been sent.';
        });
      }
    } on EmailAuthException catch (error) {
      if (mounted) {
        setState(() => _verificationError = _authErrorMessage(error));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String _authErrorMessage(EmailAuthException error) => switch (error.code) {
        'email-already-in-use' => 'An account already uses this email address.',
        'invalid-email' => 'Enter a valid email address.',
        'weak-password' => 'Choose a stronger password.',
        'invalid-credential' ||
        'user-not-found' ||
        'wrong-password' =>
          'ID, email, or password is incorrect.',
        'too-many-requests' =>
          'Too many attempts. Wait a little and try again.',
        'network-request-failed' =>
          'Could not reach the verification service. Check your connection.',
        _ => 'Email authentication failed. Please try again.',
      };

  final _loginFormKey = GlobalKey<FormState>();

  @override
  Widget build(BuildContext context) {
    final profiles = widget.controller.users;
    final colorScheme = Theme.of(context).colorScheme;
    if (widget.controller.isEmailVerificationPending) {
      return _verificationScreen(context, colorScheme);
    }
    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              colorScheme.surfaceContainerLowest,
              Theme.of(context).scaffoldBackgroundColor,
              colorScheme.surfaceContainerHigh,
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
                children: [
                  const _BrandMark(),
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFFB92F45), Color(0xFFE76576)],
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x2E8A1020),
                          blurRadius: 24,
                          offset: Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            profiles.isEmpty
                                ? 'A single act.\nA lifesaving impact.'
                                : _isCreatingProfile
                                    ? 'Create your\nPulse profile'
                                    : 'Good to\nhave you back',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                              height: 1.08,
                            ),
                          ),
                        ),
                        const SizedBox(
                          width: 76,
                          height: 76,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: Color(0x30FFFFFF),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.favorite_rounded,
                              color: Colors.white,
                              size: 38,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                Text(
                  profiles.isEmpty
                      ? 'Give help.\nFind hope.'
                      : _isCreatingProfile
                          ? 'Create your profile'
                          : 'Welcome back',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        height: 1.1,
                        color: colorScheme.onSurface,
                      ),
                ),
                const SizedBox(height: 10),
                Text(
                  profiles.isEmpty
                      ? 'Create a profile to connect local donors and people in need.'
                      : _isCreatingProfile
                          ? 'Your account will get a unique ID. Keep it safe with your password.'
                          : 'Log in with your unique account ID and password.',
                  style: Theme.of(context)
                      .textTheme
                      .bodyLarge
                      ?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        height: 1.45,
                      ),
                ),
                if (profiles.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: _saving
                        ? null
                        : () => setState(() {
                              _isCreatingProfile = !_isCreatingProfile;
                              _loginError = null;
                              _passwordController.clear();
                              _confirmPasswordController.clear();
                            }),
                    child: Text(
                      _isCreatingProfile
                          ? 'Already have an account? Log in'
                          : 'New here? Create a profile',
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                if (_isCreatingProfile)
                  Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SegmentedButton<AccountRole>(
                          segments: const [
                            ButtonSegment(
                              value: AccountRole.recipient,
                              label: Text('I need blood'),
                              icon: Icon(Icons.search),
                            ),
                            ButtonSegment(
                              value: AccountRole.donor,
                              label: Text('I can donate'),
                              icon: Icon(Icons.volunteer_activism_outlined),
                            ),
                          ],
                          selected: {_role},
                          onSelectionChanged: (selection) =>
                              setState(() => _role = selection.first),
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          autofillHints: const [AutofillHints.email],
                          decoration: const InputDecoration(
                            labelText: 'Email address',
                            prefixIcon: Icon(Icons.email_outlined),
                          ),
                          validator: _validateEmail,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _nameController,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(
                            labelText: 'Full name',
                            prefixIcon: Icon(Icons.person_outline),
                          ),
                          validator: (value) =>
                              value == null || value.trim().length < 2
                                  ? 'Enter your name'
                                  : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _phoneController,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(
                            labelText: 'Phone number',
                            prefixIcon: Icon(Icons.phone_outlined),
                          ),
                          validator: (value) =>
                              value == null || !isValidPhoneNumber(value)
                                  ? 'Enter a valid contact number'
                                  : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _locationController,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(
                            labelText: 'City or area',
                            prefixIcon: Icon(Icons.location_on_outlined),
                          ),
                          validator: (value) =>
                              value == null || value.trim().isEmpty
                                  ? 'Enter your city or area'
                                  : null,
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          initialValue: _bloodGroup,
                          decoration: const InputDecoration(
                            labelText: 'Blood group',
                            prefixIcon: Icon(Icons.bloodtype_outlined),
                          ),
                          items: bloodGroups
                              .map((group) => DropdownMenuItem(
                                    value: group,
                                    child: Text(group),
                                  ))
                              .toList(),
                          onChanged: (value) {
                            if (value != null) {
                              setState(() => _bloodGroup = value);
                            }
                          },
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _passwordController,
                          obscureText: !_showPassword,
                          decoration: InputDecoration(
                            labelText: 'Create password',
                            prefixIcon: Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                              onPressed: () => setState(
                                () => _showPassword = !_showPassword,
                              ),
                              tooltip: _showPassword
                                  ? 'Hide password'
                                  : 'Show password',
                              icon: Icon(
                                _showPassword
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                              ),
                            ),
                          ),
                          validator: (value) =>
                              value == null || value.length < 8
                                  ? 'Use at least 8 characters'
                                  : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _confirmPasswordController,
                          obscureText: !_showPassword,
                          decoration: InputDecoration(
                            labelText: 'Confirm password',
                            prefixIcon: Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                              onPressed: () => setState(
                                () => _showPassword = !_showPassword,
                              ),
                              tooltip: _showPassword
                                  ? 'Hide password'
                                  : 'Show password',
                              icon: Icon(
                                _showPassword
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                              ),
                            ),
                          ),
                          validator: (value) =>
                              value != _passwordController.text
                                  ? 'Passwords do not match'
                                  : null,
                        ),
                        const SizedBox(height: 20),
                        FilledButton.icon(
                          onPressed: _saving ? null : _createProfile,
                          icon: _saving
                              ? const SizedBox.square(
                                  dimension: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.arrow_forward),
                              label: Text(
                                _saving ? 'Creating profile...' : 'Create profile',
                              ),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(52),
                            backgroundColor: colorScheme.primary,
                            foregroundColor: colorScheme.onPrimary,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'Profiles and requests stay on this device. This app is not an emergency service.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: colorScheme.onSurfaceVariant,
                            fontSize: 12,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  Form(
                    key: _loginFormKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextFormField(
                          controller: _userIdController,
                          textCapitalization: TextCapitalization.characters,
                          decoration: const InputDecoration(
                            labelText: 'Unique account ID',
                            prefixIcon: Icon(Icons.badge_outlined),
                          ),
                          validator: (value) =>
                              value == null || value.trim().isEmpty
                                  ? 'Enter your account ID'
                                  : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          autofillHints: const [AutofillHints.email],
                          decoration: const InputDecoration(
                            labelText: 'Email address',
                            prefixIcon: Icon(Icons.email_outlined),
                          ),
                          validator: _validateEmail,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _passwordController,
                          obscureText: !_showPassword,
                          decoration: InputDecoration(
                            labelText: 'Password',
                            prefixIcon: Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                              onPressed: () => setState(
                                () => _showPassword = !_showPassword,
                              ),
                              tooltip: _showPassword
                                  ? 'Hide password'
                                  : 'Show password',
                              icon: Icon(
                                _showPassword
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                              ),
                            ),
                          ),
                          validator: (value) =>
                              value == null || value.isEmpty
                                  ? 'Enter your password'
                                  : null,
                        ),
                        if (_loginError != null) ...[
                          const SizedBox(height: 10),
                          Text(
                            _loginError!,
                            style: const TextStyle(color: Color(0xFFAD3140)),
                          ),
                        ],
                        const SizedBox(height: 20),
                        FilledButton.icon(
                          onPressed: _saving ? null : _login,
                          icon: _saving
                              ? const SizedBox.square(
                                  dimension: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.login),
                          label: Text(_saving ? 'Logging in...' : 'Log in'),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(52),
                            backgroundColor: colorScheme.primary,
                            foregroundColor: colorScheme.onPrimary,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'Profiles and requests stay on this device. This app is not an emergency service.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: colorScheme.onSurfaceVariant,
                            fontSize: 12,
                            height: 1.4,
                          ),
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
    );
  }

  Widget _verificationScreen(BuildContext context, ColorScheme colorScheme) {
    final email = widget.controller.pendingVerificationEmail ?? '';
    final profile = widget.controller.pendingVerificationProfile;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.mark_email_unread_outlined,
                    size: 64,
                    color: colorScheme.primary,
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Verify your email',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Open the verification link sent to $email. You must verify this address before signing in.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          height: 1.45,
                        ),
                  ),
                  if (profile != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      'Account ID: ${profile.id}',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                  ],
                  if (_verificationError != null) ...[
                    const SizedBox(height: 16),
                    Text(
                      _verificationError!,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: colorScheme.error),
                    ),
                  ],
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _saving ? null : _refreshEmailVerification,
                      icon: const Icon(Icons.verified_outlined),
                      label: Text(
                        _saving ? 'Checking...' : "I've verified my email",
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: _saving ? null : _resendVerificationEmail,
                    child: const Text('Resend verification email'),
                  ),
                  TextButton(
                    onPressed: _saving ? null : widget.controller.signOut,
                    child: const Text('Sign out'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      return 'Enter a valid email address';
    }
    return null;
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark();

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFB92F45), Color(0xFFE76576)],
              ),
              borderRadius: BorderRadius.circular(14),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x22B92F45),
                  blurRadius: 12,
                  offset: Offset(0, 5),
                ),
              ],
            ),
            child: const Icon(Icons.water_drop, color: Colors.white, size: 23),
          ),
          const SizedBox(width: 10),
          Text(
            'pulse',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0,
                ),
          ),
        ],
      );
}
