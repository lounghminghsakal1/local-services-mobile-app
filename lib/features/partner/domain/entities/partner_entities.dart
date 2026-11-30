/// A service the partner offers (they only get offers for active ones).
class PartnerService {
  const PartnerService({
    required this.id,
    required this.serviceCategoryId,
    required this.service,
    required this.experience,
    required this.isActive,
  });

  final int id;
  final int serviceCategoryId;

  /// cook, maid, electrician, plumber or painter.
  final String service;
  final String? experience;
  final bool isActive;
}

class PartnerProfile {
  const PartnerProfile({
    required this.id,
    required this.name,
    required this.email,
    required this.isOnline,
    required this.isWorking,
    required this.availableNow,
    required this.lat,
    required this.lng,
    required this.locationUpdatedAt,
    required this.services,
  });

  final int id;
  final String name;
  final String email;

  /// `status == active`: the online/offline switch.
  final bool isOnline;

  /// On an accepted job; can't accept another until it is completed.
  final bool isWorking;
  final bool availableNow;
  final double? lat;
  final double? lng;
  final DateTime? locationUpdatedAt;
  final List<PartnerService> services;

  /// The backend only uses a live location younger than 3 hours for matching.
  bool get locationStale =>
      locationUpdatedAt == null || DateTime.now().difference(locationUpdatedAt!) > const Duration(hours: 3);

  bool get hasActiveService => services.any((s) => s.isActive);
}

enum OfferResponse {
  pending('pending'),
  accepted('accepted'),
  rejected('rejected'),
  expired('expired'),
  closed('closed'),
  unknown('unknown');

  const OfferResponse(this.wire);
  final String wire;

  static OfferResponse parse(String? s) => values.firstWhere((v) => v.wire == s, orElse: () => OfferResponse.unknown);
}

enum OfferSource {
  manual('manual'),
  broadcast('broadcast'),
  preferred('preferred'),
  unknown('unknown');

  const OfferSource(this.wire);
  final String wire;

  static OfferSource parse(String? s) => values.firstWhere((v) => v.wire == s, orElse: () => OfferSource.unknown);
}

class OfferAddress {
  const OfferAddress({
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

  /// One line for a maps search.
  String get searchQuery => [doorNo, street, addressLine, city, state, country].where((s) => s.isNotEmpty).join(', ');
}

/// What the partner sees of the booking. Customer name and address
/// only arrive after this partner accepts.
class OfferBooking {
  const OfferBooking({
    required this.id,
    required this.status,
    required this.service,
    required this.scheduledAt,
    required this.durationMins,
    required this.description,
    required this.city,
    required this.customerName,
    required this.address,
  });

  final int id;

  /// Booking status wire value (awaiting_partner_response, confirmed, in_progress, ...).
  final String status;
  final String service;
  final DateTime scheduledAt;
  final int durationMins;
  final String? description;
  final String city;
  final String? customerName;
  final OfferAddress? address;
}

class BookingOffer {
  const BookingOffer({
    required this.id,
    required this.bookingId,
    required this.response,
    required this.source,
    required this.assignedBy,
    required this.offeredAt,
    required this.expiresAt,
    required this.searchRadiusKm,
    required this.respondedAt,
    required this.booking,
  });

  final int id;
  final int bookingId;
  final OfferResponse response;
  final OfferSource source;
  final String? assignedBy;
  final DateTime? offeredAt;
  final DateTime? expiresAt;
  final int? searchRadiusKm;
  final DateTime? respondedAt;
  final OfferBooking booking;

  bool get isExpiredByTime => expiresAt != null && DateTime.now().isAfter(expiresAt!);

  /// Section A4 of the guide: Accept / Reject are shown only in this state.
  bool get canRespond =>
      response == OfferResponse.pending &&
      !isExpiredByTime &&
      (booking.status == 'awaiting_partner_response' || booking.status == 'searching_partner');

  bool get canStart => response == OfferResponse.accepted && booking.status == 'confirmed';
  bool get canComplete => response == OfferResponse.accepted && booking.status == 'in_progress';
  bool get isDone => response == OfferResponse.accepted && booking.status == 'completed';

  /// An accepted job that is not finished yet.
  bool get isActiveJob => canStart || canComplete;
}
