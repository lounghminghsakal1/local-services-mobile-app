import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/service_visuals.dart';
import '../../../../core/widgets/common.dart';
import '../../../../core/widgets/countdown.dart';
import '../../domain/entities/partner_entities.dart';

/// Status label, tone and icon for an offer (section A4 of the guide).
({String label, Tone tone, IconData icon}) offerBadge(BookingOffer o) {
  if (o.response == OfferResponse.pending) {
    return o.canRespond
        ? (label: 'New offer', tone: Tone.coral, icon: Icons.notifications_active_outlined)
        : (label: 'Expired', tone: Tone.neutral, icon: Icons.timer_off_outlined);
  }
  if (o.response == OfferResponse.accepted) {
    return switch (o.booking.status) {
      'confirmed' => (label: 'Accepted', tone: Tone.mint, icon: Icons.event_available_outlined),
      'in_progress' => (label: 'On the job', tone: Tone.iris, icon: Icons.handyman_outlined),
      'completed' => (label: 'Done', tone: Tone.mint, icon: Icons.task_alt_rounded),
      'cancelled' => (label: 'Cancelled', tone: Tone.neutral, icon: Icons.close_rounded),
      _ => (label: 'Accepted', tone: Tone.mint, icon: Icons.check_circle_outline_rounded),
    };
  }
  return switch (o.response) {
    OfferResponse.rejected => (label: 'Declined', tone: Tone.neutral, icon: Icons.block_rounded),
    OfferResponse.expired => (label: 'Expired', tone: Tone.neutral, icon: Icons.timer_off_outlined),
    OfferResponse.closed => (label: 'Taken', tone: Tone.neutral, icon: Icons.lock_outline_rounded),
    _ => (label: 'Updating', tone: Tone.neutral, icon: Icons.sync_rounded),
  };
}

/// Where the offer came from: "Repeat customer", "Assigned by Mingh", "Nearby · 10 km".
({String label, Tone tone}) offerSource(BookingOffer o) => switch (o.source) {
  OfferSource.preferred => (label: 'Repeat customer', tone: Tone.coral),
  OfferSource.manual => (
    label: o.assignedBy == null ? 'Assigned by our team' : 'Assigned by ${o.assignedBy}',
    tone: Tone.iris,
  ),
  OfferSource.broadcast => (
    label: o.searchRadiusKm == null ? 'Nearby request' : 'Nearby · ${o.searchRadiusKm} km',
    tone: Tone.iris,
  ),
  OfferSource.unknown => (label: 'Job offer', tone: Tone.neutral),
};

/// Offer lifetime per source (guide A6), used to draw how much time is left.
Duration offerWindow(BookingOffer o) {
  if (o.offeredAt != null && o.expiresAt != null) {
    final d = o.expiresAt!.difference(o.offeredAt!);
    if (d > Duration.zero) return d;
  }
  return o.source == OfferSource.preferred ? const Duration(minutes: 30) : const Duration(minutes: 10);
}

class OfferCard extends StatelessWidget {
  const OfferCard({super.key, required this.offer, required this.onTap});
  final BookingOffer offer;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final o = offer;
    final b = o.booking;
    final badge = offerBadge(o);
    final source = offerSource(o);
    final live = o.canRespond && o.expiresAt != null;
    final place = b.customerName == null ? b.city : '${b.customerName} · ${b.address?.addressLine ?? b.city}';

    return AppCard(
      onTap: onTap,
      radius: 22,
      borderColor: live && o.source == OfferSource.preferred ? AppColors.coral : null,
      borderWidth: live && o.source == OfferSource.preferred ? 1.5 : 1,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (live)
                Pill(label: source.label, tone: source.tone, upper: true)
              else
                Pill(label: badge.label, tone: badge.tone),
              const Spacer(),
              if (live)
                CountdownBuilder(
                  deadline: o.expiresAt!,
                  builder: (_, left) => Text(
                    left.isNegative ? 'Time is up' : '${Fmt.countdown(left)} left',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppColors.coralText,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                )
              else if (o.response == OfferResponse.accepted)
                Text(
                  Fmt.day(b.scheduledAt),
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.muted),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              ServiceIcon(b.service, size: 46, faded: !live && o.response != OfferResponse.accepted),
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
                      '${Fmt.dateTime(b.scheduledAt)} · $place',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13, color: AppColors.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (live) ...[
            const SizedBox(height: 12),
            CountdownBuilder(
              deadline: o.expiresAt!,
              builder: (_, left) {
                final f = left.isNegative ? 0.0 : (left.inMilliseconds / offerWindow(o).inMilliseconds).clamp(0.0, 1.0);
                return ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: f,
                    minHeight: 6,
                    backgroundColor: AppColors.chip,
                    color: AppColors.coral,
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}
