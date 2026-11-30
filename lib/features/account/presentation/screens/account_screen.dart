import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/env.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/common.dart';
import '../../../addresses/presentation/providers/address_providers.dart';
import '../../../auth/presentation/providers/auth_controller.dart';
import '../../../bookings/domain/entities/booking.dart';
import '../../../bookings/presentation/providers/booking_providers.dart';

class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final bookings = ref.watch(bookingsProvider).value ?? const <Booking>[];
    final addressCount = ref.watch(addressesProvider).value?.length;
    final completed = bookings.where((b) => b.status == BookingStatus.completed).length;

    return Scaffold(
      appBar: const TopBar(title: 'Account', showBack: false),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(color: AppColors.iris, borderRadius: BorderRadius.circular(22)),
            child: Row(
              children: [
                Container(
                  width: 60,
                  height: 60,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                  child: Text(
                    (user?.name.isNotEmpty ?? false) ? user!.name[0].toUpperCase() : '?',
                    style: const TextStyle(color: AppColors.iris, fontSize: 24, fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user?.name ?? '',
                        style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800),
                      ),
                      Text(user?.email ?? '', style: const TextStyle(color: Color(0xD9FFFFFF), fontSize: 14)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: StatTile(value: '${bookings.length}', label: 'Bookings', color: AppColors.iris),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatTile(value: '$completed', label: 'Completed', color: AppColors.mintText),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatTile(value: addressCount == null ? '–' : '$addressCount', label: 'Addresses'),
              ),
            ],
          ),
          const SizedBox(height: 18),
          MenuGroup(
            items: [
              MenuEntry(
                icon: Icons.location_on_outlined,
                tone: Tone.iris,
                title: 'Saved addresses',
                onTap: () => context.push(Routes.addresses),
              ),
              MenuEntry(
                icon: Icons.calendar_month_outlined,
                tone: Tone.mint,
                title: 'Booking history',
                onTap: () => StatefulNavigationShell.maybeOf(context)?.goBranch(1),
              ),
              MenuEntry(
                icon: Icons.headset_mic_outlined,
                tone: Tone.coral,
                title: 'Help & support',
                subtitle: 'Changes to confirmed bookings',
                onTap: () => showSnack(context, 'Support contact is coming soon.'),
              ),
            ],
          ),
          const SizedBox(height: 18),
          LogoutButton(
            message: 'You will need to log in again to see your bookings.',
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

/// Small white stat card (big number + caption).
class StatTile extends StatelessWidget {
  const StatTile({super.key, required this.value, required this.label, this.color = AppColors.ink});
  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      radius: 18,
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      child: Column(
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: value.length > 4 ? 15 : 22, fontWeight: FontWeight.w800, color: color),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

class MenuEntry {
  const MenuEntry({required this.icon, required this.title, required this.onTap, this.subtitle, this.tone = Tone.iris});
  final IconData icon;
  final String title;
  final String? subtitle;
  final Tone tone;
  final VoidCallback onTap;
}

/// White card holding a list of rows with tinted icons and chevrons.
class MenuGroup extends StatelessWidget {
  const MenuGroup({super.key, required this.items});
  final List<MenuEntry> items;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      radius: 22,
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const Divider(),
            InkWell(
              onTap: items[i].onTap,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    IconTile(icon: items[i].icon, tone: items[i].tone, size: 40),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(items[i].title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                          if (items[i].subtitle != null)
                            Text(items[i].subtitle!, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded, color: AppColors.faint),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class LogoutButton extends StatelessWidget {
  const LogoutButton({super.key, required this.onConfirmed, required this.message});
  final VoidCallback onConfirmed;
  final String message;

  @override
  Widget build(BuildContext context) {
    return SecondaryButton(
      label: 'Log out',
      icon: Icons.logout_rounded,
      color: AppColors.coralText,
      height: 52,
      onPressed: () async {
        final ok = await confirmAction(
          context,
          title: 'Log out?',
          message: message,
          confirmLabel: 'Log out',
          cancelLabel: 'Stay',
          destructive: true,
        );
        if (ok) onConfirmed();
      },
    );
  }
}
