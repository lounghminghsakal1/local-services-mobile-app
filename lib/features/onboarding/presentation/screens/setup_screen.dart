import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../addresses/presentation/widgets/address_form.dart';
import '../../../auth/presentation/providers/auth_controller.dart';

/// First-run setup: a new customer saves their home address before anything else.
class SetupScreen extends ConsumerWidget {
  const SetupScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    BoxDecoration chip() => BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(100),
      boxShadow: [BoxShadow(color: AppColors.ink.withValues(alpha: 0.10), blurRadius: 14, offset: const Offset(0, 4))],
    );

    return Scaffold(
      body: AddressForm(
        setupMode: true,
        submitLabel: 'Save address and continue',
        title: user == null ? 'Where do you need help?' : 'Where do you need help, ${user.firstName}?',
        onSaved: (_) => ref.read(authControllerProvider.notifier).setupCompleted(),
        mapOverlay: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: chip(),
              child: const Text(
                'Step 2 of 2 · Your address',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              ),
            ),
            const Spacer(),
            Container(
              decoration: chip(),
              child: TextButton(
                style: TextButton.styleFrom(foregroundColor: AppColors.ink),
                onPressed: () => ref.read(authControllerProvider.notifier).logout(),
                child: const Text('Log out'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
