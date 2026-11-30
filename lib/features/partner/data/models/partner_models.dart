import '../../../../core/utils/formatters.dart';
import '../../domain/entities/partner_entities.dart';

abstract final class PartnerModels {
  static PartnerService service(Map<String, dynamic> j) => PartnerService(
    id: parseInt(j['id']),
    serviceCategoryId: parseInt(j['service_category_id']),
    service: (j['service'] ?? '').toString(),
    experience: (j['experience']?.toString().trim().isEmpty ?? true) ? null : j['experience'].toString(),
    isActive: j['is_active'] != false,
  );

  static PartnerProfile profile(Map<String, dynamic> j) => PartnerProfile(
    id: parseInt(j['id']),
    name: (j['partner_name'] ?? '').toString(),
    email: (j['email'] ?? '').toString(),
    isOnline: j['status'] == 'active',
    isWorking: j['is_currently_working'] == true,
    availableNow: j['available_now'] == true,
    lat: parseDouble(j['current_lat']),
    lng: parseDouble(j['current_long']),
    locationUpdatedAt: parseDate(j['location_updated_at']),
    services: [
      for (final s in (j['services'] as List? ?? const []))
        if (s is Map) service(s.cast<String, dynamic>()),
    ],
  );

  static BookingOffer offer(Map<String, dynamic> j) {
    final b = (j['booking'] as Map?)?.cast<String, dynamic>() ?? const {};
    final a = (b['address'] as Map?)?.cast<String, dynamic>();
    return BookingOffer(
      id: parseInt(j['id']),
      bookingId: parseInt(j['booking_id']),
      response: OfferResponse.parse(j['response']?.toString()),
      source: OfferSource.parse(j['source']?.toString()),
      assignedBy: j['assigned_by']?.toString(),
      offeredAt: parseDate(j['offered_at']),
      expiresAt: parseDate(j['expires_at']),
      searchRadiusKm: j['search_radius_km'] == null ? null : parseInt(j['search_radius_km']),
      respondedAt: parseDate(j['responded_at']),
      booking: OfferBooking(
        id: parseInt(b['id']),
        status: (b['status'] ?? '').toString(),
        service: (b['service'] ?? '').toString(),
        scheduledAt: parseDate(b['scheduled_at']) ?? DateTime.now(),
        durationMins: parseInt(b['duration_mins']),
        description: (b['description']?.toString().trim().isEmpty ?? true) ? null : b['description'].toString(),
        city: (b['city'] ?? '').toString(),
        customerName: b['customer_name']?.toString(),
        address: a == null
            ? null
            : OfferAddress(
                addressLine: (a['address_line'] ?? '').toString(),
                doorNo: (a['door_no'] ?? '').toString(),
                street: (a['street'] ?? '').toString(),
                city: (a['city'] ?? '').toString(),
                state: (a['state'] ?? '').toString(),
                country: (a['country'] ?? '').toString(),
              ),
      ),
    );
  }
}
