import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/service_visuals.dart';
import '../../../../core/widgets/common.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../addresses/presentation/providers/address_providers.dart';
import '../../../auth/presentation/providers/auth_controller.dart';
import '../../../bookings/domain/entities/booking.dart';
import '../../../bookings/presentation/providers/booking_providers.dart';
import '../../../bookings/presentation/widgets/booking_card.dart';
import '../../../bookings/presentation/widgets/previous_partner_card.dart';
import '../../../catalog/domain/entities/service_category.dart';
import '../../../catalog/presentation/providers/catalog_providers.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(serviceCategoriesProvider);
    ref.invalidate(previousPartnersProvider(null));
    ref.invalidate(addressesProvider);
    try {
      await ref.read(bookingsProvider.notifier).refresh();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final categories = ref.watch(serviceCategoriesProvider);
    final bookings = ref.watch(bookingsProvider).value ?? const <Booking>[];
    final partners = ref.watch(previousPartnersProvider(null)).value ?? const <PreviousPartner>[];
    final addresses = ref.watch(addressesProvider);
    final address = addresses.value?.firstOrNull;

    final needsYou = bookings.where((b) => b.status.needsCustomerAction).toList();
    final upcoming = bookings.where((b) => b.status.isActive && !b.status.needsCustomerAction).toList()
      ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () => _refresh(ref),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            children: [
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => context.push(Routes.addresses),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(
                          children: [
                            const IconTile(icon: Icons.location_on_outlined, size: 40),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Row(
                                    children: [
                                      Text(
                                        'Service at',
                                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.muted),
                                      ),
                                      Icon(Icons.expand_more_rounded, size: 16, color: AppColors.muted),
                                    ],
                                  ),
                                  Text(
                                    address?.addressLine ??
                                        (addresses.isLoading ? 'Loading address…' : 'Add an address'),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Semantics(
                    button: true,
                    label: 'Account',
                    child: GestureDetector(
                      onTap: () => StatefulNavigationShell.maybeOf(context)?.goBranch(2),
                      child: InitialsAvatar(user?.name ?? '?', size: 44, solid: true),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              Text(
                'Hi ${user?.firstName ?? 'there'},\nwhat needs doing today?',
                style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: -0.8, height: 1.2),
              ),
              const SizedBox(height: 18),
              categories.when(
                loading: () => const SkeletonCards(count: 3, padding: EdgeInsets.zero),
                error: (e, _) => ErrorView(error: e, onRetry: () => ref.invalidate(serviceCategoriesProvider)),
                data: (list) => GridView.count(
                  crossAxisCount: 3,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 0.98,
                  children: [
                    for (final c in list)
                      _ServiceTile(
                        category: c,
                        onTap: () => context.push(Routes.bookingForm(serviceId: c.id)),
                      ),
                    if (list.length % 3 != 0) const _ProTile(),
                  ],
                ),
              ),
              for (final b in needsYou) ...[
                const SizedBox(height: 22),
                _AttentionBanner(booking: b, onTap: () => context.push(Routes.booking(b.id))),
              ],
              if (upcoming.isNotEmpty) ...[
                const SizedBox(height: 24),
                SectionTitle(
                  'Upcoming',
                  padding: const EdgeInsets.only(bottom: 4),
                  trailing: TextButton(
                    onPressed: () => StatefulNavigationShell.maybeOf(context)?.goBranch(1),
                    child: const Text('See all'),
                  ),
                ),
                for (final b in upcoming.take(2)) ...[
                  BookingCard(booking: b, onTap: () => context.push(Routes.booking(b.id))),
                  const SizedBox(height: 10),
                ],
              ],
              if (partners.isNotEmpty) ...[
                const SizedBox(height: 18),
                const SectionTitle('Book again'),
                SizedBox(
                  height: 124,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    clipBehavior: Clip.none,
                    itemCount: partners.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 12),
                    itemBuilder: (context, i) {
                      final p = partners[i];
                      return SizedBox(
                        width: 228,
                        child: PreviousPartnerCard(
                          partner: p,
                          onBook: () => context.push(
                            Routes.bookingForm(
                              partnerId: p.id,
                              serviceId: p.services.keys.length == 1 ? p.services.keys.first : null,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ServiceTile extends StatelessWidget {
  const _ServiceTile({required this.category, required this.onTap});
  final ServiceCategory category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final v = ServiceVisual.of(category.name);
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          ServiceIcon(category.name, size: 42),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                v.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
              Text(
                category.minPrice != null ? 'from ${Fmt.money(category.minPrice)}' : v.tagline,
                style: const TextStyle(fontSize: 12, color: AppColors.muted),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Iris tile filling the last grid slot.
class _ProTile extends StatelessWidget {
  const _ProTile();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: AppColors.iris, borderRadius: BorderRadius.circular(AppRadius.lg)),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'VERIFIED PARTNERS',
            style: TextStyle(color: Color(0xDDFFFFFF), fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 0.4),
          ),
          Text(
            'See exactly who is coming',
            style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700, height: 1.3),
          ),
        ],
      ),
    );
  }
}

class _AttentionBanner extends StatelessWidget {
  const _AttentionBanner({required this.booking, required this.onTap});
  final Booking booking;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final b = booking;
    final service = ServiceVisual.of(b.service).label;
    final reason = b.status == BookingStatus.awaitingCustomerDecision
        ? 'no one nearby yet'
        : '${b.preferredPartner?.name ?? 'your partner'} is unavailable';
    return AppCard(
      onTap: onTap,
      color: AppColors.coralTint,
      borderColor: Colors.transparent,
      child: Row(
        children: [
          const IconTile(icon: Icons.priority_high_rounded, tone: Tone.coral, solid: true),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Your answer is needed', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                Text('$service · $reason', style: const TextStyle(fontSize: 13, color: AppColors.muted)),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.ink),
        ],
      ),
    );
  }
}
