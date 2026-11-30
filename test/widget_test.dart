import 'package:flutter_test/flutter_test.dart';
import 'package:local_services_customer_app/core/error/failure.dart';
import 'package:local_services_customer_app/features/bookings/data/models/booking_model.dart';
import 'package:local_services_customer_app/features/bookings/domain/entities/booking.dart';

void main() {
  test('parses a booking from the API envelope data', () {
    final b = BookingModel.fromJson({
      'id': 12,
      'status': 'preferred_partner_unavailable',
      'service': 'plumber',
      'service_category_id': 4,
      'address_id': 1,
      'customer_name': 'Sakal',
      'address': {
        'address_line': 'Flat 101',
        'door_no': '100',
        'street': 'Main Rd',
        'city': 'Hyderabad',
        'state': 'Telangana',
        'country': 'India',
      },
      'partner': null,
      'preferred_partner': {'id': 1, 'partner_name': 'Leo'},
      'scheduled_at': '2026-12-05T04:30:00.000Z',
      'duration_mins': 60,
      'description': 'Same leak again',
      'decision_deadline_at': '2026-11-29T06:10:00.000Z',
      'extended_search_deadline_at': null,
    });
    expect(b.status, BookingStatus.preferredPartnerUnavailable);
    expect(b.status.needsCustomerAction, isTrue);
    expect(b.status.isCancellable, isTrue);
    expect(b.preferredPartner?.name, 'Leo');
    expect(b.partner, isNull);
    expect(b.scheduledAt.toUtc(), DateTime.utc(2026, 12, 5, 4, 30));
  });

  test('final statuses stop polling', () {
    for (final s in ['completed', 'cancelled', 'expired', 'partner_not_available']) {
      expect(BookingStatus.parse(s).isFinal, isTrue, reason: s);
    }
    expect(BookingStatus.parse('confirmed').isCancellable, isFalse);
  });

  test('draft sends UTC time and optional preferred partner', () {
    final json = BookingModel.draftToJson(
      BookingDraft(
        serviceCategoryId: 4,
        addressId: 1,
        scheduledAt: DateTime.utc(2026, 12, 5, 4, 30),
        durationMins: 60,
        preferredPartnerId: 1,
      ),
    );
    expect(json['scheduled_at'], '2026-12-05T04:30:00.000Z');
    expect(json['preferred_partner_id'], 1);
    expect(json.containsKey('description'), isFalse);
  });

  test('validation messages are split by field, longest prefix first', () {
    const f = Failure(
      FailureKind.validation,
      '',
      messages: [
        "Password confirmation doesn't match Password",
        'Password is too short (minimum is 8 characters)',
        'Email has already been taken',
        'Something else',
      ],
    );
    final m = f.fieldErrors({
      'password': 'Password',
      'password_confirmation': 'Password confirmation',
      'email': 'Email',
    });
    expect(m['password_confirmation'], "Password confirmation doesn't match Password");
    expect(m['password'], 'Password is too short (minimum is 8 characters)');
    expect(m['email'], 'Email has already been taken');
    expect(m[''], 'Something else');
  });
}
