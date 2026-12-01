import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/location_service.dart';
import '../../../../core/utils/service_visuals.dart';
import '../../../../core/widgets/common.dart';
import '../../../../core/widgets/countdown.dart';
import '../../../addresses/presentation/widgets/location_picker.dart';
import '../../domain/entities/partner_entities.dart';
import '../providers/partner_providers.dart';
import '../widgets/offer_widgets.dart';

class PartnerHomeScreen extends ConsumerWidget {
  const PartnerHomeScreen({super.key});

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(allOffersProvider);
    await Future.wait([
      ref.read(partnerProfileProvider.notifier).refresh(),
      ref.read(pendingOffersProvider.notifier).refresh().catchError((_) {}),
    ]);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(partnerProfileProvider);
    final pending = ref.watch(pendingOffersProvider).value ?? const <BookingOffer>[];
    final all = ref.watch(allOffersProvider).value ?? const <BookingOffer>[];
    final active = all.where((o) => o.isActiveJob).toList()
      ..sort((a, b) => a.booking.scheduledAt.compareTo(b.booking.scheduledAt));
    final done = all.where((o) => o.isDone).toList()
      ..sort((a, b) => b.booking.scheduledAt.compareTo(a.booking.scheduledAt));

    return Scaffold(
      body: profile.when(
        loading: () => const LoadingView.cards(),
        error: (e, _) => ErrorView(error: e, onRetry: () => ref.invalidate(partnerProfileProvider)),
        data: (p) => RefreshIndicator(
          onRefresh: () => _refresh(ref),
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              _Header(profile: p, jobsDone: done.length),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (p.locationStale) ...[_LocationCard(profile: p), const SizedBox(height: 12)],
                    if (!p.hasActiveService) ...[
                      AppCard(
                        color: AppColors.coralTint,
                        borderColor: Colors.transparent,
                        onTap: () => StatefulNavigationShell.maybeOf(context)?.goBranch(2),
                        child: const Row(
                          children: [
                            IconTile(icon: Icons.handyman_outlined, tone: Tone.coral, solid: true),
                            SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'No services switched on. Turn one on to receive offers.',
                                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                              ),
                            ),
                            Icon(Icons.chevron_right_rounded),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (active.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      SectionTitle(active.length == 1 ? 'Your current job' : 'Your jobs'),
                      for (final o in active) ...[
                        OfferCard(offer: o, onTap: () => context.push(Routes.partnerOffer(o.id))),
                        const SizedBox(height: 10),
                      ],
                    ],
                    if (pending.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      SectionTitle(
                        'New offer',
                        padding: const EdgeInsets.only(bottom: 4),
                        trailing: TextButton(
                          onPressed: () => StatefulNavigationShell.maybeOf(context)?.goBranch(1),
                          child: Text('All offers (${pending.length})'),
                        ),
                      ),
                      _FeaturedOffer(offer: pending.first),
                    ] else if (!p.isOnline) ...[
                      const SizedBox(height: 24),
                      _Break(onGoOnline: () => _setOnline(context, ref, true)),
                    ] else if (active.isEmpty) ...[
                      const SizedBox(height: 8),
                      const InfoNote(
                        'No new offers right now. New ones appear here automatically while you are online.',
                        icon: Icons.radar_rounded,
                      ),
                    ],
                    if (done.isNotEmpty && p.isOnline) ...[
                      const SizedBox(height: 22),
                      const SectionTitle('Recently completed'),
                      _DoneRow(offer: done.first, onTap: () => context.push(Routes.partnerOffer(done.first.id))),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> _setOnline(BuildContext context, WidgetRef ref, bool online) async {
  try {
    await ref.read(partnerProfileProvider.notifier).setOnline(online);
    if (online) {
      ref.read(partnerProfileProvider.notifier).syncDeviceLocation().catchError((_) {});
      ref.invalidate(pendingOffersProvider);
    }
    if (context.mounted) showSnack(context, online ? "You're online" : "You're offline. No new offers.");
  } catch (e) {
    if (context.mounted) showSnack(context, Failure.from(e).message, error: true);
  }
}

class _Header extends ConsumerStatefulWidget {
  const _Header({required this.profile, required this.jobsDone});
  final PartnerProfile profile;
  final int jobsDone;

  @override
  ConsumerState<_Header> createState() => _HeaderState();
}

class _HeaderState extends ConsumerState<_Header> {
  bool _busy = false;

  String get _greeting {
    final h = DateTime.now().hour;
    return h < 12 ? 'Good morning' : (h < 17 ? 'Good afternoon' : 'Good evening');
  }

  String _ago(DateTime? t) {
    if (t == null) return 'Never';
    final d = DateTime.now().difference(t);
    if (d.inMinutes < 1) return 'Just now';
    if (d.inMinutes < 60) return '${d.inMinutes} min ago';
    if (d.inHours < 24) return '${d.inHours} hr ago';
    return '${d.inDays} d ago';
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.profile;
    final online = p.isOnline;
    final top = MediaQuery.paddingOf(context).top;
    final activeServices = p.services.where((s) => s.isActive).length;
    Widget stat(String value, String label, {Color color = Colors.white, double size = 20}) => Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.06), borderRadius: BorderRadius.circular(16)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              maxLines: 1,
              style: TextStyle(color: color, fontSize: size, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 2),
            Text(label, style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 12)),
          ],
        ),
      ),
    );

    return Container(
      padding: EdgeInsets.fromLTRB(20, top + 14, 20, 24),
      decoration: BoxDecoration(
        color: online ? AppColors.ink : AppColors.inkSoft,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_greeting, style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 14)),
                    Text(
                      p.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                      ),
                    ),
                  ],
                ),
              ),
              Semantics(
                button: true,
                label: 'Account',
                child: GestureDetector(
                  onTap: () => StatefulNavigationShell.maybeOf(context)?.goBranch(3),
                  child: InitialsAvatar(p.name, size: 44, tone: Tone.coral, solid: true),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 14, 10, 14),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: online ? AppColors.mint : Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(Icons.power_settings_new_rounded, color: Colors.white),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p.isWorking ? "You're on a job" : (online ? "You're online" : "You're offline"),
                        style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800),
                      ),
                      Text(
                        p.isWorking
                            ? 'Finish it to get new offers'
                            : (online ? 'Getting offers near you' : 'Not getting new offers'),
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 13),
                      ),
                    ],
                  ),
                ),
                if (_busy)
                  const Padding(
                    padding: EdgeInsets.all(14),
                    child: SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    ),
                  )
                else
                  Switch(
                    value: online,
                    trackColor: WidgetStateProperty.resolveWith(
                      (s) => s.contains(WidgetState.selected) ? AppColors.mint : Colors.white.withValues(alpha: 0.25),
                    ),
                    onChanged: (v) async {
                      setState(() => _busy = true);
                      await _setOnline(context, ref, v);
                      if (mounted) setState(() => _busy = false);
                    },
                  ),
              ],
            ),
          ),
          if (online) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                stat('${widget.jobsDone}', 'Jobs done'),
                const SizedBox(width: 8),
                stat('$activeServices', 'Services on'),
                const SizedBox(width: 8),
                stat(
                  _ago(p.locationUpdatedAt),
                  'Location',
                  size: 14,
                  color: p.locationStale ? AppColors.coral : AppColors.mintGlow,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Coral "location is old" card with Update now / Set on map.
class _LocationCard extends ConsumerStatefulWidget {
  const _LocationCard({required this.profile});
  final PartnerProfile profile;

  @override
  ConsumerState<_LocationCard> createState() => _LocationCardState();
}

class _LocationCardState extends ConsumerState<_LocationCard> {
  bool _busy = false;

  Future<void> _useDevice() async {
    setState(() => _busy = true);
    try {
      await ref.read(partnerProfileProvider.notifier).syncDeviceLocation();
      if (mounted) showSnack(context, 'Location updated');
    } on LocationException catch (e) {
      if (mounted) {
        showSnack(context, e.message, error: true);
        await _pickOnMap();
      }
    } catch (e) {
      if (mounted) showSnack(context, Failure.from(e).message, error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pickOnMap() async {
    final p = widget.profile;
    final start = (p.lat != null && p.lng != null) ? LatLng(p.lat!, p.lng!) : const LatLng(17.3850, 78.4867);
    var chosen = start;
    final save = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Set your work location', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            LocationPicker(initial: start, height: 300, pinColor: AppColors.ink, onChanged: (v) => chosen = v),
            const SizedBox(height: 16),
            PrimaryButton(label: 'Save location', color: AppColors.ink, onPressed: () => Navigator.pop(context, true)),
          ],
        ),
      ),
    );
    if (save != true || !mounted) return;
    try {
      await ref.read(partnerProfileProvider.notifier).updateLocation(chosen.latitude, chosen.longitude);
      if (mounted) showSnack(context, 'Location updated');
    } catch (e) {
      if (mounted) showSnack(context, Failure.from(e).message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.profile;
    final age = p.locationUpdatedAt == null
        ? 'Your location is not set'
        : 'Your location is ${DateTime.now().difference(p.locationUpdatedAt!).inHours} hours old';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: AppColors.coralTint, borderRadius: BorderRadius.circular(22)),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const IconTile(icon: Icons.location_off_outlined, tone: Tone.coral, solid: true),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(age, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 2),
                    const Text(
                      'Offers use a live location from the last 3 hours. Update it so customers nearby can find you.',
                      style: TextStyle(fontSize: 13, color: Color(0xFF5E4B44), height: 1.5),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: PrimaryButton(
                  label: 'Update now',
                  height: 46,
                  color: AppColors.ink,
                  loading: _busy,
                  onPressed: _useDevice,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SecondaryButton(label: 'Set on map', height: 46, onPressed: _busy ? null : _pickOnMap),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The newest offer, with quick Decline / View & accept.
class _FeaturedOffer extends ConsumerStatefulWidget {
  const _FeaturedOffer({required this.offer});
  final BookingOffer offer;

  @override
  ConsumerState<_FeaturedOffer> createState() => _FeaturedOfferState();
}

class _FeaturedOfferState extends ConsumerState<_FeaturedOffer> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final o = widget.offer;
    final b = o.booking;
    final source = offerSource(o);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.coral, width: 1.5),
        boxShadow: [
          BoxShadow(color: AppColors.coral.withValues(alpha: 0.15), blurRadius: 24, offset: const Offset(0, 8)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Pill(label: source.label, tone: source.tone, upper: true),
              const Spacer(),
              if (o.expiresAt != null)
                CountdownChip(
                  deadline: o.expiresAt!,
                  suffix: '',
                  onExpired: () => ref.invalidate(pendingOffersProvider),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              ServiceIcon(b.service),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${ServiceVisual.of(b.service).label} · ${Fmt.duration(b.durationMins)}',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                    Text(
                      '${Fmt.dateTime(b.scheduledAt)} · ${b.city}',
                      style: const TextStyle(fontSize: 13, color: AppColors.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (b.description != null) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(color: AppColors.mist, borderRadius: BorderRadius.circular(12)),
              child: Text('"${b.description}"', style: const TextStyle(fontSize: 14, color: AppColors.muted)),
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: SecondaryButton(
                  label: 'Decline',
                  height: 48,
                  loading: _busy,
                  onPressed: () async {
                    final ok = await confirmAction(
                      context,
                      title: 'Decline this offer?',
                      message: "You won't be able to accept it later.",
                      confirmLabel: 'Decline',
                      cancelLabel: 'Back',
                      destructive: true,
                    );
                    if (!ok || !context.mounted) return;
                    setState(() => _busy = true);
                    try {
                      await ref.read(offerDetailProvider(o.id).notifier).reject();
                      if (context.mounted) showSnack(context, 'Offer declined');
                    } catch (e) {
                      if (context.mounted) showSnack(context, Failure.from(e).message, error: true);
                    } finally {
                      if (mounted) setState(() => _busy = false);
                    }
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: PrimaryButton(
                  label: 'View & accept',
                  height: 48,
                  color: AppColors.mint,
                  onPressed: () => context.push(Routes.partnerOffer(o.id)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DoneRow extends StatelessWidget {
  const _DoneRow({required this.offer, required this.onTap});
  final BookingOffer offer;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final b = offer.booking;
    const months = ['JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN', 'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC'];
    return AppCard(
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 52,
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(color: AppColors.mintTint, borderRadius: BorderRadius.circular(14)),
            child: Column(
              children: [
                Text(
                  months[b.scheduledAt.month - 1],
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.mintText),
                ),
                Text(
                  '${b.scheduledAt.day}',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.mintText),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  [ServiceVisual.of(b.service).label, ?b.customerName].join(' · '),
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
                Text(
                  'Done · ${b.address?.addressLine ?? b.city}',
                  style: const TextStyle(fontSize: 13, color: AppColors.muted),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.faint),
        ],
      ),
    );
  }
}

class _Break extends StatelessWidget {
  const _Break({required this.onGoOnline});
  final VoidCallback onGoOnline;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 96,
          height: 96,
          decoration: const BoxDecoration(color: AppColors.fog, shape: BoxShape.circle),
          child: const Icon(Icons.notifications_off_outlined, size: 42, color: AppColors.faint),
        ),
        const SizedBox(height: 18),
        const Text('Taking a break?', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        const Text(
          "Go online when you're ready. Jobs you've already accepted stay on your list.",
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14, color: AppColors.muted, height: 1.5),
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: 180,
          child: PrimaryButton(label: 'Go online', height: 52, color: AppColors.mint, onPressed: onGoOnline),
        ),
      ],
    );
  }
}
