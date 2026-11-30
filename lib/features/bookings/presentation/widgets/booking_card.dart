import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/service_visuals.dart';
import '../../../../core/widgets/common.dart';
import '../../../../core/widgets/countdown.dart';
import '../../domain/entities/booking.dart';
import 'booking_status_style.dart';

class BookingCard extends StatelessWidget {
  const BookingCard({super.key, required this.booking, required this.onTap});
  final Booking booking;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final b = booking;
    final style = BookingStatusStyle.of(b);
    final who = b.partner?.name;
    final needsYou = b.status.needsCustomerAction;

    return AppCard(
      onTap: onTap,
      borderColor: needsYou ? AppColors.coral : null,
      borderWidth: needsYou ? 1.5 : 1,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ServiceIcon(b.service, size: 46, faded: b.status.isFinal && b.status != BookingStatus.completed),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ServiceVisual.of(b.service).label,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${Fmt.day(b.scheduledAt)} · ${Fmt.time(b.scheduledAt)} · ${Fmt.duration(b.durationMins)}',
                      style: const TextStyle(fontSize: 13, color: AppColors.muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Pill(label: style.badge, tone: style.tone),
            ],
          ),
          if (needsYou) ...[
            const SizedBox(height: 14),
            const Divider(),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    b.status == BookingStatus.awaitingCustomerDecision
                        ? 'No one nearby yet. Wait or cancel?'
                        : '${b.preferredPartner?.name ?? 'Your partner'} is unavailable. Choose next step',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.coralText),
                  ),
                ),
                if (b.decisionDeadlineAt != null)
                  CountdownBuilder(
                    deadline: b.decisionDeadlineAt!,
                    builder: (_, left) => Text(
                      left.isNegative ? 'Time is up' : '${Fmt.countdown(left)} left',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: AppColors.coralText,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
              ],
            ),
          ] else if (who != null) ...[
            const SizedBox(height: 14),
            const Divider(),
            const SizedBox(height: 12),
            Row(
              children: [
                InitialsAvatar(who, size: 28),
                const SizedBox(width: 10),
                Text(
                  b.status == BookingStatus.completed ? 'Done by $who' : '$who is coming',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
