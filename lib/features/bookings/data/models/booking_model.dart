import '../../../../core/utils/formatters.dart';
import '../../domain/entities/booking.dart';

abstract final class BookingModel {
  static Booking fromJson(Map<String, dynamic> j) {
    final addr = (j['address'] as Map?)?.cast<String, dynamic>() ?? const {};
    return Booking(
      id: parseInt(j['id']),
      status: BookingStatus.parse(j['status']?.toString()),
      service: (j['service'] ?? '').toString(),
      serviceCategoryId: parseInt(j['service_category_id']),
      addressId: parseInt(j['address_id']),
      address: BookingAddress(
        addressLine: (addr['address_line'] ?? '').toString(),
        doorNo: (addr['door_no'] ?? '').toString(),
        street: (addr['street'] ?? '').toString(),
        city: (addr['city'] ?? '').toString(),
        state: (addr['state'] ?? '').toString(),
        country: (addr['country'] ?? '').toString(),
      ),
      partner: _partner(j['partner']),
      preferredPartner: _partner(j['preferred_partner']),
      scheduledAt: parseDate(j['scheduled_at']) ?? DateTime.now(),
      durationMins: parseInt(j['duration_mins']),
      description: (j['description']?.toString().trim().isEmpty ?? true) ? null : j['description'].toString(),
      decisionDeadlineAt: parseDate(j['decision_deadline_at']),
      extendedSearchDeadlineAt: parseDate(j['extended_search_deadline_at']),
    );
  }

  static BookingPartner? _partner(dynamic raw) {
    if (raw is! Map) return null;
    return BookingPartner(
      id: parseInt(raw['id']),
      name: (raw['partner_name'] ?? 'Partner').toString(),
      lat: parseDouble(raw['partner_current_lat']),
      lng: parseDouble(raw['partner_current_long']),
    );
  }

  static Map<String, dynamic> draftToJson(BookingDraft d) => {
    'service_category_id': d.serviceCategoryId,
    'address_id': d.addressId,
    'scheduled_at': d.scheduledAt.toUtc().toIso8601String(),
    'duration_mins': d.durationMins,
    if (d.description != null && d.description!.trim().isNotEmpty) 'description': d.description!.trim(),
    'preferred_partner_id': ?d.preferredPartnerId,
  };

  static PreviousPartner partnerFromJson(Map<String, dynamic> j) => PreviousPartner(
    id: parseInt(j['id']),
    name: (j['partner_name'] ?? 'Partner').toString(),
    availableNow: j['available_now'] == true,
    completedBookings: parseInt(j['completed_bookings']),
    services: {
      for (final s in (j['services'] as List? ?? const []))
        if (s is Map) parseInt(s['service_category_id']): (s['service'] ?? '').toString(),
    },
  );
}
