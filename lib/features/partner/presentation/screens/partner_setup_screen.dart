import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/common.dart';
import '../../../auth/presentation/providers/auth_controller.dart';
import '../providers/partner_providers.dart';
import '../widgets/services_manager.dart';

/// First-run setup for partners: without a service they would never get an offer.
class PartnerSetupScreen extends ConsumerWidget {
  const PartnerSetupScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final count = ref.watch(partnerServicesProvider).value?.length ?? 0;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ServicesManager(
          setupMode: true,
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          header: Padding(
            padding: const EdgeInsets.only(bottom: 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: StepBar(count: 2, done: count > 0 ? 2 : 1, color: AppColors.ink),
                    ),
                    const SizedBox(width: 14),
                    const Text(
                      '2 of 2',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.muted),
                    ),
                    TextButton(
                      style: TextButton.styleFrom(foregroundColor: AppColors.muted),
                      onPressed: () => ref.read(authControllerProvider.notifier).logout(),
                      child: const Text('Log out'),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  user == null ? 'What work do you do?' : 'What work do you do, ${user.firstName}?',
                  style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -0.6),
                ),
                const SizedBox(height: 6),
                const Text(
                  'You only get offers for services you pick. Change them anytime.',
                  style: TextStyle(fontSize: 15, color: AppColors.muted, height: 1.5),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: BottomActionBar(
        child: PrimaryButton(
          label: count == 0 ? 'Pick at least one service' : 'Continue with $count service${count == 1 ? '' : 's'}',
          color: AppColors.ink,
          onPressed: count == 0 ? null : () => ref.read(authControllerProvider.notifier).setupCompleted(),
        ),
      ),
    );
  }
}
