import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/env.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/common.dart';
import '../../../account/presentation/screens/account_screen.dart' show LogoutButton, MenuEntry, MenuGroup, StatTile;
import '../../../auth/presentation/providers/auth_controller.dart';
import '../../domain/entities/partner_entities.dart';
import '../providers/partner_providers.dart';

class PartnerAccountScreen extends ConsumerWidget {
  const PartnerAccountScreen({super.key});

  String _age(DateTime? t) {
    if (t == null) return 'Not set';
    final d = DateTime.now().difference(t);
    if (d.inMinutes < 60) return '${d.inMinutes} min';
    if (d.inHours < 24) return '${d.inHours} hr';
    return '${d.inDays} d';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final profile = ref.watch(partnerProfileProvider).value;
    final offers = ref.watch(allOffersProvider).value ?? const <BookingOffer>[];
    final done = offers.where((o) => o.isDone).length;
    final active = profile?.services.where((s) => s.isActive).length;
    final online = profile?.isOnline ?? false;
    final shell = StatefulNavigationShell.maybeOf(context);

    return Scaffold(
      appBar: const TopBar(title: 'Account', showBack: false),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(color: AppColors.ink, borderRadius: BorderRadius.circular(22)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    InitialsAvatar(user?.name ?? '?', size: 60, tone: Tone.coral, solid: true),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user?.name ?? '',
                            style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800),
                          ),
                          Text(user?.email ?? '', style: const TextStyle(color: Color(0xBFFFFFFF), fontSize: 14)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(100),
                      ),
                      child: const Text(
                        'HomeServe Partner',
                        style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: online ? AppColors.mint : Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(100),
                      ),
                      child: Text(
                        online ? 'Online' : 'Offline',
                        style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: StatTile(value: '$done', label: 'Jobs done', color: AppColors.mintText),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatTile(value: active == null ? '–' : '$active', label: 'Services on', color: AppColors.iris),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatTile(value: _age(profile?.locationUpdatedAt), label: 'Location age'),
              ),
            ],
          ),
          const SizedBox(height: 18),
          MenuGroup(
            items: [
              MenuEntry(icon: Icons.handyman_outlined, title: 'My services', onTap: () => shell?.goBranch(2)),
              MenuEntry(
                icon: Icons.my_location_rounded,
                tone: Tone.mint,
                title: 'Work location',
                subtitle: 'Update it from Home',
                onTap: () => shell?.goBranch(0),
              ),
              MenuEntry(
                icon: Icons.history_rounded,
                tone: Tone.neutral,
                title: 'Job history',
                onTap: () => shell?.goBranch(1),
              ),
              MenuEntry(
                icon: Icons.headset_mic_outlined,
                tone: Tone.coral,
                title: 'Help & support',
                onTap: () => showSnack(context, 'Support contact is coming soon.'),
              ),
            ],
          ),
          const SizedBox(height: 18),
          LogoutButton(
            message: 'You will stop receiving offers on this device until you log in again.',
            onConfirmed: () => ref.read(authControllerProvider.notifier).logout(),
          ),
          const SizedBox(height: 20),
          Center(
            child: Text(
              '${Env.appName} · ${Env.baseUrl}',
              style: const TextStyle(fontSize: 12, color: AppColors.muted),
            ),
          ),
        ],
      ),
    );
  }
}
