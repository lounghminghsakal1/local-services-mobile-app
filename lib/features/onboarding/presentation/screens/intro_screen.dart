import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/storage/session_storage.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/service_visuals.dart';
import '../../../../core/widgets/common.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../../../auth/presentation/widgets/brand_mark.dart';

class _Slide {
  const _Slide(this.title, this.body, this.chip);
  final String title;
  final String body;
  final String chip;
}

const _slides = [
  _Slide(
    'Home help you can trust, booked in a minute',
    'Cooks, maids, electricians, plumbers and painters near you. See exactly who is coming and when.',
    'Live updates, start to finish',
  ),
  _Slide(
    'Pick a time, we find the partner',
    'Choose a service, a slot and your address. Nearby verified partners get your request.',
    'Book your favourite partner again',
  ),
  _Slide(
    'Are you a partner?',
    'Get job offers near you, accept in a tap and build your regular customers.',
    'Offers matched to where you are',
  ),
];

class IntroScreen extends ConsumerStatefulWidget {
  const IntroScreen({super.key});

  @override
  ConsumerState<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends ConsumerState<IntroScreen> {
  final _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _go(String route) async {
    await ref.read(appPrefsProvider).setIntroSeen();
    if (mounted) context.go(route);
  }

  @override
  Widget build(BuildContext context) {
    final slide = _slides[_page];
    return Scaffold(
      body: SafeArea(
        child: FillScroll(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Wordmark(),
                  const Spacer(),
                  TextButton(onPressed: () => _go(Routes.login), child: const Text('Skip')),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 330,
                child: PageView.builder(
                  controller: _controller,
                  itemCount: _slides.length,
                  onPageChanged: (i) => setState(() => _page = i),
                  itemBuilder: (_, i) => _Illustration(index: i, chip: _slides[i].chip),
                ),
              ),
              const SizedBox(height: 28),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: Column(
                  key: ValueKey(_page),
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      slide.title,
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.8,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(slide.body, style: const TextStyle(fontSize: 15, color: AppColors.muted, height: 1.55)),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  for (var i = 0; i < _slides.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      margin: const EdgeInsets.only(right: 6),
                      width: i == _page ? 24 : 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: i == _page ? AppColors.iris : AppColors.lineStrong,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                ],
              ),
              const Spacer(),
              PrimaryButton(label: 'Book a service', onPressed: () => _go(Routes.signupAs(UserRole.customer))),
              const SizedBox(height: 10),
              SecondaryButton(
                label: "I'm a partner",
                icon: Icons.handyman_outlined,
                onPressed: () => _go(Routes.signupAs(UserRole.partner)),
              ),
              const SizedBox(height: 4),
              Center(
                child: TextButton(onPressed: () => _go(Routes.login), child: const Text('I already have an account')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Iris card with a mock "confirmed booking" composition.
class _Illustration extends StatelessWidget {
  const _Illustration({required this.index, required this.chip});
  final int index;
  final String chip;

  @override
  Widget build(BuildContext context) {
    final services = [
      ['plumber', 'electrician', 'cook'],
      ['maid', 'painter', 'plumber'],
      ['electrician', 'plumber', 'painter'],
    ][index];
    final card = [
      ('Ravi Kumar', 'Plumber · 6 years', 'Confirmed', Tone.mint),
      ('Leo', 'Maid · 2 jobs for you', 'Book again', Tone.iris),
      ('New offer', 'Electrician · 1 hr · 4 km', '28:40 left', Tone.coral),
    ][index];

    return Container(
      decoration: BoxDecoration(color: AppColors.iris, borderRadius: BorderRadius.circular(32)),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned(
            right: -90,
            top: -110,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.07), shape: BoxShape.circle),
            ),
          ),
          Positioned(
            left: 22,
            top: 26,
            child: Row(
              children: [
                for (final s in services) ...[
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                    child: Icon(ServiceVisual.of(s).icon, color: ServiceVisual.of(s).color),
                  ),
                  const SizedBox(width: 10),
                ],
              ],
            ),
          ),
          Positioned(
            left: 22,
            right: 22,
            top: 106,
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22)),
              child: Column(
                children: [
                  Row(
                    children: [
                      InitialsAvatar(card.$1, size: 46),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(card.$1, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                            Text(card.$2, style: const TextStyle(fontSize: 13, color: AppColors.muted)),
                          ],
                        ),
                      ),
                      Pill(label: card.$3, tone: card.$4),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Divider(),
                  const SizedBox(height: 12),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Today, 4:00 PM', style: TextStyle(fontSize: 13, color: AppColors.muted)),
                      Text('1 hr', style: TextStyle(fontSize: 13, color: AppColors.muted)),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            left: 22,
            bottom: 24,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(color: AppColors.coral, borderRadius: BorderRadius.circular(100)),
              child: Text(
                chip,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.ink),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
