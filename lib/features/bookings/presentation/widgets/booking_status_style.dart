import 'package:flutter/material.dart';

import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/service_visuals.dart';
import '../../../../core/widgets/common.dart';
import '../../domain/entities/booking.dart';

/// Copy, tone and icon for each booking status (section 4 of the API guide).
/// Tones follow the palette: Iris = in progress, Coral = needs you, Mint = good news.
class BookingStatusStyle {
  const BookingStatusStyle({
    required this.badge,
    required this.title,
    required this.message,
    required this.tone,
    required this.icon,
    required this.step,
  });

  final String badge;
  final String title;
  final String message;
  final Tone tone;
  final IconData icon;

  /// Timeline step: 0 requested, 1 matching, 2 confirmed, 3 in progress, 4 done. -1 = ended.
  final int step;

  static BookingStatusStyle of(Booking b) {
    final preferred = b.preferredPartner?.name;
    final service = ServiceVisual.of(b.service).label.toLowerCase();
    switch (b.status) {
      case BookingStatus.pendingAdminReview:
        return BookingStatusStyle(
          badge: 'Finding a partner',
          title: 'Finding your $service',
          message: 'Our team is matching you with a verified partner nearby. This page updates by itself.',
          tone: Tone.iris,
          icon: Icons.manage_search_rounded,
          step: 1,
        );
      case BookingStatus.searchingPartner:
        final until = b.extendedSearchDeadlineAt;
        return BookingStatusStyle(
          badge: 'Finding a partner',
          title: 'Finding your $service',
          message: until != null
              ? 'Searching up to 50 km until ${Fmt.time(until)}. This page updates by itself.'
              : 'Offered to partners near you. This page updates by itself.',
          tone: Tone.iris,
          icon: Icons.radar_rounded,
          step: 1,
        );
      case BookingStatus.awaitingPartnerResponse:
        return BookingStatusStyle(
          badge: 'Awaiting reply',
          title: preferred != null ? 'Waiting for $preferred' : 'Waiting for confirmation',
          message: preferred != null
              ? '$preferred has up to 30 minutes to confirm your booking.'
              : 'A partner was assigned and is confirming the job.',
          tone: Tone.iris,
          icon: Icons.hourglass_top_rounded,
          step: 1,
        );
      case BookingStatus.awaitingCustomerDecision:
        return BookingStatusStyle(
          badge: 'Action needed',
          title: 'No $service accepted yet',
          message: 'We tried partners within 10 and 20 km. Want us to keep looking?',
          tone: Tone.coral,
          icon: Icons.priority_high_rounded,
          step: 1,
        );
      case BookingStatus.preferredPartnerUnavailable:
        return BookingStatusStyle(
          badge: 'Action needed',
          title: "${preferred ?? 'Your partner'} can't take this one",
          message: 'We can find another verified partner for the same time.',
          tone: Tone.coral,
          icon: Icons.person_off_outlined,
          step: 1,
        );
      case BookingStatus.confirmed:
        return BookingStatusStyle(
          badge: 'Confirmed',
          title: '${b.partner?.name ?? 'Your partner'} is coming ${Fmt.day(b.scheduledAt).toLowerCase()}',
          message: '${Fmt.dateTime(b.scheduledAt)} · ${Fmt.duration(b.durationMins)}',
          tone: Tone.mint,
          icon: Icons.verified_outlined,
          step: 2,
        );
      case BookingStatus.inProgress:
        return BookingStatusStyle(
          badge: 'In progress',
          title: '${b.partner?.name ?? 'Your partner'} is working on it',
          message: 'Service started · ${Fmt.duration(b.durationMins)} planned',
          tone: Tone.iris,
          icon: Icons.handyman_outlined,
          step: 3,
        );
      case BookingStatus.completed:
        return BookingStatusStyle(
          badge: 'Completed',
          title: 'All done!',
          message: '${b.partner?.name ?? 'Your partner'} finished your $service job on ${Fmt.day(b.scheduledAt)}.',
          tone: Tone.mint,
          icon: Icons.task_alt_rounded,
          step: 4,
        );
      case BookingStatus.cancelled:
        return const BookingStatusStyle(
          badge: 'Cancelled',
          title: 'Booking cancelled',
          message: 'This booking was cancelled. You can book again anytime.',
          tone: Tone.neutral,
          icon: Icons.close_rounded,
          step: -1,
        );
      case BookingStatus.expired:
        return const BookingStatusStyle(
          badge: 'Expired',
          title: 'Request expired',
          message: "There was no answer in time, so the request expired. You can book again.",
          tone: Tone.neutral,
          icon: Icons.timer_off_outlined,
          step: -1,
        );
      case BookingStatus.partnerNotAvailable:
        return const BookingStatusStyle(
          badge: 'No partner found',
          title: 'No partner could be found',
          message: 'Nobody was available for this slot. Try a different time.',
          tone: Tone.neutral,
          icon: Icons.event_busy_outlined,
          step: -1,
        );
      case BookingStatus.unknown:
        return const BookingStatusStyle(
          badge: 'Updating',
          title: 'Status updating',
          message: 'Pull down to refresh.',
          tone: Tone.neutral,
          icon: Icons.sync_rounded,
          step: 0,
        );
    }
  }
}
