import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/location_service.dart';
import '../../../../core/widgets/common.dart';
import '../../../auth/presentation/widgets/password_field.dart' show FieldLabel;
import '../../domain/entities/address.dart';
import '../providers/address_providers.dart';
import 'location_picker.dart';

/// Hyderabad, used until the device location or an existing address is known.
const _fallbackCenter = LatLng(17.3850, 78.4867);

const _fieldPrefixes = {
  'address_line': 'Address line',
  'door_no': 'Door no',
  'street': 'Street',
  'city': 'City',
  'state': 'State',
  'country': 'Country',
  'latitude': 'Latitude',
  'longitude': 'Longitude',
};

/// Create / edit address. Two layouts from the designs:
/// * [setupMode]: full-bleed map with a sheet (first-run "Where do you need help?").
/// * default: map card + fields (address book).
class AddressForm extends ConsumerStatefulWidget {
  const AddressForm({
    super.key,
    this.existing,
    required this.submitLabel,
    required this.onSaved,
    this.setupMode = false,
    this.title,
    this.mapOverlay,
  });

  final Address? existing;
  final String submitLabel;
  final ValueChanged<Address> onSaved;
  final bool setupMode;

  /// Setup mode: heading inside the sheet.
  final String? title;

  /// Setup mode: widgets drawn over the top of the map (step chip, log out).
  final Widget? mapOverlay;

  @override
  ConsumerState<AddressForm> createState() => _AddressFormState();
}

class _AddressFormState extends ConsumerState<AddressForm> {
  final _form = GlobalKey<FormState>();
  late final _label = TextEditingController(text: widget.existing?.addressLine);
  late final _door = TextEditingController(text: widget.existing?.doorNo);
  late final _street = TextEditingController(text: widget.existing?.street);
  late final _city = TextEditingController(text: widget.existing?.city);
  late final _state = TextEditingController(text: widget.existing?.state);
  late final _country = TextEditingController(text: widget.existing?.country ?? 'India');
  late LatLng _point = widget.existing == null
      ? _fallbackCenter
      : LatLng(widget.existing!.latitude, widget.existing!.longitude);
  late bool _makeDefault = widget.existing?.isDefault ?? false;
  bool _pinMoved = false;
  PlaceGuess? _guess;

  /// Setup mode hides street/city/state until needed.
  bool _showDetails = false;

  /// Values we filled from the map, so we only overwrite our own guesses.
  final Map<TextEditingController, String> _autoFilled = {};

  bool _saving = false;
  String? _error;
  Map<String, String> _fieldErrors = const {};

  bool get _isEdit => widget.existing != null;

  @override
  void dispose() {
    for (final c in [_label, _door, _street, _city, _state, _country]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _onPin(LatLng p) async {
    setState(() {
      _point = p;
      _pinMoved = true;
    });
    final guess = await LocationService.describe(p.latitude, p.longitude);
    if (guess == null || !mounted) return;
    void fill(TextEditingController c, String? value) {
      if (value == null) return;
      final current = c.text.trim();
      if (current.isEmpty || _autoFilled[c] == current || (c == _country && current == 'India')) {
        c.text = value;
        _autoFilled[c] = value;
      }
    }

    final street = [guess.street, guess.area].whereType<String>().join(', ');
    setState(() {
      _guess = guess;
      fill(_street, street.isEmpty ? null : street);
      fill(_city, guess.city);
      fill(_state, guess.state);
      fill(_country, guess.country);
    });
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() => _fieldErrors = const {});
    // Street / city / state must be visible if they still need filling.
    if (widget.setupMode && [_street, _city, _state].any((c) => c.text.trim().isEmpty)) {
      setState(() => _showDetails = true);
      await Future<void>.delayed(Duration.zero);
    }
    if (!_form.currentState!.validate()) return;
    if (!_isEdit && !_pinMoved && mounted) {
      final ok = await confirmAction(
        context,
        title: 'Is the pin in the right place?',
        message: 'Partners use the pin to find you. Move the map so the pin sits on your home, or tap the location button.',
        confirmLabel: 'Yes, save',
        cancelLabel: 'Adjust pin',
      );
      if (!ok) return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final input = AddressInput(
      addressLine: _label.text,
      doorNo: _door.text,
      street: _street.text,
      city: _city.text,
      state: _state.text,
      country: _country.text,
      latitude: _point.latitude,
      longitude: _point.longitude,
      isDefault: _makeDefault ? true : null,
    );
    try {
      final notifier = ref.read(addressesProvider.notifier);
      final saved = _isEdit ? await notifier.edit(widget.existing!.id, input) : await notifier.add(input);
      if (mounted) widget.onSaved(saved);
    } catch (e) {
      final f = Failure.from(e);
      if (!mounted) return;
      if (f.kind == FailureKind.validation && f.messages.isNotEmpty) {
        final byField = f.fieldErrors(_fieldPrefixes);
        final pinError = [byField['latitude'], byField['longitude']].whereType<String>().join('\n');
        setState(() {
          _fieldErrors = byField;
          _showDetails = true;
          final general = [byField[''], if (pinError.isNotEmpty) pinError].whereType<String>().join('\n');
          _error = general.isEmpty ? null : general;
        });
      } else {
        setState(() => _error = f.message);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String? _required(String? v, String what) => (v == null || v.trim().isEmpty) ? 'Enter $what' : null;

  Widget _field(
    String label,
    TextEditingController c, {
    String? key,
    String? hint,
    String? what,
    TextCapitalization caps = TextCapitalization.words,
  }) {
    return FieldLabel(
      label,
      child: TextFormField(
        controller: c,
        textCapitalization: caps,
        textInputAction: TextInputAction.next,
        decoration: InputDecoration(hintText: hint, errorText: key == null ? null : _fieldErrors[key]),
        validator: what == null ? null : (v) => _required(v, what),
      ),
    );
  }

  List<Widget> _detailFields() => [
    _field('Street / area', _street, key: 'street', what: 'the street'),
    const SizedBox(height: 12),
    Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: _field('City', _city, key: 'city', what: 'the city'),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _field('State', _state, key: 'state', what: 'the state'),
        ),
      ],
    ),
  ];

  Widget _doorAndLabel() => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SizedBox(
        width: 104,
        child: _field('Door no.', _door, key: 'door_no', hint: '100', what: 'door no.'),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: _field(
          'Flat / building',
          _label,
          key: 'address_line',
          hint: 'Flat 101, Lake View',
          what: 'the flat or building',
          caps: TextCapitalization.sentences,
        ),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) => widget.setupMode ? _setupLayout(context) : _formLayout(context);

  // ---------------- First-run setup: full-bleed map + sheet ----------------
  Widget _setupLayout(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final g = _guess;
    final detected = g == null
        ? null
        : (
            title: [g.street, g.area].whereType<String>().firstOrNull ?? g.city ?? 'Pinned location',
            sub: [g.city, g.state].whereType<String>().join(', '),
          );

    return Form(
      key: _form,
      child: Column(
        children: [
          Expanded(
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Stack(
                    children: [
                      LocationPicker(
                        initial: _point,
                        onChanged: _onPin,
                        autoLocate: true,
                        height: 330 + top,
                        radius: 0,
                        showHint: false,
                        controlsBottomPadding: 44,
                      ),
                      if (widget.mapOverlay != null)
                        Positioned(left: 20, right: 20, top: top + 12, child: widget.mapOverlay!),
                    ],
                  ),
                ),
                SliverToBoxAdapter(
                  child: Transform.translate(
                    offset: const Offset(0, -28),
                    child: Container(
                      decoration: const BoxDecoration(
                        color: AppColors.mist,
                        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                      ),
                      padding: const EdgeInsets.fromLTRB(24, 26, 24, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (widget.title != null)
                            Text(
                              widget.title!,
                              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: -0.5),
                            ),
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppColors.irisTint,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.location_on_outlined, color: AppColors.iris),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        detected?.title ?? 'Move the map to your home',
                                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                                      ),
                                      Text(
                                        detected == null || detected.sub.isEmpty
                                            ? 'Pin: ${_point.latitude.toStringAsFixed(5)}, ${_point.longitude.toStringAsFixed(5)}'
                                            : detected.sub,
                                        style: const TextStyle(fontSize: 13, color: AppColors.muted),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          if (_error != null) ...[ErrorBanner(_error!), const SizedBox(height: 12)],
                          _doorAndLabel(),
                          const SizedBox(height: 10),
                          if (_showDetails) ...[
                            const SizedBox(height: 4),
                            ..._detailFields(),
                          ] else
                            Row(
                              children: [
                                const Expanded(
                                  child: Text(
                                    'Street, city and state come from the pin.',
                                    style: TextStyle(fontSize: 13, color: AppColors.muted, height: 1.5),
                                  ),
                                ),
                                TextButton(
                                  onPressed: () => setState(() => _showDetails = true),
                                  child: const Text('Edit'),
                                ),
                              ],
                            ),
                          const SizedBox(height: 8),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          BottomActionBar(
            border: false,
            child: PrimaryButton(label: widget.submitLabel, loading: _saving, onPressed: _submit),
          ),
        ],
      ),
    );
  }

  // ---------------- Address book: map card + fields ----------------
  Widget _formLayout(BuildContext context) {
    final wasDefault = widget.existing?.isDefault ?? false;
    return Form(
      key: _form,
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: [
                LocationPicker(
                  initial: _point,
                  onChanged: _onPin,
                  autoLocate: !_isEdit,
                  height: 190,
                  locateLabel: true,
                ),
                const SizedBox(height: 18),
                if (_error != null) ...[ErrorBanner(_error!), const SizedBox(height: 12)],
                _field(
                  'Flat / building / landmark',
                  _label,
                  key: 'address_line',
                  hint: "e.g. Mom's place, Kondapur",
                  what: 'the address line',
                  caps: TextCapitalization.sentences,
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 100,
                      child: _field('Door no.', _door, key: 'door_no', what: 'door no.'),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _field('Street / area', _street, key: 'street', what: 'the street'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _field('City', _city, key: 'city', what: 'the city'),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _field('State', _state, key: 'state', what: 'the state'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                MergeSemantics(
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                    title: const Text(
                      'Make this my default',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      wasDefault
                          ? 'This is your default. Pick another address to change it.'
                          : 'Used first when you book',
                      style: const TextStyle(fontSize: 12, color: AppColors.muted),
                    ),
                    trailing: Switch(
                      value: _makeDefault,
                      onChanged: wasDefault ? null : (v) => setState(() => _makeDefault = v),
                    ),
                  ),
                ),
              ],
            ),
          ),
          BottomActionBar(
            border: false,
            child: PrimaryButton(label: widget.submitLabel, loading: _saving, onPressed: _submit),
          ),
        ],
      ),
    );
  }
}
