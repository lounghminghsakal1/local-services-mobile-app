import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/account/presentation/screens/account_screen.dart';
import '../../features/addresses/domain/entities/address.dart';
import '../../features/addresses/presentation/screens/address_form_screen.dart';
import '../../features/addresses/presentation/screens/addresses_screen.dart';
import '../../features/auth/domain/entities/app_user.dart';
import '../../features/auth/presentation/providers/auth_controller.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/signup_screen.dart';
import '../../features/auth/presentation/screens/splash_screen.dart';
import '../../features/bookings/presentation/screens/booking_detail_screen.dart';
import '../../features/bookings/presentation/screens/bookings_screen.dart';
import '../../features/bookings/presentation/screens/create_booking_screen.dart';
import '../../features/home/presentation/screens/home_screen.dart';
import '../../features/home/presentation/screens/main_shell.dart';
import '../../features/onboarding/presentation/screens/intro_screen.dart';
import '../../features/onboarding/presentation/screens/setup_screen.dart';
import '../../features/partner/presentation/screens/partner_account_screen.dart';
import '../../features/partner/presentation/screens/partner_home_screen.dart';
import '../../features/partner/presentation/screens/partner_offer_detail_screen.dart';
import '../../features/partner/presentation/screens/partner_offers_screen.dart';
import '../../features/partner/presentation/screens/partner_services_screen.dart';
import '../../features/partner/presentation/screens/partner_setup_screen.dart';
import '../../features/partner/presentation/screens/partner_shell.dart';
import '../storage/session_storage.dart';

abstract final class Routes {
  static const splash = '/splash';
  static const intro = '/intro';
  static const login = '/login';
  static const signup = '/signup';

  // Customer area
  static const setup = '/setup';
  static const home = '/home';
  static const bookings = '/bookings';
  static const account = '/account';
  static const newBooking = '/bookings/new';
  static const addresses = '/addresses';
  static const newAddress = '/addresses/new';

  // Partner (partner) area: everything under /partner
  static const partnerPrefix = '/partner';
  static const partnerSetup = '/partner/setup';
  static const partnerHome = '/partner/home';
  static const partnerOffers = '/partner/jobs';
  static const partnerServices = '/partner/services';
  static const partnerAccount = '/partner/account';

  static String booking(int id) => '/bookings/$id';
  static String editAddress(int id) => '/addresses/$id/edit';
  static String partnerOffer(int id) => '/partner/offers/$id';

  static String loginAs(UserRole role) => role == UserRole.partner ? '$login?as=partner' : login;
  static String signupAs(UserRole role) => role == UserRole.partner ? '$signup?as=partner' : signup;

  /// Booking form, optionally pre-filled ("Book again").
  static String bookingForm({int? serviceId, int? partnerId, int? addressId}) => Uri(
    path: newBooking,
    queryParameters: {
      if (serviceId != null) 'service': '$serviceId',
      if (partnerId != null) 'partner': '$partnerId',
      if (addressId != null) 'address': '$addressId',
    },
  ).toString();
}

const _signedOutRoutes = {Routes.intro, Routes.login, Routes.signup};

UserRole _roleFrom(GoRouterState s) => s.uri.queryParameters['as'] == 'partner' ? UserRole.partner : UserRole.customer;

final _rootKey = GlobalKey<NavigatorState>();

final appRouterProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen(authControllerProvider, (_, _) => refresh.value++);
  ref.onDispose(refresh.dispose);
  final prefs = ref.read(appPrefsProvider);

  return GoRouter(
    navigatorKey: _rootKey,
    initialLocation: Routes.splash,
    refreshListenable: refresh,
    redirect: (context, state) {
      final auth = ref.read(authControllerProvider);
      final loc = state.matchedLocation;

      switch (auth) {
        case AuthUnknown():
          return loc == Routes.splash ? null : Routes.splash;
        case AuthSignedOut():
          if (_signedOutRoutes.contains(loc)) return null;
          return prefs.introSeen ? Routes.login : Routes.intro;
        case AuthSignedIn(needsSetup: true, role: final role):
          final setup = role == UserRole.partner ? Routes.partnerSetup : Routes.setup;
          // Nothing else opens until setup is done.
          return loc == setup ? null : setup;
        case AuthSignedIn(role: final role):
          final inPartnerArea = loc.startsWith(Routes.partnerPrefix);
          final entry = loc == Routes.splash || _signedOutRoutes.contains(loc);
          if (role == UserRole.partner) {
            if (entry || !inPartnerArea || loc == Routes.partnerSetup) return Routes.partnerHome;
          } else {
            if (entry || inPartnerArea || loc == Routes.setup) return Routes.home;
          }
          return null;
      }
    },
    routes: [
      GoRoute(path: Routes.splash, builder: (_, _) => const SplashScreen()),
      GoRoute(path: Routes.intro, builder: (_, _) => const IntroScreen()),
      GoRoute(
        path: Routes.login,
        builder: (_, s) => LoginScreen(initialRole: _roleFrom(s)),
      ),
      GoRoute(
        path: Routes.signup,
        builder: (_, s) => SignupScreen(initialRole: _roleFrom(s)),
      ),

      // ---------------- Customer ----------------
      GoRoute(path: Routes.setup, builder: (_, _) => const SetupScreen()),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => MainShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [GoRoute(path: Routes.home, builder: (_, _) => const HomeScreen())],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: Routes.bookings, builder: (_, _) => const BookingsScreen())],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: Routes.account, builder: (_, _) => const AccountScreen())],
          ),
        ],
      ),
      GoRoute(
        path: Routes.newBooking,
        parentNavigatorKey: _rootKey,
        builder: (_, state) {
          final q = state.uri.queryParameters;
          return CreateBookingScreen(
            initialServiceId: int.tryParse(q['service'] ?? ''),
            initialPartnerId: int.tryParse(q['partner'] ?? ''),
            initialAddressId: int.tryParse(q['address'] ?? ''),
          );
        },
      ),
      GoRoute(
        path: '/bookings/:id',
        parentNavigatorKey: _rootKey,
        builder: (_, state) => BookingDetailScreen(id: int.parse(state.pathParameters['id']!)),
      ),
      GoRoute(path: Routes.addresses, parentNavigatorKey: _rootKey, builder: (_, _) => const AddressesScreen()),
      GoRoute(path: Routes.newAddress, parentNavigatorKey: _rootKey, builder: (_, _) => const AddressFormScreen()),
      GoRoute(
        path: '/addresses/:id/edit',
        parentNavigatorKey: _rootKey,
        builder: (_, state) => AddressFormScreen(
          existing: state.extra is Address ? state.extra as Address : null,
          existingId: int.tryParse(state.pathParameters['id'] ?? ''),
        ),
      ),

      // ---------------- Partner ----------------
      GoRoute(path: Routes.partnerSetup, builder: (_, _) => const PartnerSetupScreen()),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => PartnerShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [GoRoute(path: Routes.partnerHome, builder: (_, _) => const PartnerHomeScreen())],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: Routes.partnerOffers, builder: (_, _) => const PartnerOffersScreen())],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: Routes.partnerServices, builder: (_, _) => const PartnerServicesScreen())],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: Routes.partnerAccount, builder: (_, _) => const PartnerAccountScreen())],
          ),
        ],
      ),
      GoRoute(
        path: '/partner/offers/:id',
        parentNavigatorKey: _rootKey,
        builder: (_, state) => PartnerOfferDetailScreen(id: int.parse(state.pathParameters['id']!)),
      ),
    ],
  );
});
