import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/common.dart';
import '../../../addresses/presentation/widgets/location_picker.dart';
import '../../domain/entities/app_user.dart';
import '../providers/auth_controller.dart';
import '../widgets/password_field.dart';
import '../widgets/role_switch.dart';

final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

/// Hyderabad until the device location is known.
const _fallbackCenter = LatLng(17.3850, 78.4867);

class SignupScreen extends ConsumerStatefulWidget {
  const SignupScreen({super.key, this.initialRole = UserRole.customer});
  final UserRole initialRole;

  @override
  ConsumerState<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends ConsumerState<SignupScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  late UserRole _role = widget.initialRole;

  /// Partners only: where they work from.
  LatLng _point = _fallbackCenter;
  bool _pinSet = false;
  bool _loading = false;
  String? _error;
  Map<String, String> _fieldErrors = const {};

  bool get _isPartner => _role == UserRole.partner;

  @override
  void dispose() {
    for (final c in [_name, _email, _password, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() => _fieldErrors = const {});
    if (!_form.currentState!.validate()) return;
    if (_isPartner && !_pinSet) {
      final ok = await confirmAction(
        context,
        title: 'Is the pin where you work from?',
        message:
            'Offers are matched on your distance to customers. Tap the location button or move the map so the pin '
            'is where you usually are.',
        confirmLabel: 'Yes, continue',
        cancelLabel: 'Adjust pin',
      );
      if (!ok) return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref
          .read(authControllerProvider.notifier)
          .signup(
            role: _role,
            name: _name.text,
            email: _email.text,
            password: _password.text,
            confirmation: _confirm.text,
            latitude: _isPartner ? _point.latitude : null,
            longitude: _isPartner ? _point.longitude : null,
          );
    } catch (e) {
      final f = Failure.from(e);
      if (!mounted) return;
      if (f.kind == FailureKind.validation && f.messages.isNotEmpty) {
        final byField = f.fieldErrors(const {
          'name': 'Name',
          'email': 'Email',
          'password': 'Password',
          'password_confirmation': 'Password confirmation',
        });
        setState(() {
          _fieldErrors = byField;
          _error = byField[''];
        });
      } else {
        setState(() => _error = f.message);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  InputDecoration _deco({String? hint, String? error}) => InputDecoration(hintText: hint, errorText: error);

  @override
  Widget build(BuildContext context) {
    final accent = _isPartner ? AppColors.ink : AppColors.iris;
    final emailTaken = _fieldErrors['email']?.contains('taken') ?? false;

    return Scaffold(
      body: SafeArea(
        child: FillScroll(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
          child: Form(
            key: _form,
            child: AutofillGroup(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      BackBox(onTap: () => context.go(Routes.intro)),
                      const SizedBox(width: 14),
                      Expanded(child: StepBar(count: 2, done: 1, color: accent)),
                      const SizedBox(width: 14),
                      const Text(
                        '1 of 2',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.muted),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  if (_isPartner) ...[
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                        decoration: BoxDecoration(color: AppColors.ink, borderRadius: BorderRadius.circular(100)),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.handyman_outlined, size: 14, color: AppColors.coral),
                            SizedBox(width: 6),
                            Text(
                              'HomeServe Partner',
                              style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  Text(
                    _isPartner ? 'Get jobs near you' : 'Create your account',
                    style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: -0.7),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _isPartner
                        ? 'Create your account, then pick the services you offer.'
                        : "Next, we'll ask where you need help.",
                    style: const TextStyle(fontSize: 15, color: AppColors.muted),
                  ),
                  const SizedBox(height: 20),
                  RoleSwitch(
                    value: _role,
                    compact: true,
                    enabled: !_loading,
                    onChanged: (r) => setState(() {
                      _role = r;
                      _error = null;
                      _fieldErrors = const {};
                    }),
                  ),
                  const SizedBox(height: 20),
                  if (_error != null) ...[ErrorBanner(_error!), const SizedBox(height: 14)],
                  FieldLabel(
                    'Full name',
                    child: TextFormField(
                      controller: _name,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.name],
                      decoration: _deco(hint: 'Your name', error: _fieldErrors['name']),
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter your name' : null,
                    ),
                  ),
                  const SizedBox(height: 14),
                  FieldLabel(
                    'Email',
                    child: TextFormField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.email],
                      decoration: _deco(
                        hint: 'you@example.com',
                        error: emailTaken ? 'This email already has an account' : _fieldErrors['email'],
                      ),
                      validator: (v) {
                        final t = v?.trim() ?? '';
                        if (t.isEmpty) return 'Enter your email';
                        if (!_emailPattern.hasMatch(t)) return 'Enter a valid email';
                        return null;
                      },
                    ),
                  ),
                  if (emailTaken)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: () => context.go(Routes.loginAs(_role)),
                        child: const Text('Log in instead'),
                      ),
                    ),
                  const SizedBox(height: 14),
                  FieldLabel(
                    'Password',
                    child: PasswordField(
                      controller: _password,
                      showIcon: false,
                      errorText: _fieldErrors['password'],
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.newPassword],
                      onChanged: (_) => setState(() {}),
                      validator: (v) => (v == null || v.length < 8) ? 'Use at least 8 characters' : null,
                    ),
                  ),
                  const SizedBox(height: 8),
                  PasswordStrength(_password.text),
                  const SizedBox(height: 14),
                  FieldLabel(
                    'Confirm password',
                    child: PasswordField(
                      controller: _confirm,
                      showIcon: false,
                      errorText: _fieldErrors['password_confirmation'],
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _submit(),
                      validator: (v) => v != _password.text ? 'Passwords do not match' : null,
                    ),
                  ),
                  if (_isPartner) ...[
                    const SizedBox(height: 22),
                    const Text('Where do you work from?', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 3),
                    const Text(
                      'Offers are matched on your distance to customers.',
                      style: TextStyle(fontSize: 13, color: AppColors.muted),
                    ),
                    const SizedBox(height: 12),
                    LocationPicker(
                      initial: _point,
                      height: 200,
                      autoLocate: true,
                      pinColor: AppColors.ink,
                      showRadius: true,
                      onChanged: (p) => setState(() {
                        _point = p;
                        _pinSet = true;
                      }),
                    ),
                  ],
                  const Spacer(),
                  const SizedBox(height: 24),
                  PrimaryButton(
                    label: _isPartner ? 'Create partner account' : 'Continue',
                    loading: _loading,
                    color: accent,
                    onPressed: _submit,
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        _isPartner ? 'Already a partner?' : 'Have an account?',
                        style: const TextStyle(fontSize: 14, color: AppColors.muted),
                      ),
                      TextButton(
                        onPressed: _loading ? null : () => context.go(Routes.loginAs(_role)),
                        child: const Text('Log in'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
