import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/common.dart';
import '../../domain/entities/app_user.dart';
import '../providers/auth_controller.dart';
import '../widgets/password_field.dart';
import '../widgets/role_switch.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key, this.initialRole = UserRole.customer});
  final UserRole initialRole;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  late UserRole _role = widget.initialRole;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final s = ref.read(authControllerProvider);
    if (s is AuthSignedOut) _error = s.reason;
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_form.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref.read(authControllerProvider.notifier).login(_role, _email.text, _password.text);
    } catch (e) {
      final f = Failure.from(e);
      if (mounted) {
        // The server gives the same 401 for a wrong password and for the wrong role.
        setState(
          () => _error = f.isUnauthorized
              ? 'Invalid email or password. Check that "${_role.label}" is the right account type.'
              : f.message,
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isPartner = _role == UserRole.partner;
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
                  Align(
                    alignment: Alignment.centerLeft,
                    child: BackBox(onTap: () => context.go(Routes.intro)),
                  ),
                  const SizedBox(height: 28),
                  const Text(
                    'Welcome back',
                    style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, letterSpacing: -0.8),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isPartner
                        ? 'Log in to see new job offers near you.'
                        : 'Log in to book and follow your home services.',
                    style: const TextStyle(fontSize: 15, color: AppColors.muted),
                  ),
                  const SizedBox(height: 28),
                  RoleSwitch(
                    value: _role,
                    enabled: !_loading,
                    onChanged: (r) => setState(() {
                      _role = r;
                      _error = null;
                    }),
                  ),
                  const SizedBox(height: 28),
                  if (_error != null) ...[ErrorBanner(_error!), const SizedBox(height: 18)],
                  FieldLabel(
                    'Email',
                    child: TextFormField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.email],
                      decoration: const InputDecoration(
                        hintText: 'you@example.com',
                        prefixIcon: Icon(Icons.mail_outline_rounded),
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter your email' : null,
                    ),
                  ),
                  const SizedBox(height: 18),
                  FieldLabel(
                    'Password',
                    child: PasswordField(
                      controller: _password,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.password],
                      onSubmitted: (_) => _submit(),
                      validator: (v) => (v == null || v.isEmpty) ? 'Enter your password' : null,
                    ),
                  ),
                  const SizedBox(height: 28),
                  PrimaryButton(
                    label: 'Log in',
                    loading: _loading,
                    color: isPartner ? AppColors.ink : AppColors.iris,
                    onPressed: _submit,
                  ),
                  const Spacer(),
                  const SizedBox(height: 20),
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const Text('New here?', style: TextStyle(fontSize: 15, color: AppColors.muted)),
                      TextButton(
                        onPressed: _loading ? null : () => context.go(Routes.signupAs(_role)),
                        child: const Text('Create an account'),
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
