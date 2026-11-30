enum BookingStatus {
  pendingAdminReview('pending_admin_review'),
  searchingPartner('searching_partner'),
  awaitingPartnerResponse('awaiting_partner_response'),
  awaitingCustomerDecision('awaiting_customer_decision'),
  preferredPartnerUnavailable('preferred_partner_unavailable'),
  confirmed('confirmed'),
  inProgress('in_progress'),
  completed('completed'),
  cancelled('cancelled'),
  expired('expired'),
  partnerNotAvailable('partner_not_available'),
  unknown('unknown');

  const BookingStatus(this.wire);
  final String wire;

  static BookingStatus parse(String? s) => values.firstWhere((v) => v.wire == s, orElse: () => BookingStatus.unknown);

  /// No more changes will happen: stop polling.
  bool get isFinal => this == completed || this == cancelled || this == expired || this == partnerNotAvailable;

  /// The customer may cancel until a partner is confirmed.
  bool get isCancellable =>
      this == pendingAdminReview ||
      this == searchingPartner ||
      this == awaitingPartnerResponse ||
      this == awaitingCustomerDecision ||
      this == preferredPartnerUnavailable;

  bool get needsCustomerAction => this == awaitingCustomerDecision || this == preferredPartnerUnavailable;

  bool get isActive => !isFinal && this != unknown;
}

class BookingAddress {
  const BookingAddress({
    required this.addressLine,
    required this.doorNo,
    required this.street,
    required this.city,
    required this.state,
    required this.country,
  });

  final String addressLine;
  final String doorNo;
  final String street;
  final String city;
  final String state;
  final String country;

  String get full => [
    addressLine,
    [doorNo, street].where((s) => s.isNotEmpty).join(', '),
    [city, state].where((s) => s.isNotEmpty).join(', '),
  ].where((s) => s.isNotEmpty).join('\n');
}

class BookingPartner {
  const BookingPartner({required this.id, required this.name, this.lat, this.lng});
  final int id;
  final String name;
  final double? lat;
  final double? lng;
}

class Booking {
  const Booking({
    required this.id,
    required this.status,
    required this.service,
    required this.serviceCategoryId,
    required this.addressId,
    required this.address,
    required this.partner,
    required this.preferredPartner,
    required this.scheduledAt,
    required this.durationMins,
    required this.description,
    required this.decisionDeadlineAt,
    required this.extendedSearchDeadlineAt,
  });

  final int id;
  final BookingStatus status;
  final String service;
  final int serviceCategoryId;
  final int addressId;
  final BookingAddress address;

  /// The partner doing the job; null until someone accepts.
  final BookingPartner? partner;

  /// The partner the customer asked for ("book again").
  final BookingPartner? preferredPartner;

  /// Local time.
  final DateTime scheduledAt;
  final int durationMins;
  final String? description;
  final DateTime? decisionDeadlineAt;
  final DateTime? extendedSearchDeadlineAt;
}

/// "Book again" candidates from `GET /customer/previous_partners`.
class PreviousPartner {
  const PreviousPartner({
    required this.id,
    required this.name,
    required this.availableNow,
    required this.completedBookings,
    required this.services,
  });

  final int id;
  final String name;
  final bool availableNow;
  final int completedBookings;

  /// service_category_id -> service name
  final Map<int, String> services;
}

class BookingDraft {
  const BookingDraft({
    required this.serviceCategoryId,
    required this.addressId,
    required this.scheduledAt,
    required this.durationMins,
    this.description,
    this.preferredPartnerId,
  });

  final int serviceCategoryId;
  final int addressId;
  final DateTime scheduledAt;
  final int durationMins;
  final String? description;
  final int? preferredPartnerId;
}
