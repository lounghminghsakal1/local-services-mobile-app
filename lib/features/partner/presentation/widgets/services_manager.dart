import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/service_visuals.dart';
import '../../../../core/widgets/common.dart';
import '../../../catalog/domain/entities/service_category.dart';
import '../../../catalog/presentation/providers/catalog_providers.dart';
import '../../domain/entities/partner_entities.dart';
import '../providers/partner_providers.dart';

/// "My services": a partner only receives offers for services listed here and switched on.
/// [setupMode] = first-run picker (check cards with inline experience).
class ServicesManager extends ConsumerWidget {
  const ServicesManager({
    super.key,
    this.padding = const EdgeInsets.fromLTRB(20, 8, 20, 32),
    this.header,
    this.setupMode = false,
  });

  final EdgeInsetsGeometry padding;
  final Widget? header;
  final bool setupMode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final services = ref.watch(partnerServicesProvider);
    final categories = ref.watch(serviceCategoriesProvider);

    if (services.isLoading && !services.hasValue || categories.isLoading && !categories.hasValue) {
      return const LoadingView();
    }
    if (services.hasError && !services.hasValue) {
      return ErrorView(error: services.error!, onRetry: () => ref.invalidate(partnerServicesProvider));
    }
    if (categories.hasError && !categories.hasValue) {
      return ErrorView(error: categories.error!, onRetry: () => ref.invalidate(serviceCategoriesProvider));
    }

    final mine = services.value!;
    final cats = categories.value!;
    final taken = mine.map((s) => s.serviceCategoryId).toSet();
    final available = cats.where((c) => !taken.contains(c.id)).toList();
    double? priceOf(int categoryId) => cats.where((c) => c.id == categoryId).firstOrNull?.minPrice;

    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(partnerServicesProvider),
      child: ListView(
        padding: padding,
        children: [
          ?header,
          if (!setupMode) const SizedBox(height: 4),
          for (final s in mine) ...[
            setupMode
                ? _SetupServiceCard(service: s, minPrice: priceOf(s.serviceCategoryId))
                : _ServiceTile(service: s),
            const SizedBox(height: 10),
          ],
          if (mine.isEmpty && !setupMode)
            const InfoNote('Add at least one service below. You only get offers for these.', tone: Tone.coral),
          if (available.isNotEmpty) ...[
            SizedBox(height: setupMode ? 2 : 20),
            if (!setupMode) const SectionTitle('Add a service'),
            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: setupMode ? 1.1 : 0.98,
              children: [for (final c in available) _AddTile(category: c, showPrice: !setupMode)],
            ),
          ],
        ],
      ),
    );
  }
}

/// Address-book style row: icon, experience, on/off switch, menu.
class _ServiceTile extends ConsumerStatefulWidget {
  const _ServiceTile({required this.service});
  final PartnerService service;

  @override
  ConsumerState<_ServiceTile> createState() => _ServiceTileState();
}

class _ServiceTileState extends ConsumerState<_ServiceTile> {
  bool _busy = false;

  Future<void> _run(Future<void> Function() action, [String? done]) async {
    setState(() => _busy = true);
    try {
      await action();
      if (mounted && done != null) showSnack(context, done);
    } catch (e) {
      if (mounted) showSnack(context, Failure.from(e).message, error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.service;
    final v = ServiceVisual.of(s.service);
    final notifier = ref.read(partnerServicesProvider.notifier);

    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
      child: Row(
        children: [
          ServiceIcon(s.service, faded: !s.isActive),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(v.label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                Text(
                  s.isActive ? (s.experience ?? 'No experience added') : 'Paused · no new offers',
                  style: const TextStyle(fontSize: 13, color: AppColors.muted),
                ),
              ],
            ),
          ),
          if (_busy)
            const Padding(
              padding: EdgeInsets.all(14),
              child: SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2)),
            )
          else
            Switch(
              value: s.isActive,
              onChanged: (on) =>
                  _run(() => notifier.edit(s.id, isActive: on), on ? '${v.label} is on' : '${v.label} paused'),
            ),
          PopupMenuButton<String>(
            enabled: !_busy,
            tooltip: 'More options for ${v.label}',
            icon: const Icon(Icons.more_vert_rounded, color: AppColors.muted),
            onSelected: (a) async {
              if (a == 'edit') {
                final exp = await askExperience(context, v.label, initial: s.experience);
                if (exp != null) await _run(() => notifier.edit(s.id, experience: exp), 'Experience updated');
              } else {
                final ok = await confirmAction(
                  context,
                  title: 'Remove ${v.label}?',
                  message: 'You will stop getting new ${v.label.toLowerCase()} offers. Jobs you accepted continue.',
                  confirmLabel: 'Remove',
                  cancelLabel: 'Keep',
                  destructive: true,
                );
                if (ok) await _run(() => notifier.remove(s.id), '${v.label} removed');
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'edit', child: Text('Edit experience')),
              PopupMenuItem(
                value: 'remove',
                child: Text('Remove', style: TextStyle(color: AppColors.coralText)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// First-run card: checked service with an inline experience field (saved on submit / focus loss).
class _SetupServiceCard extends ConsumerStatefulWidget {
  const _SetupServiceCard({required this.service, required this.minPrice});
  final PartnerService service;
  final double? minPrice;

  @override
  ConsumerState<_SetupServiceCard> createState() => _SetupServiceCardState();
}

class _SetupServiceCardState extends ConsumerState<_SetupServiceCard> {
  late final _exp = TextEditingController(text: widget.service.experience);
  final _focus = FocusNode();
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (!_focus.hasFocus) _saveExperience();
    });
  }

  @override
  void dispose() {
    _exp.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _saveExperience() async {
    final text = _exp.text.trim();
    if (text == (widget.service.experience ?? '')) return;
    try {
      await ref.read(partnerServicesProvider.notifier).edit(widget.service.id, experience: text);
    } catch (e) {
      if (mounted) showSnack(context, Failure.from(e).message, error: true);
    }
  }

  Future<void> _remove() async {
    setState(() => _busy = true);
    try {
      await ref.read(partnerServicesProvider.notifier).remove(widget.service.id);
    } catch (e) {
      if (mounted) showSnack(context, Failure.from(e).message, error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.service;
    final v = ServiceVisual.of(s.service);
    return AppCard(
      padding: const EdgeInsets.all(14),
      borderColor: AppColors.iris,
      borderWidth: 1.5,
      child: Column(
        children: [
          Row(
            children: [
              ServiceIcon(s.service, size: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(v.label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                    if (widget.minPrice != null)
                      Text(
                        'Customers pay from ${Fmt.money(widget.minPrice)}',
                        style: const TextStyle(fontSize: 12, color: AppColors.muted),
                      ),
                  ],
                ),
              ),
              Semantics(
                button: true,
                label: 'Remove ${v.label}',
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: _busy ? null : _remove,
                  child: Padding(
                    padding: const EdgeInsets.all(9),
                    child: Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(color: AppColors.iris, borderRadius: BorderRadius.circular(8)),
                      child: _busy
                          ? const Padding(
                              padding: EdgeInsets.all(5),
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : const Icon(Icons.check_rounded, size: 18, color: Colors.white),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _exp,
            focusNode: _focus,
            maxLength: 100,
            textCapitalization: TextCapitalization.sentences,
            onSubmitted: (_) => _saveExperience(),
            decoration: const InputDecoration(
              hintText: 'Experience (optional), e.g. 6 years, residential',
              counterText: '',
              fillColor: AppColors.mist,
              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 13),
            ),
          ),
        ],
      ),
    );
  }
}

class _AddTile extends ConsumerStatefulWidget {
  const _AddTile({required this.category, required this.showPrice});
  final ServiceCategory category;
  final bool showPrice;

  @override
  ConsumerState<_AddTile> createState() => _AddTileState();
}

class _AddTileState extends ConsumerState<_AddTile> {
  bool _busy = false;

  Future<void> _add() async {
    final v = ServiceVisual.of(widget.category.name);
    // In the Services tab ask for experience first; in setup it is typed inline afterwards.
    String? exp;
    if (widget.showPrice) {
      exp = await askExperience(context, v.label);
      if (exp == null || !mounted) return;
    }
    setState(() => _busy = true);
    try {
      await ref.read(partnerServicesProvider.notifier).add(widget.category.id, experience: exp);
      if (mounted) showSnack(context, '${v.label} added');
    } catch (e) {
      if (mounted) showSnack(context, Failure.from(e).message, error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.category;
    final v = ServiceVisual.of(c.name);
    return Semantics(
      button: true,
      label: 'Add ${v.label}',
      excludeSemantics: true,
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.lineStrong, width: 1.5),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: _busy ? null : _add,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(color: v.tint, borderRadius: BorderRadius.circular(12)),
                child: _busy
                    ? const Padding(padding: EdgeInsets.all(10), child: CircularProgressIndicator(strokeWidth: 2))
                    : Icon(v.icon, size: 20, color: v.color),
              ),
              const SizedBox(height: 6),
              Text('+ ${v.label}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
              if (widget.showPrice && c.minPrice != null)
                Text('from ${Fmt.money(c.minPrice)}', style: const TextStyle(fontSize: 11, color: AppColors.muted)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bottom sheet asking for optional experience text (max 100 chars). Null = cancelled.
Future<String?> askExperience(BuildContext context, String serviceLabel, {String? initial}) {
  final controller = TextEditingController(text: initial);
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    builder: (context) => Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.viewInsetsOf(context).bottom + 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(serviceLabel, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          const Text(
            'How much experience do you have? (optional)',
            style: TextStyle(fontSize: 14, color: AppColors.muted),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: controller,
            autofocus: true,
            maxLength: 100,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(hintText: 'e.g. 4 years, commercial kitchens'),
            onSubmitted: (v) => Navigator.pop(context, v.trim()),
          ),
          const SizedBox(height: 8),
          PrimaryButton(
            label: 'Save',
            color: AppColors.ink,
            onPressed: () => Navigator.pop(context, controller.text.trim()),
          ),
        ],
      ),
    ),
  );
}
