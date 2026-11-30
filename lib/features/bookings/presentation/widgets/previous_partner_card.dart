import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/service_visuals.dart';
import '../../../../core/widgets/common.dart';
import '../../domain/entities/booking.dart';

/// "Book again" card on the home screen.
class PreviousPartnerCard extends StatelessWidget {
  const PreviousPartnerCard({super.key, required this.partner, required this.onBook});
  final PreviousPartner partner;
  final VoidCallback onBook;

  @override
  Widget build(BuildContext context) {
    final p = partner;
    final services = p.services.values.map((s) => ServiceVisual.of(s).label).join(', ');
    final jobs = '${p.completedBookings} job${p.completedBookings == 1 ? '' : 's'} for you';
    return Opacity(
      opacity: p.availableNow ? 1 : 0.6,
      child: AppCard(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                InitialsAvatar(p.name, size: 40, tone: p.availableNow ? Tone.iris : Tone.neutral),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                      ),
                      Text(
                        p.availableNow ? '$services · $jobs' : '$services · busy right now',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, color: AppColors.muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              height: 40,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 40),
                  padding: EdgeInsets.zero,
                  backgroundColor: AppColors.irisTint,
                  foregroundColor: AppColors.irisDark,
                  disabledBackgroundColor: AppColors.neutralTint,
                  disabledForegroundColor: AppColors.muted,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                ),
                onPressed: p.availableNow ? onBook : null,
                child: Text(p.availableNow ? 'Book ${p.name.split(' ').first}' : 'Unavailable'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
