import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/service_visuals.dart';
import '../../../../core/widgets/common.dart';
import '../../../../core/widgets/countdown.dart';
import '../../../auth/presentation/providers/auth_controller.dart';
import '../../domain/entities/partner_entities.dart';
import '../providers/partner_providers.dart';
import '../widgets/offer_widgets.dart';

/// One offer / job. Layout follows its state (canvas: "Daily work & offers", "Doing the job").
class PartnerOfferDetailScreen extends ConsumerWidget {
  const PartnerOfferDetailScreen({super.key, required this.id});
  final int id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(offerDetailProvider(id));
    return async.when(
      loading: () => const Scaffold(
        appBar: TopBar(title: 'Offer'),
        body: LoadingView(),
      ),
      error: (e, _) {
        final f = Failure.from(e);
        return Scaffold(
          appBar: const TopBar(title: 'Offer'),
          body: f.isNotFound
              ? EmptyState(icon: Icons.search_off_rounded, title: 'Offer not found', message: f.message)
              : ErrorView(error: e, onRetry: () => ref.invalidate(offerDetailProvider(id))),
        );
      },
      data: (o) {
        if (o.canRespond) return _NewOfferView(offer: o);
        if (o.canStart) return _AcceptedView(offer: o);
        if (o.canComplete) return _WorkingView(offer: o);
        if (o.isDone) return _DoneView(offer: o);
        return _ClosedView(offer: o);
      },
    );
  }
}

Future<void> _refresh(BuildContext context, WidgetRef ref, int id) async {
  try {
    await ref.read(offerDetailProvider(id).notifier).refresh();
  } catch (e) {
    if (context.mounted) showSnack(context, Failure.from(e).message, error: true);
  }
}

/// Bottom bar whose buttons run an offer action with a busy state.
class _ActionBar extends ConsumerStatefulWidget {
  const _ActionBar({required this.offer, required this.builder});
  final BookingOffer offer;
  final Widget Function(
    BuildContext context,
    bool busy,
    Future<void> Function(Future<void> Function(OfferDetailController), String) run,
  )
  builder;

  @override
  ConsumerState<_ActionBar> createState() => _ActionBarState();
}

class _ActionBarState extends ConsumerState<_ActionBar> {
  bool _busy = false;

  Future<void> _run(Future<void> Function(OfferDetailController c) action, String done) async {
    setState(() => _busy = true);
    try {
      await action(ref.read(offerDetailProvider(widget.offer.id).notifier));
      if (mounted) showSnack(context, done);
    } catch (e) {
      if (mounted) showSnack(context, Failure.from(e).message, error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => BottomActionBar(child: widget.builder(context, _busy, _run));
}

class _Fact extends StatelessWidget {
  const _Fact(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.muted),
        ),
        const SizedBox(height: 2),
        Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// New offer: accept or decline
// ---------------------------------------------------------------------------

class _NewOfferView extends ConsumerWidget {
  const _NewOfferView({required this.offer});
  final BookingOffer offer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final o = offer;
    final b = o.booking;
    final top = MediaQuery.paddingOf(context).top;
    final source = offerSource(o);
    final window = offerWindow(o);
    final title = switch (o.source) {
      OfferSource.preferred => 'A customer asked for you by name',
      OfferSource.manual => 'Our team picked you for this job',
      _ => 'New job near you',
    };

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () => _refresh(context, ref, o.id),
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            Container(
              padding: EdgeInsets.fromLTRB(20, top + 12, 20, 26),
              decoration: const BoxDecoration(
                color: AppColors.ink,
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      const BackBox(dark: true),
                      Expanded(
                        child: Text(
                          'Offer · Booking #${o.bookingId}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700),
                        ),
                      ),
                      const SizedBox(width: 44),
                    ],
                  ),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      CountdownRing(
                        deadline: o.expiresAt!,
                        total: window,
                        size: 96,
                        caption: 'to accept',
                        track: Colors.white.withValues(alpha: 0.15),
                        textColor: Colors.white,
                        captionColor: Colors.white70,
                        onExpired: () => _refresh(context, ref, o.id),
                      ),
                      const SizedBox(width: 18),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: o.source == OfferSource.preferred
                                    ? AppColors.coral
                                    : Colors.white.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(100),
                              ),
                              child: Text(
                                source.label.toUpperCase(),
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.4,
                                  color: o.source == OfferSource.preferred ? AppColors.ink : Colors.white,
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              title,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.4,
                                height: 1.25,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              child: AppCard(
                radius: 22,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        ServiceIcon(b.service),
                        const SizedBox(width: 12),
                        Text(
                          ServiceVisual.of(b.service).label,
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const Divider(),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(child: _Fact('When', Fmt.dateTime(b.scheduledAt))),
                        Expanded(child: _Fact('Duration', Fmt.duration(b.durationMins))),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(child: _Fact('Area', b.city)),
                        Expanded(child: _Fact('You have', '${window.inMinutes} min to answer')),
                      ],
                    ),
                    if (b.description != null) ...[
                      const SizedBox(height: 14),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: AppColors.mist, borderRadius: BorderRadius.circular(14)),
                        child: Text('"${b.description}"', style: const TextStyle(fontSize: 14)),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 14, 20, 24),
              child: InfoNote(
                "The customer's name and full address unlock as soon as you accept.",
                icon: Icons.lock_outline_rounded,
                tone: Tone.iris,
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _ActionBar(
        offer: o,
        builder: (context, busy, run) => Row(
          children: [
            Expanded(
              child: SecondaryButton(
                label: 'Decline',
                onPressed: busy
                    ? null
                    : () async {
                        final ok = await confirmAction(
                          context,
                          title: 'Decline this offer?',
                          message: "You won't be able to accept it later.",
                          confirmLabel: 'Decline',
                          cancelLabel: 'Back',
                          destructive: true,
                        );
                        if (ok) await run((c) => c.reject(), 'Offer declined');
                      },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: PrimaryButton(
                label: 'Accept job',
                icon: Icons.check_rounded,
                color: AppColors.mint,
                loading: busy,
                onPressed: () => run((c) => c.accept(), 'Job accepted'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Accepted: customer, address, start
// ---------------------------------------------------------------------------

class _CustomerCard extends StatelessWidget {
  const _CustomerCard({required this.offer, this.compact = false});
  final BookingOffer offer;
  final bool compact;

  Future<void> _directions(BuildContext context, OfferAddress a) async {
    final uri = Uri.https('www.google.com', '/maps/search/', {'api': '1', 'query': a.searchQuery});
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication).catchError((_) => false);
    if (!ok && context.mounted) showSnack(context, "Couldn't open maps. Address copied instead.");
    if (!ok) await Clipboard.setData(ClipboardData(text: a.searchQuery));
  }

  @override
  Widget build(BuildContext context) {
    final b = offer.booking;
    final a = b.address;
    final name = b.customerName ?? 'Customer';
    return AppCard(
      radius: 22,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              InitialsAvatar(name, size: compact ? 44 : 50, tone: Tone.coral),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (!compact)
                      const Text(
                        'Customer',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.muted),
                      ),
                    Text(
                      name,
                      style: TextStyle(fontSize: compact ? 15 : 17, fontWeight: FontWeight.w800),
                    ),
                    if (compact && a != null)
                      Text(a.addressLine, style: const TextStyle(fontSize: 13, color: AppColors.muted)),
                  ],
                ),
              ),
            ],
          ),
          if (!compact && a != null) ...[
            const SizedBox(height: 14),
            const Divider(),
            const SizedBox(height: 14),
            Text(a.addressLine, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            const SizedBox(height: 2),
            Text(
              [
                [a.doorNo, a.street].where((s) => s.isNotEmpty).join(', '),
                a.city,
                a.state,
              ].where((s) => s.isNotEmpty).join(', '),
              style: const TextStyle(fontSize: 13, color: AppColors.muted, height: 1.45),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _SoftButton(
                    icon: Icons.near_me_outlined,
                    label: 'Directions',
                    tone: Tone.iris,
                    onTap: () => _directions(context, a),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _SoftButton(
                    icon: Icons.copy_rounded,
                    label: 'Copy address',
                    tone: Tone.neutral,
                    onTap: () {
                      Clipboard.setData(ClipboardData(text: a.searchQuery));
                      showSnack(context, 'Address copied');
                    },
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _SoftButton extends StatelessWidget {
  const _SoftButton({required this.icon, required this.label, required this.tone, required this.onTap});
  final IconData icon;
  final String label;
  final Tone tone;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = tone == Tone.neutral ? AppColors.ink : tone.fg;
    return Material(
      color: tone == Tone.neutral ? AppColors.chip : tone.bg,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: SizedBox(
          height: 44,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 17, color: fg),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: fg),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

const _jobSteps = ['Accepted', 'On the job', 'Done'];

class _AcceptedView extends ConsumerWidget {
  const _AcceptedView({required this.offer});
  final BookingOffer offer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final o = offer;
    final b = o.booking;
    return Scaffold(
      appBar: TopBar(
        title: 'Booking #${o.bookingId}',
        trailing: const Pill(label: 'Accepted', tone: Tone.mint, upper: true),
      ),
      body: RefreshIndicator(
        onRefresh: () => _refresh(context, ref, o.id),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            const Text(
              'Job is yours',
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -0.6),
            ),
            const SizedBox(height: 4),
            Text(
              '${Fmt.dateTime(b.scheduledAt)} · ${Fmt.duration(b.durationMins)}',
              style: const TextStyle(fontSize: 15, color: AppColors.muted),
            ),
            const SizedBox(height: 16),
            const StepBar(count: 3, done: 1, color: AppColors.mint, labels: _jobSteps),
            const SizedBox(height: 18),
            _CustomerCard(offer: o),
            const SizedBox(height: 12),
            AppCard(
              child: Row(
                children: [
                  ServiceIcon(b.service, size: 40),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        text: ServiceVisual.of(b.service).label,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                        children: [
                          if (b.description != null)
                            TextSpan(
                              text: ' · "${b.description}"',
                              style: const TextStyle(fontWeight: FontWeight.w500),
                            ),
                        ],
                      ),
                      style: const TextStyle(fontSize: 14),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _ActionBar(
        offer: o,
        builder: (context, busy, run) => PrimaryButton(
          label: "I've arrived · Start job",
          icon: Icons.play_arrow_rounded,
          loading: busy,
          onPressed: () => run((c) => c.start(), 'Job started'),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// On the job: complete
// ---------------------------------------------------------------------------

class _WorkingView extends ConsumerWidget {
  const _WorkingView({required this.offer});
  final BookingOffer offer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final o = offer;
    final b = o.booking;
    final top = MediaQuery.paddingOf(context).top;
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () => _refresh(context, ref, o.id),
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            Container(
              padding: EdgeInsets.fromLTRB(20, top + 12, 20, 28),
              decoration: const BoxDecoration(
                color: AppColors.iris,
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const BackBox(dark: true),
                      Expanded(
                        child: Text(
                          'Booking #${o.bookingId}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(100),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.circle, size: 8, color: AppColors.mintGlow),
                            SizedBox(width: 6),
                            Text(
                              'Working',
                              style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 26),
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                    child: const Icon(Icons.handyman_outlined, size: 32, color: AppColors.iris),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    "You're on the job",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.6,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${ServiceVisual.of(b.service).label} · planned ${Fmt.duration(b.durationMins)}',
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.88), fontSize: 15),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const StepBar(count: 3, done: 2, color: AppColors.iris, labels: _jobSteps),
                  const SizedBox(height: 18),
                  _CustomerCard(offer: o, compact: true),
                  if (b.description != null) ...[
                    const SizedBox(height: 12),
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "Customer's note",
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.muted),
                          ),
                          const SizedBox(height: 4),
                          Text('"${b.description}"', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  const InfoNote('New offers are paused until you finish this job.'),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _ActionBar(
        offer: o,
        builder: (context, busy, run) => PrimaryButton(
          label: 'Mark as completed',
          icon: Icons.check_rounded,
          color: AppColors.mint,
          loading: busy,
          onPressed: () async {
            final ok = await confirmAction(
              context,
              title: 'Job finished?',
              message: 'The customer will see the booking as completed.',
              confirmLabel: 'Yes, completed',
              cancelLabel: 'Not yet',
            );
            if (ok) await run((c) => c.complete(), 'Job completed');
          },
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Done
// ---------------------------------------------------------------------------

class _DoneView extends ConsumerWidget {
  const _DoneView({required this.offer});
  final BookingOffer offer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final o = offer;
    final me = ref.watch(currentUserProvider);
    final jobsDone = ref.watch(allOffersProvider).value?.where((x) => x.isDone).length;
    final online = ref.watch(partnerProfileProvider).value?.isOnline ?? true;
    return Scaffold(
      body: SafeArea(
        child: FillScroll(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Align(alignment: Alignment.centerLeft, child: BackBox()),
              const SizedBox(height: 60),
              Center(
                child: SizedBox.square(
                  dimension: 168,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        decoration: const BoxDecoration(color: AppColors.mintTint, shape: BoxShape.circle),
                      ),
                      Container(
                        width: 124,
                        height: 124,
                        decoration: const BoxDecoration(color: Color(0xFFC8EEDF), shape: BoxShape.circle),
                      ),
                      Container(
                        width: 84,
                        height: 84,
                        decoration: const BoxDecoration(color: AppColors.mint, shape: BoxShape.circle),
                        child: const Icon(Icons.check_rounded, size: 46, color: Colors.white),
                      ),
                      Positioned(
                        right: 8,
                        top: 14,
                        child: Container(
                          width: 18,
                          height: 18,
                          decoration: const BoxDecoration(color: AppColors.coral, shape: BoxShape.circle),
                        ),
                      ),
                      Positioned(
                        left: 4,
                        bottom: 30,
                        child: Container(
                          width: 12,
                          height: 12,
                          decoration: const BoxDecoration(color: AppColors.iris, shape: BoxShape.circle),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 28),
              Text(
                'Great work${me == null ? '' : ', ${me.firstName}'}!',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: -0.7),
              ),
              const SizedBox(height: 8),
              Text(
                'Booking #${o.bookingId}${o.booking.customerName == null ? '' : ' for ${o.booking.customerName}'} '
                "is complete. You're free to take new offers again.",
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 15, color: AppColors.muted, height: 1.5),
              ),
              const SizedBox(height: 26),
              Row(
                children: [
                  Expanded(
                    child: _BigStat(
                      value: jobsDone == null ? '–' : '$jobsDone',
                      label: 'Jobs completed',
                      color: AppColors.mintText,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _BigStat(
                      value: online ? 'Online' : 'Offline',
                      label: online ? 'Ready for offers' : 'Go online for offers',
                      color: online ? AppColors.iris : AppColors.muted,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              const SizedBox(height: 24),
              PrimaryButton(
                label: 'See new offers',
                color: AppColors.ink,
                onPressed: () => context.go(Routes.partnerOffers),
              ),
              const SizedBox(height: 10),
              SecondaryButton(label: 'Back to home', onPressed: () => context.go(Routes.partnerHome)),
            ],
          ),
        ),
      ),
    );
  }
}

class _BigStat extends StatelessWidget {
  const _BigStat({required this.value, required this.label, required this.color});
  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: color),
          ),
          Text(
            label,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Declined / expired / taken by someone else
// ---------------------------------------------------------------------------

class _ClosedView extends ConsumerWidget {
  const _ClosedView({required this.offer});
  final BookingOffer offer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final o = offer;
    final b = o.booking;
    final badge = offerBadge(o);
    final (title, message) = switch (o.response) {
      OfferResponse.rejected => ('You declined this offer', 'No problem. New offers keep coming while you are online.'),
      OfferResponse.closed => (
        'Another partner took this job',
        'Offers go to several partners nearby; the first to accept gets it.',
      ),
      _ => ('This offer expired', 'The time to answer ran out.'),
    };
    return Scaffold(
      appBar: TopBar(
        title: 'Booking #${o.bookingId}',
        trailing: Pill(label: badge.label, tone: badge.tone, upper: true),
      ),
      body: RefreshIndicator(
        onRefresh: () => _refresh(context, ref, o.id),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            AppCard(
              color: AppColors.neutralTint,
              borderColor: Colors.transparent,
              child: Row(
                children: [
                  IconTile(icon: badge.icon, tone: Tone.neutral, solid: true),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 2),
                        Text(message, style: const TextStyle(fontSize: 13, color: AppColors.muted)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      ServiceIcon(b.service, faded: true),
                      const SizedBox(width: 12),
                      Text(
                        ServiceVisual.of(b.service).label,
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(child: _Fact('When', Fmt.dateTime(b.scheduledAt))),
                      Expanded(child: _Fact('Area', b.city)),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _Fact('Source', offerSource(o).label),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
