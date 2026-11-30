import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/service_visuals.dart';
import '../../../../core/widgets/common.dart';
import '../../../addresses/domain/entities/address.dart';
import '../../../addresses/presentation/providers/address_providers.dart';
import '../../../catalog/domain/entities/service_category.dart';
import '../../../catalog/presentation/providers/catalog_providers.dart';
import '../../data/repositories/booking_repository_impl.dart';
import '../../domain/entities/booking.dart';
import '../providers/booking_providers.dart';

const _durations = [30, 60, 120, 180];
const _firstSlotHour = 7;
const _lastSlotHour = 21; // last slot starts at 21:00
const _slotStepMins = 30;
const _minLeadMins = 30;

/// Two steps from the design: 1) service, partner, address, notes; 2) time today, duration.
///
/// Bookings are for **today only**: the backend matches partners, runs offer timers and marks the
/// partner busy as soon as the booking is dispatched, without looking at `scheduled_at`, so a
/// booking days ahead would block its partner until then.
class CreateBookingScreen extends ConsumerStatefulWidget {
  const CreateBookingScreen({super.key, this.initialServiceId, this.initialPartnerId, this.initialAddressId});

  final int? initialServiceId;
  final int? initialPartnerId;
  final int? initialAddressId;

  @override
  ConsumerState<CreateBookingScreen> createState() => _CreateBookingScreenState();
}

class _CreateBookingScreenState extends ConsumerState<CreateBookingScreen> {
  int _step = 0;
  late int? _serviceId = widget.initialServiceId;
  late int? _partnerId = widget.initialPartnerId;
  late int? _addressId = widget.initialAddressId;
  DateTime? _slot;
  int _duration = 60;
  final _notes = TextEditingController();
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  /// Today's slots every 30 minutes, 7:00 to 21:00.
  static List<DateTime> _todaySlots() {
    final now = DateTime.now();
    return [
      for (var m = _firstSlotHour * 60; m <= _lastSlotHour * 60; m += _slotStepMins)
        DateTime(now.year, now.month, now.day, m ~/ 60, m % 60),
    ];
  }

  /// Today, and at least 30 minutes from now (the server accepts any time, so the app enforces it).
  static bool _slotAvailable(DateTime slot) {
    final now = DateTime.now();
    return DateUtils.isSameDay(slot, now) && slot.isAfter(now.add(const Duration(minutes: _minLeadMins)));
  }

  Future<void> _addAddress() async {
    final created = await context.push<Address>(Routes.newAddress);
    if (created != null && mounted) setState(() => _addressId = created.id);
  }

  void _next() {
    final missing = <String>[if (_serviceId == null) 'a service', if (_addressId == null) 'an address'];
    if (missing.isNotEmpty) {
      setState(() => _error = 'Please choose ${missing.join(' and ')}.');
      return;
    }
    setState(() {
      _error = null;
      _step = 1;
    });
  }

  void _back() {
    if (_step == 1) {
      setState(() {
        _step = 0;
        _error = null;
      });
    } else {
      context.pop();
    }
  }

  Future<void> _submit() async {
    if (_slot == null) {
      setState(() => _error = 'Please choose a time.');
      return;
    }
    if (!_slotAvailable(_slot!)) {
      setState(() {
        _error = 'That time has passed. Please pick a later time today.';
        _slot = null;
      });
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final booking = await ref
          .read(bookingRepositoryProvider)
          .create(
            BookingDraft(
              serviceCategoryId: _serviceId!,
              addressId: _addressId!,
              scheduledAt: _slot!,
              durationMins: _duration,
              description: _notes.text,
              preferredPartnerId: _partnerId,
            ),
          );
      ref.read(bookingsProvider.notifier).upsert(booking);
      if (!mounted) return;
      showSnack(context, 'Booking requested');
      context.pushReplacement(Routes.booking(booking.id));
    } catch (e) {
      final f = Failure.from(e);
      if (!mounted) return;
      setState(
        () => _error = f.isNotFound ? 'That service or address no longer exists. Please choose again.' : f.message,
      );
      if (f.isNotFound) {
        ref.invalidate(serviceCategoriesProvider);
        ref.invalidate(addressesProvider);
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = ref.watch(serviceCategoriesProvider);
    final addresses = ref.watch(addressesProvider);

    final list = addresses.value;
    if (_addressId == null && list != null && list.isNotEmpty) _addressId = list.first.id;

    final category = categories.value?.where((c) => c.id == _serviceId).firstOrNull;
    final address = list?.where((a) => a.id == _addressId).firstOrNull;

    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        appBar: TopBar(
          title: _partnerId != null ? 'Book again' : 'New booking',
          subtitle: _step == 0 ? 'Step 1 of 2 · What and where' : 'Step 2 of 2 · When',
          onBack: _back,
        ),
        body: categories.when(
          loading: () => const LoadingView(),
          error: (e, _) => ErrorView(error: e, onRetry: () => ref.invalidate(serviceCategoriesProvider)),
          data: (cats) => Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                child: StepBar(count: 2, done: _step + 1),
              ),
              Expanded(child: _step == 0 ? _stepOne(cats, addresses) : _stepTwo()),
            ],
          ),
        ),
        bottomNavigationBar: _step == 0
            ? BottomActionBar(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_error != null) ...[ErrorBanner(_error!), const SizedBox(height: 10)],
                    PrimaryButton(label: 'Next: pick a time', icon: Icons.arrow_forward_rounded, onPressed: _next),
                  ],
                ),
              )
            : BottomActionBar(
                rounded: true,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_error != null) ...[ErrorBanner(_error!), const SizedBox(height: 10)],
                    if (category != null) ...[
                      Row(
                        children: [
                          ServiceIcon(category.name, size: 44),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _slot == null
                                      ? ServiceVisual.of(category.name).label
                                      : '${ServiceVisual.of(category.name).label} · ${Fmt.dateTime(_slot!)}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                                ),
                                Text(
                                  '${Fmt.duration(_duration)} · ${address?.addressLine ?? ''}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 13, color: AppColors.muted),
                                ),
                              ],
                            ),
                          ),
                          if (category.minPrice != null)
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                const Text('from', style: TextStyle(fontSize: 12, color: AppColors.muted)),
                                Text(
                                  Fmt.money(category.minPrice),
                                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                                ),
                              ],
                            ),
                        ],
                      ),
                      const SizedBox(height: 14),
                    ],
                    PrimaryButton(
                      label: _partnerId != null ? 'Request this partner' : 'Request booking',
                      loading: _submitting,
                      onPressed: _submit,
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _stepOne(List<ServiceCategory> cats, AsyncValue<List<Address>> addresses) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
      children: [
        const _Heading('Service'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final c in cats)
              _Choice(
                selected: c.id == _serviceId,
                label: c.id == _serviceId && c.minPrice != null
                    ? '${ServiceVisual.of(c.name).label} · ${Fmt.money(c.minPrice)}+'
                    : ServiceVisual.of(c.name).label,
                onTap: () => setState(() {
                  _serviceId = c.id;
                  _error = null;
                }),
              ),
          ],
        ),
        const SizedBox(height: 26),
        const _Heading('Who should come?'),
        _PartnerPicker(
          serviceId: _serviceId,
          selectedId: _partnerId,
          onSelected: (id) => setState(() => _partnerId = id),
        ),
        const SizedBox(height: 26),
        _Heading(
          'Where?',
          trailing: TextButton(onPressed: _addAddress, child: const Text('+ New address')),
        ),
        addresses.when(
          loading: () => const Padding(padding: EdgeInsets.all(24), child: LoadingView()),
          error: (e, _) => ErrorView(error: e, onRetry: () => ref.invalidate(addressesProvider)),
          data: (list) => list.isEmpty
              ? _RadioCard(
                  selected: false,
                  onTap: _addAddress,
                  leading: const IconTile(icon: Icons.add_location_alt_outlined, size: 42),
                  title: 'Add your first address',
                  subtitle: 'Partners use the pin to find you',
                )
              : Column(
                  children: [
                    for (final a in list) ...[
                      _RadioCard(
                        selected: a.id == _addressId,
                        onTap: () => setState(() => _addressId = a.id),
                        leading: IconTile(
                          icon: a.isDefault ? Icons.home_outlined : Icons.location_on_outlined,
                          size: 42,
                          tone: a.id == _addressId ? Tone.iris : Tone.neutral,
                        ),
                        title: a.addressLine,
                        subtitle: a.firstLine,
                      ),
                      const SizedBox(height: 10),
                    ],
                  ],
                ),
        ),
        const SizedBox(height: 16),
        const _Heading("What's the problem?", note: '(optional)'),
        TextField(
          controller: _notes,
          minLines: 3,
          maxLines: 5,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(hintText: 'e.g. Kitchen sink is leaking under the cabinet'),
        ),
      ],
    );
  }

  Widget _stepTwo() {
    final now = DateTime.now();
    final slots = _todaySlots().where(_slotAvailable).toList();
    final groups = <String, List<DateTime>>{
      'MORNING': slots.where((s) => s.hour < 12).toList(),
      'AFTERNOON': slots.where((s) => s.hour >= 12 && s.hour < 17).toList(),
      'EVENING': slots.where((s) => s.hour >= 17).toList(),
    }..removeWhere((_, v) => v.isEmpty);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
      children: [
        const _Heading('Day'),
        AppCard(
          radius: 18,
          padding: const EdgeInsets.all(14),
          color: AppColors.irisWash,
          borderColor: AppColors.iris,
          borderWidth: 1.5,
          child: Row(
            children: [
              const IconTile(icon: Icons.today_outlined, size: 42, tone: Tone.iris),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Today · ${DateFormat('EEE, d MMM').format(now)}',
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                    ),
                    const Text(
                      'Bookings are for today only, so we can match a partner right away.',
                      style: TextStyle(fontSize: 13, color: AppColors.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        const _Heading('Time'),
        if (groups.isEmpty)
          const InfoNote(
            "No more times left today. Bookings open again tomorrow from 7:00 am.",
            icon: Icons.event_busy_outlined,
          ),
        for (final g in groups.entries) ...[
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 8),
            child: Text(
              g.key,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.muted,
                letterSpacing: 0.6,
              ),
            ),
          ),
          GridView.count(
            crossAxisCount: 4,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 1.75,
            children: [
              for (final s in g.value)
                _Choice(
                  selected: s == _slot,
                  label: DateFormat('h:mm a').format(s).toLowerCase(),
                  square: true,
                  onTap: () => setState(() {
                    _slot = s;
                    _error = null;
                  }),
                ),
            ],
          ),
          const SizedBox(height: 8),
        ],
        const SizedBox(height: 14),
        const _Heading('How long?'),
        Row(
          children: [
            for (var i = 0; i < _durations.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: _Choice(
                  selected: _duration == _durations[i],
                  label: Fmt.duration(_durations[i]),
                  square: true,
                  onTap: () => setState(() => _duration = _durations[i]),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text, {this.trailing, this.note});
  final String text;
  final Widget? trailing;
  final String? note;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Expanded(
            child: Text.rich(
              TextSpan(
                text: text,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                children: [
                  if (note != null)
                    TextSpan(
                      text: ' $note',
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.muted),
                    ),
                ],
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Pill chip (service) or rounded square (time / duration).
class _Choice extends StatelessWidget {
  const _Choice({required this.selected, required this.label, required this.onTap, this.square = false});
  final bool selected;
  final String label;
  final VoidCallback onTap;
  final bool square;

  @override
  Widget build(BuildContext context) {
    final filled = selected && !square;
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          height: 44,
          padding: EdgeInsets.symmetric(horizontal: square ? 4 : 14),
          alignment: square ? Alignment.center : null,
          decoration: BoxDecoration(
            color: filled ? AppColors.iris : (selected ? AppColors.irisTint : Colors.white),
            borderRadius: BorderRadius.circular(square ? 12 : 100),
            border: Border.all(color: selected ? AppColors.iris : AppColors.line, width: 1.5),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (filled) ...[const Icon(Icons.check_rounded, size: 16, color: Colors.white), const SizedBox(width: 6)],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    color: filled ? Colors.white : (selected ? AppColors.irisDark : AppColors.ink),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Best available nearby" or a partner who worked for you before.
class _PartnerPicker extends ConsumerWidget {
  const _PartnerPicker({required this.serviceId, required this.selectedId, required this.onSelected});

  /// Null until a service is chosen: then all previous partners are listed.
  final int? serviceId;
  final int? selectedId;
  final ValueChanged<int?> onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final partners = ref.watch(previousPartnersProvider(serviceId));
    final list = partners.value ?? const <PreviousPartner>[];

    // A preselected partner who doesn't offer this service is dropped.
    if (selectedId != null && partners.hasValue && !list.any((p) => p.id == selectedId)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => onSelected(null));
    }

    return Column(
      children: [
        _RadioCard(
          selected: selectedId == null,
          onTap: () => onSelected(null),
          leading: IconTile(icon: Icons.groups_outlined, size: 42, tone: selectedId == null ? Tone.iris : Tone.neutral),
          title: 'Best available nearby',
          subtitle: 'We match you with a verified partner',
        ),
        if (partners.isLoading)
          const Padding(padding: EdgeInsets.all(12), child: LinearProgressIndicator())
        else
          for (final p in list) ...[
            const SizedBox(height: 10),
            _RadioCard(
              selected: selectedId == p.id,
              enabled: p.availableNow,
              onTap: () => onSelected(p.id),
              leading: InitialsAvatar(p.name, size: 42, tone: p.availableNow ? Tone.iris : Tone.neutral),
              title: p.name,
              badge: p.availableNow ? const Pill(label: 'Available', tone: Tone.mint) : null,
              subtitle: p.availableNow
                  ? 'Worked for you ${p.completedBookings == 1 ? 'once' : '${p.completedBookings} times'} · replies in 30 min'
                  : 'Busy or unavailable right now',
            ),
          ],
      ],
    );
  }
}

class _RadioCard extends StatelessWidget {
  const _RadioCard({
    required this.selected,
    required this.onTap,
    required this.leading,
    required this.title,
    required this.subtitle,
    this.enabled = true,
    this.badge,
  });

  final bool selected;
  final bool enabled;
  final VoidCallback onTap;
  final Widget leading;
  final String title;
  final String subtitle;
  final Widget? badge;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1 : 0.5,
      child: Semantics(
        selected: selected,
        child: AppCard(
          onTap: enabled ? onTap : null,
          radius: 18,
          padding: const EdgeInsets.all(14),
          color: selected ? AppColors.irisWash : Colors.white,
          borderColor: selected ? AppColors.iris : AppColors.line,
          borderWidth: 1.5,
          child: Row(
            children: [
              leading,
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                          ),
                        ),
                        if (badge != null) ...[const SizedBox(width: 6), badge!],
                      ],
                    ),
                    Text(subtitle, style: const TextStyle(fontSize: 13, color: AppColors.muted)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white,
                  border: Border.all(color: selected ? AppColors.iris : AppColors.lineStrong, width: selected ? 6 : 2),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
