import 'package:flutter_test/flutter_test.dart';
import 'package:local_services_customer_app/features/auth/data/models/session_model.dart';
import 'package:local_services_customer_app/features/auth/domain/entities/app_user.dart';
import 'package:local_services_customer_app/features/partner/data/models/partner_models.dart';
import 'package:local_services_customer_app/features/partner/domain/entities/partner_entities.dart';

Map<String, dynamic> _offer({
  String response = 'pending',
  String status = 'awaiting_partner_response',
  DateTime? expires,
  bool accepted = false,
}) => {
  'id': 7,
  'booking_id': 12,
  'partner': {'id': 1, 'partner_name': 'Leo', 'current_lat': '17.4126', 'current_long': '78.4482'},
  'response': response,
  'assigned_by': null,
  'source': 'preferred',
  'offered_at': '2026-11-29T05:00:00.000Z',
  'expires_at': (expires ?? DateTime.now().add(const Duration(minutes: 20))).toUtc().toIso8601String(),
  'search_radius_km': null,
  'responded_at': null,
  'booking': {
    'id': 12,
    'status': status,
    'service': 'plumber',
    'scheduled_at': '2026-12-05T04:30:00.000Z',
    'duration_mins': 60,
    'description': 'Same leak again',
    'city': 'Hyderabad',
    if (accepted) 'customer_name': 'Sakal',
    if (accepted)
      'address': {
        'address_line': 'Flat 101',
        'door_no': '100',
        'street': 'Main Rd',
        'city': 'Hyderabad',
        'state': 'Telangana',
        'country': 'India',
      },
  },
};

void main() {
  test('partner session keeps role and partner_id', () {
    final s = SessionModel.fromJson({
      'token': 't',
      'user': {'id': 5, 'name': 'Leo', 'email': 'leo@example.com', 'role': 'partner'},
      'partner_id': 1,
    }, UserRole.partner);
    expect(s.user.role, UserRole.partner);
    expect(s.user.profileId, 1);
    final restored = SessionModel.userFromJson(SessionModel.userToJson(s.user));
    expect(restored.role, UserRole.partner);
    expect(restored.profileId, 1);
  });

  test('sessions saved before roles existed restore as customers', () {
    final u = SessionModel.userFromJson({'id': 3, 'name': 'Sakal', 'email': 's@x.com', 'customer_id': 3});
    expect(u.role, UserRole.customer);
    expect(u.profileId, 3);
  });

  test('pending offer in time can be accepted; customer details hidden', () {
    final o = PartnerModels.offer(_offer());
    expect(o.source, OfferSource.preferred);
    expect(o.canRespond, isTrue);
    expect(o.booking.customerName, isNull);
    expect(o.booking.address, isNull);
  });

  test('pending offer past expires_at cannot be accepted', () {
    final o = PartnerModels.offer(_offer(expires: DateTime.now().subtract(const Duration(minutes: 1))));
    expect(o.canRespond, isFalse);
  });

  test('accepted offer walks confirmed -> in_progress -> completed', () {
    final confirmed = PartnerModels.offer(_offer(response: 'accepted', status: 'confirmed', accepted: true));
    expect(confirmed.canStart, isTrue);
    expect(confirmed.booking.customerName, 'Sakal');
    expect(confirmed.booking.address?.city, 'Hyderabad');

    final working = PartnerModels.offer(_offer(response: 'accepted', status: 'in_progress', accepted: true));
    expect(working.canComplete, isTrue);
    expect(working.isActiveJob, isTrue);

    final done = PartnerModels.offer(_offer(response: 'accepted', status: 'completed', accepted: true));
    expect(done.isDone, isTrue);
    expect(done.isActiveJob, isFalse);
  });

  test('profile parses strings and flags stale location', () {
    final p = PartnerModels.profile({
      'id': 1,
      'partner_name': 'Leo',
      'email': 'leo@example.com',
      'status': 'active',
      'is_currently_working': false,
      'available_now': true,
      'current_lat': '17.4126',
      'current_long': '78.4482',
      'location_updated_at': DateTime.now().subtract(const Duration(hours: 4)).toUtc().toIso8601String(),
      'services': [
        {'id': 1, 'service_category_id': 4, 'service': 'plumber', 'experience': '4 years', 'is_active': true},
      ],
    });
    expect(p.isOnline, isTrue);
    expect(p.lat, closeTo(17.4126, 1e-9));
    expect(p.locationStale, isTrue);
    expect(p.hasActiveService, isTrue);
  });
}
