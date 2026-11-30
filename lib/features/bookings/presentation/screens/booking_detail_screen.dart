import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/service_visuals.dart';
import '../../../../core/widgets/common.dart';
import '../../../../core/widgets/countdown.dart';
import '../../../../core/widgets/static_map.dart';
import '../../../addresses/presentation/providers/address_providers.dart';
import '../../domain/entities/booking.dart';
import '../providers/booking_providers.dart';
import '../widgets/booking_status_style.dart';

/// One booking. The layout follows its status (see the redesign canvas, "Live booking & decisions").
class BookingDetailScreen extends ConsumerWidget {
  const BookingDetailScreen({super.key, required this.id});
  final int id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(bookingDetailProvider(id));
    return async.when(
      loading: () => const Scaffold(
        appBar: TopBar(title: 'Booking'),
        body: LoadingView(),
      ),
      error: (e, _) {
        final f = Failure.from(e);
        return Scaffold(
          appBar: TopBar(title: 'Booking #$id'),
          body: f.isNotFound
              ? EmptyState(icon: Icons.search_off_rounded, title: 'Booking not found', message: f.message)
              : ErrorView(error: e, onRetry: () => ref.invalidate(bookingDetailProvider(id))),
        );
      },
      data: (b) => switch (b.status) {
        BookingStatus.awaitingCustomerDecision => _SearchDecisionView(booking: b),
        BookingStatus.preferredPartnerUnavailable => _PreferredDecisionView(booking: b),
        BookingStatus.confirmed || BookingStatus.inProgress => _ConfirmedView(booking: b),
        BookingStatus.completed => _EndedView(booking: b, completed: true),
        BookingStatus.cancelled || BookingStatus.expired || BookingStatus.partnerNotAvailable => _EndedView(booking: b),
        _ => _SearchingView(booking: b),
      },
    );
  }
}

Future<void> _refresh(BuildContext context, WidgetRef ref, int id) async {
  try {
    await ref.read(bookingDetailProvider(id).notifier).refresh();
  } catch (e) {
    if (context.mounted) showSnack(context, Failure.from(e).message, error: true);
  }
}

/// Runs a booking action with a snackbar on success / failure.
Future<bool> _run(
  BuildContext context,
  WidgetRef ref,
  int id,
  Future<void> Function(BookingDetailController c) action,
  String done,
) async {
  try {
    await action(ref.read(bookingDetailProvider(id).notifier));
    if (context.mounted) showSnack(context, done);
    return true;
  } catch (e) {
    if (context.mounted) showSnack(context, Failure.from(e).message, error: true);
    return false;
  }
}

class _LiveChip extends StatelessWidget {
  const _LiveChip({this.onDark = true});
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: onDark ? Colors.white.withValues(alpha: 0.14) : Colors.white,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: onDark ? AppColors.mintGlow : AppColors.mint, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            'Live',
            style: TextStyle(color: onDark ? Colors.white : AppColors.ink, fontSize: 12, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Finding a partner (pending review, searching, awaiting partner)
// ---------------------------------------------------------------------------

class _SearchingView extends ConsumerWidget {
  const _SearchingView({required this.booking});
  final Booking booking;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final b = booking;
    final style = BookingStatusStyle.of(b);
    final top = MediaQuery.paddingOf(context).top;
    final v = ServiceVisual.of(b.service);

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () => _refresh(context, ref, b.id),
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            Container(
              padding: EdgeInsets.fromLTRB(20, top + 12, 20, 26),
              decoration: const BoxDecoration(
                color: AppColors.iris,
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      const BackBox(dark: true),
                      Expanded(
                        child: Text(
                          'Booking #${b.id}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700),
                        ),
                      ),
                      const _LiveChip(),
                    ],
                  ),
                  SizedBox(
                    height: 150,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        for (final (d, a) in [(150.0, 0.18), (104.0, 0.28)])
                          Container(
                            width: d,
                            height: d,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white.withValues(alpha: a), width: 1.5),
                            ),
                          ),
                        Container(
                          width: 60,
                          height: 60,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(alpha: 0.18),
                          ),
                        ),
                        Container(
                          width: 42,
                          height: 42,
                          decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white),
                          child: Icon(v.icon, color: v.color, size: 22),
                        ),
                        Positioned(
                          left: 10,
                          top: 22,
                          child: Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColors.coral,
                              border: Border.all(color: AppColors.iris, width: 3),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    style.title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    style.message,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.88), fontSize: 14, height: 1.45),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              child: _Timeline(booking: b),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
              child: _FactsCard(booking: b),
            ),
          ],
        ),
      ),
      bottomNavigationBar: b.status.isCancellable ? _CancelBar(booking: b) : null,
    );
  }
}

class _Timeline extends StatelessWidget {
  const _Timeline({required this.booking});
  final Booking booking;

  @override
  Widget build(BuildContext context) {
    final step = BookingStatusStyle.of(booking).step;
    final waitingFor = booking.preferredPartner?.name;
    final items = [
      ('Requested', 'Booking #${booking.id}'),
      (
        waitingFor != null && booking.status == BookingStatus.awaitingPartnerResponse
            ? 'Waiting for $waitingFor'
            : 'Matching a partner',
        booking.status == BookingStatus.awaitingPartnerResponse
            ? 'They have up to 30 minutes to reply'
            : 'Nearby partners get 10 minutes to accept',
      ),
      ('Confirmed', null),
      ('Service done', null),
    ];
    return AppCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  children: [
                    _Dot(state: i < step ? 2 : (i == step ? 1 : 0)),
                    if (i < items.length - 1)
                      Container(width: 2, height: 26, color: i < step ? AppColors.iris : AppColors.line),
                  ],
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        items[i].$1,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: i == step ? FontWeight.w800 : (i < step ? FontWeight.w700 : FontWeight.w600),
                          color: i == step ? AppColors.irisDark : (i < step ? AppColors.ink : AppColors.muted),
                        ),
                      ),
                      if (items[i].$2 != null && i <= step)
                        Text(items[i].$2!, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.state});

  /// 0 = todo, 1 = current, 2 = done.
  final int state;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: state == 2 ? AppColors.iris : Colors.white,
        border: Border.all(color: state == 0 ? AppColors.lineStrong : AppColors.iris, width: state == 1 ? 6 : 2),
      ),
      child: state == 2 ? const Icon(Icons.check_rounded, size: 14, color: Colors.white) : null,
    );
  }
}

class _FactsCard extends StatelessWidget {
  const _FactsCard({required this.booking});
  final Booking booking;

  @override
  Widget build(BuildContext context) {
    final b = booking;
    Widget fact(String label, String value) => Column(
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
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: fact('When', Fmt.dateTime(b.scheduledAt))),
              Expanded(child: fact('Duration', Fmt.duration(b.durationMins))),
            ],
          ),
          const SizedBox(height: 14),
          fact('Where', [b.address.addressLine, b.address.city].where((s) => s.isNotEmpty).join(', ')),
          if (b.preferredPartner != null) ...[
            const SizedBox(height: 14),
            fact('Requested partner', b.preferredPartner!.name),
          ],
          if (b.description != null) ...[const SizedBox(height: 14), fact('Notes', b.description!)],
        ],
      ),
    );
  }
}

class _CancelBar extends ConsumerStatefulWidget {
  const _CancelBar({required this.booking});
  final Booking booking;

  @override
  ConsumerState<_CancelBar> createState() => _CancelBarState();
}

class _CancelBarState extends ConsumerState<_CancelBar> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    return BottomActionBar(
      border: false,
      child: SecondaryButton(
        label: 'Cancel booking',
        color: AppColors.coralText,
        loading: _busy,
        onPressed: () async {
          final ok = await confirmAction(
            context,
            title: 'Cancel this booking?',
            message: 'Any open offers are closed and nobody will be able to accept it.',
            confirmLabel: 'Cancel booking',
            destructive: true,
          );
          if (!ok || !context.mounted) return;
          setState(() => _busy = true);
          await _run(context, ref, widget.booking.id, (c) => c.cancel(), 'Booking cancelled');
          if (mounted) setState(() => _busy = false);
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// No partner found: wait longer or cancel
// ---------------------------------------------------------------------------

class _SearchDecisionView extends ConsumerStatefulWidget {
  const _SearchDecisionView({required this.booking});
  final Booking booking;

  @override
  ConsumerState<_SearchDecisionView> createState() => _SearchDecisionViewState();
}

class _SearchDecisionViewState extends ConsumerState<_SearchDecisionView> {
  static const _options = [15, 30, 60, 120];
  int _minutes = 30;
  bool _busy = false;

  Future<void> _act(Future<void> Function(BookingDetailController c) action, String done) async {
    setState(() => _busy = true);
    await _run(context, ref, widget.booking.id, action, done);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.booking;
    final style = BookingStatusStyle.of(b);
    final top = MediaQuery.paddingOf(context).top;
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () => _refresh(context, ref, b.id),
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            Container(
              padding: EdgeInsets.fromLTRB(20, top + 12, 20, 28),
              decoration: const BoxDecoration(
                color: AppColors.coralTint,
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      const BackBox(),
                      Expanded(
                        child: Text(
                          'Booking #${b.id} · ${ServiceVisual.of(b.service).label}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                        ),
                      ),
                      const SizedBox(width: 44),
                    ],
                  ),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      if (b.decisionDeadlineAt != null)
                        CountdownRing(
                          deadline: b.decisionDeadlineAt!,
                          total: const Duration(minutes: 30),
                          onExpired: () => _refresh(context, ref, b.id),
                        ),
                      const SizedBox(width: 18),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              style.title,
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.4,
                                height: 1.25,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              style.message,
                              style: const TextStyle(fontSize: 14, color: AppColors.muted, height: 1.5),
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
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
              child: AppCard(
                radius: 22,
                borderColor: AppColors.iris,
                borderWidth: 1.5,
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        IconTile(icon: Icons.radar_rounded),
                        SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Search wider, up to 50 km',
                                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                              ),
                              Text(
                                'One last try, for as long as you choose',
                                style: TextStyle(fontSize: 13, color: AppColors.muted),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    const Text('Keep searching for', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        for (var i = 0; i < _options.length; i++) ...[
                          if (i > 0) const SizedBox(width: 8),
                          Expanded(
                            child: _MinuteChoice(
                              label: Fmt.duration(_options[i]),
                              selected: _minutes == _options[i],
                              onTap: _busy ? null : () => setState(() => _minutes = _options[i]),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 16),
                    PrimaryButton(
                      label: 'Keep searching for ${Fmt.duration(_minutes)}',
                      loading: _busy,
                      height: 52,
                      onPressed: () => _act((c) => c.waitForSearch(_minutes), 'Searching for $_minutes more minutes'),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
              child: SecondaryButton(
                label: 'Cancel this booking',
                color: AppColors.coralText,
                height: 52,
                onPressed: _busy
                    ? null
                    : () async {
                        final ok = await confirmAction(
                          context,
                          title: 'Cancel this booking?',
                          message: 'We will stop searching for a partner.',
                          confirmLabel: 'Cancel booking',
                          destructive: true,
                        );
                        if (ok) await _act((c) => c.cancelSearch(), 'Booking cancelled');
                      },
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 22, 20, 28),
              child: InfoNote(
                "If you don't choose before the timer ends, this request expires. You can always book again.",
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MinuteChoice extends StatelessWidget {
  const _MinuteChoice({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? AppColors.irisTint : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: selected ? AppColors.iris : AppColors.line, width: 1.5),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              color: selected ? AppColors.irisDark : AppColors.ink,
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Preferred partner unavailable: another partner, or cancel
// ---------------------------------------------------------------------------

class _PreferredDecisionView extends ConsumerStatefulWidget {
  const _PreferredDecisionView({required this.booking});
  final Booking booking;

  @override
  ConsumerState<_PreferredDecisionView> createState() => _PreferredDecisionViewState();
}

class _PreferredDecisionViewState extends ConsumerState<_PreferredDecisionView> {
  bool _busy = false;

  Future<void> _act(Future<void> Function(BookingDetailController c) action, String done) async {
    setState(() => _busy = true);
    await _run(context, ref, widget.booking.id, action, done);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.booking;
    final name = b.preferredPartner?.name ?? 'Your partner';
    final v = ServiceVisual.of(b.service);
    return Scaffold(
      appBar: TopBar(
        title: '',
        trailing: b.decisionDeadlineAt == null
            ? null
            : CountdownChip(
                deadline: b.decisionDeadlineAt!,
                suffix: 'to decide',
                onExpired: () => _refresh(context, ref, b.id),
              ),
      ),
      body: RefreshIndicator(
        onRefresh: () => _refresh(context, ref, b.id),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
          children: [
            Center(
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  InitialsAvatar(name, size: 92),
                  Positioned(
                    right: -4,
                    bottom: -4,
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppColors.coral,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.mist, width: 4),
                      ),
                      child: const Icon(Icons.close_rounded, size: 18, color: AppColors.ink),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text(
              "$name can't take this one",
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: -0.5),
            ),
            const SizedBox(height: 8),
            Text(
              "They're not available for ${Fmt.dateTime(b.scheduledAt)}. We can find another verified "
              '${v.label.toLowerCase()} for the same time.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 15, color: AppColors.muted, height: 1.5),
            ),
            const SizedBox(height: 26),
            AppCard(
              color: AppColors.iris,
              borderColor: Colors.transparent,
              onTap: _busy ? null : () => _act((c) => c.chooseOtherPartner(), 'Finding another partner'),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: _busy
                        ? const Padding(
                            padding: EdgeInsets.all(12),
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.person_search_outlined, color: Colors.white),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Find another partner',
                          style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700),
                        ),
                        Text('Same time and address', style: TextStyle(color: Color(0xD9FFFFFF), fontSize: 13)),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: Colors.white),
                ],
              ),
            ),
            const SizedBox(height: 10),
            AppCard(
              borderWidth: 1.5,
              onTap: _busy
                  ? null
                  : () async {
                      final ok = await confirmAction(
                        context,
                        title: 'Cancel this booking?',
                        message: 'Your request will be closed.',
                        confirmLabel: 'Cancel booking',
                        destructive: true,
                      );
                      if (ok) await _act((c) => c.cancelPreferred(), 'Booking cancelled');
                    },
              child: Row(
                children: [
                  const IconTile(icon: Icons.close_rounded, tone: Tone.coral),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Cancel booking', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                        Text(
                          'You can book ${name.split(' ').first} again later',
                          style: const TextStyle(fontSize: 13, color: AppColors.muted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 26),
            AppCard(
              child: Row(
                children: [
                  ServiceIcon(b.service, size: 40),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${v.label} · Booking #${b.id}',
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                        ),
                        Text(
                          '${Fmt.dateTime(b.scheduledAt)} · ${b.address.addressLine}',
                          style: const TextStyle(fontSize: 13, color: AppColors.muted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Confirmed / in progress: map + partner
// ---------------------------------------------------------------------------

class _ConfirmedView extends ConsumerWidget {
  const _ConfirmedView({required this.booking});
  final Booking booking;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final b = booking;
    final style = BookingStatusStyle.of(b);
    final top = MediaQuery.paddingOf(context).top;
    final address = ref.watch(addressesProvider).value?.where((a) => a.id == b.addressId).firstOrNull;
    final home = address == null ? null : LatLng(address.latitude, address.longitude);
    final partner = (b.partner?.lat != null && b.partner?.lng != null) ? LatLng(b.partner!.lat!, b.partner!.lng!) : null;
    final center = home ?? partner;
    final working = b.status == BookingStatus.inProgress;

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () => _refresh(context, ref, b.id),
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            SizedBox(
              height: 270 + top,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: center == null
                        ? Container(color: AppColors.mapGround)
                        : StaticMap(
                            center: center,
                            place: home,
                            person: partner,
                            personLabel: b.partner?.name ?? '',
                            zoom: home != null && partner != null ? 13 : 15,
                          ),
                  ),
                  Positioned(
                    left: 20,
                    right: 20,
                    top: top + 12,
                    child: Row(
                      children: [
                        const BackBox(),
                        const Spacer(),
                        if (partner != null)
                          Container(
                            height: 44,
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(100)),
                            child: Row(
                              children: [
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: const BoxDecoration(color: AppColors.mint, shape: BoxShape.circle),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  '${b.partner!.name.split(' ').first}\'s last location',
                                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Transform.translate(
              offset: const Offset(0, -26),
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
                decoration: const BoxDecoration(
                  color: AppColors.mist,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: working ? AppColors.iris : AppColors.mint,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            working ? Icons.handyman_outlined : Icons.check_rounded,
                            size: 18,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          working ? 'In progress' : 'Confirmed',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: working ? AppColors.irisDark : AppColors.mintText,
                          ),
                        ),
                        const Spacer(),
                        const _LiveChip(onDark: false),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      style.title,
                      style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -0.6),
                    ),
                    const SizedBox(height: 4),
                    Text(style.message, style: const TextStyle(fontSize: 15, color: AppColors.muted)),
                    if (b.partner != null) ...[
                      const SizedBox(height: 18),
                      AppCard(
                        child: Row(
                          children: [
                            InitialsAvatar(b.partner!.name, size: 54),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    b.partner!.name,
                                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                                  ),
                                  Text(
                                    '${ServiceVisual.of(b.service).label} · your partner',
                                    style: const TextStyle(fontSize: 13, color: AppColors.muted),
                                  ),
                                ],
                              ),
                            ),
                            const Pill(label: 'Verified', tone: Tone.mint),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    AppCard(
                      child: Column(
                        children: [
                          _IconRow(
                            icon: Icons.location_on_outlined,
                            title: b.address.addressLine,
                            subtitle: [
                              [b.address.doorNo, b.address.street].where((s) => s.isNotEmpty).join(', '),
                              b.address.city,
                            ].where((s) => s.isNotEmpty).join(', '),
                          ),
                          if (b.description != null) ...[
                            const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Divider()),
                            _IconRow(icon: Icons.notes_rounded, title: b.description!),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    const InfoNote('Need to change or cancel? Confirmed bookings are handled by our support team.'),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IconRow extends StatelessWidget {
  const _IconRow({required this.icon, required this.title, this.subtitle});
  final IconData icon;
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: AppColors.muted),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(fontSize: 14, fontWeight: subtitle == null ? FontWeight.w500 : FontWeight.w700),
              ),
              if (subtitle != null && subtitle!.isNotEmpty)
                Text(subtitle!, style: const TextStyle(fontSize: 13, color: AppColors.muted)),
            ],
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Completed / cancelled / expired / nobody available
// ---------------------------------------------------------------------------

class _EndedView extends StatelessWidget {
  const _EndedView({required this.booking, this.completed = false});
  final Booking booking;
  final bool completed;

  @override
  Widget build(BuildContext context) {
    final b = booking;
    final style = BookingStatusStyle.of(b);
    final top = MediaQuery.paddingOf(context).top;
    final bg = completed ? AppColors.mint : AppColors.inkSoft;
    Widget row(String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Text(label, style: const TextStyle(fontSize: 14, color: AppColors.muted)),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
    final partner = b.partner;

    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          Container(
            padding: EdgeInsets.fromLTRB(20, top + 12, 20, 34),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const BackBox(dark: true),
                const SizedBox(height: 18),
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
                  child: Icon(completed ? Icons.check_rounded : style.icon, size: 38, color: bg),
                ),
                const SizedBox(height: 18),
                Text(
                  style.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.7,
                  ),
                ),
                const SizedBox(height: 6),
                Text(style.message, style: TextStyle(color: Colors.white.withValues(alpha: 0.92), fontSize: 15)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
            child: AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Column(
                children: [
                  row('Service', ServiceVisual.of(b.service).label),
                  const Divider(),
                  if (partner != null) ...[row('Partner', partner.name), const Divider()],
                  row('When', Fmt.dateTime(b.scheduledAt)),
                  const Divider(),
                  row('Where', b.address.addressLine),
                ],
              ),
            ),
          ),
          if (completed && partner != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(color: AppColors.irisTint, borderRadius: BorderRadius.circular(22)),
                child: Column(
                  children: [
                    Row(
                      children: [
                        InitialsAvatar(partner.name, size: 48, solid: true),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Happy with ${partner.name.split(' ').first}?',
                                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                              ),
                              const Text(
                                'Book the same partner next time in two taps.',
                                style: TextStyle(fontSize: 13, color: AppColors.muted),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    PrimaryButton(
                      label: 'Book ${partner.name.split(' ').first} again',
                      icon: Icons.replay_rounded,
                      height: 52,
                      onPressed: () => context.push(
                        Routes.bookingForm(
                          serviceId: b.serviceCategoryId,
                          partnerId: partner.id,
                          addressId: b.addressId,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
            child: completed
                ? SecondaryButton(label: 'Back to home', onPressed: () => context.go(Routes.home))
                : PrimaryButton(
                    label: b.status == BookingStatus.partnerNotAvailable
                        ? 'Try a different time'
                        : 'Create a new booking',
                    icon: Icons.add_rounded,
                    onPressed: () =>
                        context.push(Routes.bookingForm(serviceId: b.serviceCategoryId, addressId: b.addressId)),
                  ),
          ),
        ],
      ),
    );
  }
}
