import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/common.dart';
import '../../../bookings/presentation/providers/booking_providers.dart';
import '../../domain/entities/address.dart';
import '../providers/address_providers.dart';

class AddressesScreen extends ConsumerWidget {
  const AddressesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final addresses = ref.watch(addressesProvider);
    // Addresses used by a booking can't be deleted; we say so instead of offering Delete.
    final usedIds = ref.watch(bookingsProvider).value?.map((b) => b.addressId).toSet() ?? const <int>{};

    return Scaffold(
      appBar: const TopBar(title: 'Saved addresses'),
      body: RefreshIndicator(
        onRefresh: () => ref.read(addressesProvider.notifier).refresh(),
        child: addresses.when(
          loading: () => const LoadingView.cards(cards: 3),
          error: (e, _) => ErrorView(error: e, onRetry: () => ref.invalidate(addressesProvider)),
          data: (list) {
            if (list.isEmpty) {
              return ListView(
                children: const [
                  SizedBox(height: 60),
                  EmptyState(
                    icon: Icons.location_on_outlined,
                    title: 'No saved addresses',
                    message: 'Add your first address so partners know where to come.',
                  ),
                ],
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              itemCount: list.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, i) => AddressTile(address: list[i], usedByBooking: usedIds.contains(list[i].id)),
            );
          },
        ),
      ),
      bottomNavigationBar: BottomActionBar(
        border: false,
        child: PrimaryButton(
          label: 'Add new address',
          icon: Icons.add_rounded,
          onPressed: () => context.push(Routes.newAddress),
        ),
      ),
    );
  }
}

class AddressTile extends ConsumerStatefulWidget {
  const AddressTile({super.key, required this.address, required this.usedByBooking});
  final Address address;
  final bool usedByBooking;

  @override
  ConsumerState<AddressTile> createState() => _AddressTileState();
}

class _AddressTileState extends ConsumerState<AddressTile> {
  bool _busy = false;

  Future<void> _run(Future<void> Function() action, String done) async {
    setState(() => _busy = true);
    try {
      await action();
      if (mounted) showSnack(context, done);
    } catch (e) {
      if (mounted) showSnack(context, Failure.from(e).message, error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _action(String label, Tone tone, VoidCallback? onTap) => Material(
    color: tone == Tone.neutral ? AppColors.chip : tone.bg,
    borderRadius: BorderRadius.circular(12),
    child: InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: _busy ? null : onTap,
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: tone == Tone.neutral ? AppColors.ink : tone.fg,
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final a = widget.address;
    final notifier = ref.read(addressesProvider.notifier);
    return AppCard(
      borderColor: a.isDefault ? AppColors.iris : null,
      borderWidth: a.isDefault ? 1.5 : 1,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconTile(
                icon: a.isDefault ? Icons.home_outlined : Icons.location_on_outlined,
                tone: a.isDefault ? Tone.iris : Tone.neutral,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(a.addressLine, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                        if (a.isDefault) const Pill(label: 'Default', tone: Tone.iris, upper: true),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${a.firstLine}\n${a.secondLine}',
                      style: const TextStyle(fontSize: 13, color: AppColors.muted, height: 1.45),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(),
          const SizedBox(height: 12),
          Row(
            children: [
              if (!a.isDefault) ...[
                _action(
                  'Make default',
                  Tone.iris,
                  () => _run(() => notifier.makeDefault(a.id), 'Default address updated'),
                ),
                const SizedBox(width: 8),
              ],
              _action('Edit', Tone.neutral, () => context.push(Routes.editAddress(a.id), extra: a)),
              const Spacer(),
              if (_busy)
                const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
              else if (widget.usedByBooking)
                const Flexible(
                  child: Text(
                    "Used by a booking, can't be deleted",
                    textAlign: TextAlign.right,
                    style: TextStyle(fontSize: 12, color: AppColors.muted),
                  ),
                )
              else
                _action('Delete', Tone.coral, () async {
                  final ok = await confirmAction(
                    context,
                    title: 'Delete this address?',
                    message: '"${a.addressLine}" will be removed from your saved addresses.',
                    confirmLabel: 'Delete',
                    cancelLabel: 'Cancel',
                    destructive: true,
                  );
                  if (ok) await _run(() => notifier.remove(a.id), 'Address deleted');
                }),
            ],
          ),
        ],
      ),
    );
  }
}
