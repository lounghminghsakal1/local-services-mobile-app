import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/common.dart';
import '../../domain/entities/partner_entities.dart';
import '../providers/partner_providers.dart';
import '../widgets/offer_widgets.dart';

/// New offers / My jobs (accepted) / History (declined, expired, taken).
class PartnerOffersScreen extends ConsumerStatefulWidget {
  const PartnerOffersScreen({super.key});

  @override
  ConsumerState<PartnerOffersScreen> createState() => _PartnerOffersScreenState();
}

class _PartnerOffersScreenState extends ConsumerState<PartnerOffersScreen> {
  int _tab = 0;

  Future<void> _refresh() async {
    ref.invalidate(allOffersProvider);
    try {
      await ref.read(pendingOffersProvider.notifier).refresh();
      await ref.read(allOffersProvider.future);
    } catch (e) {
      if (mounted) showSnack(context, Failure.from(e).message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pending = ref.watch(pendingOffersProvider);
    final all = ref.watch(allOffersProvider);
    final online = ref.watch(partnerProfileProvider).value?.isOnline ?? true;
    final newCount = pending.value?.length ?? 0;

    final AsyncValue<List<BookingOffer>> shown = switch (_tab) {
      0 => pending,
      1 => all.whenData((l) {
        final jobs = l.where((o) => o.response == OfferResponse.accepted).toList();
        jobs.sort((a, b) {
          if (a.isActiveJob != b.isActiveJob) return a.isActiveJob ? -1 : 1;
          return a.isActiveJob
              ? a.booking.scheduledAt.compareTo(b.booking.scheduledAt)
              : b.booking.scheduledAt.compareTo(a.booking.scheduledAt);
        });
        return jobs;
      }),
      _ => all.whenData(
        (l) => l.where((o) => o.response != OfferResponse.accepted && o.response != OfferResponse.pending).toList(),
      ),
    };

    final empty = switch (_tab) {
      0 => EmptyState(
        icon: Icons.inbox_outlined,
        title: online ? 'No new offers' : "You're offline",
        message: online
            ? "New offers appear here automatically while you're online."
            : 'Go online from Home to start receiving offers.',
      ),
      1 => const EmptyState(
        icon: Icons.handyman_outlined,
        title: 'No jobs yet',
        message: "Offers you accept show up here with the customer's name and address.",
      ),
      _ => const EmptyState(
        icon: Icons.history_rounded,
        title: 'Nothing here yet',
        message: 'Offers you declined, missed or someone else took appear here.',
      ),
    };

    return Scaffold(
      appBar: TopBar(
        title: 'Jobs',
        showBack: false,
        trailing: Pill(
          label: online ? 'Online' : 'Offline',
          tone: online ? Tone.mint : Tone.neutral,
          icon: Icons.circle,
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
            child: SegmentedTabs(
              labels: [newCount > 0 ? 'New · $newCount' : 'New', 'My jobs', 'History'],
              index: _tab,
              onChanged: (i) => setState(() => _tab = i),
            ),
          ),
          Expanded(
            child: shown.when(
              skipLoadingOnRefresh: true,
              loading: () => const LoadingView.cards(),
              error: (e, _) => ErrorView(
                error: e,
                onRetry: () => ref.invalidate(_tab == 0 ? pendingOffersProvider : allOffersProvider),
              ),
              data: (list) => RefreshIndicator(
                onRefresh: _refresh,
                child: list.isEmpty
                    ? ListView(children: [const SizedBox(height: 40), empty])
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
                        children: [
                          for (final o in list) ...[
                            OfferCard(offer: o, onTap: () => context.push(Routes.partnerOffer(o.id))),
                            const SizedBox(height: 12),
                          ],
                          if (_tab == 0)
                            const InfoNote(
                              "New offers appear here automatically while you're online.",
                              icon: Icons.sync_rounded,
                            ),
                        ],
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
