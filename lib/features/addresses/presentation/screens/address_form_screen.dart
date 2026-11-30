import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/common.dart';
import '../../domain/entities/address.dart';
import '../providers/address_providers.dart';
import '../widgets/address_form.dart';

/// Pops with the saved [Address] so callers (e.g. the booking form) can select it.
class AddressFormScreen extends ConsumerWidget {
  const AddressFormScreen({super.key, this.existing, this.existingId});
  final Address? existing;
  final int? existingId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isEdit = existing != null || existingId != null;
    Address? address = existing;

    // Opened by URL without the object: look it up in the address book.
    if (address == null && existingId != null) {
      final list = ref.watch(addressesProvider);
      if (list.isLoading) return const Scaffold(body: LoadingView());
      address = list.value?.where((a) => a.id == existingId).firstOrNull;
      if (address == null) {
        return const Scaffold(
          appBar: TopBar(title: 'Address'),
          body: EmptyState(icon: Icons.location_off_outlined, title: 'Address not found'),
        );
      }
    }

    return Scaffold(
      appBar: TopBar(title: isEdit ? 'Edit address' : 'New address'),
      body: AddressForm(
        existing: address,
        submitLabel: isEdit ? 'Save changes' : 'Save address',
        onSaved: (saved) {
          showSnack(context, isEdit ? 'Address updated' : 'Address added');
          context.pop(saved);
        },
      ),
    );
  }
}
