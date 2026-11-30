# HomeServe – Mobile App (Flutter): customers + partners

One app, two roles (chosen on the login / signup screen). Admins use the Next.js website.

* **Customer**: book a cook, maid, electrician, plumber or painter, follow the booking live, answer the
  "no partner found" / "your partner is not available" decisions, and book a previous partner again.
* **Partner**: sign up with a location pin, pick services, go online/offline, keep the live
  location fresh, get new offers (polled every 12 s), accept / decline with a countdown, start and complete jobs.

Backend: Rails API in `\\wsl.localhost\Ubuntu-24.04\home\sakal\projects\local_services_bd`
(Swagger UI at `http://localhost:3000/api-docs`).

## Run

```powershell
flutter pub get
flutter run
```

The backend URL comes from `.env` (bundled as an asset):

```
BASE_URL=http://localhost:3000
```

* **Physical Android phone**: keep `localhost` and run `adb reverse tcp:3000 tcp:3000` (re-run after adb reconnects).
* **Android emulator**: `BASE_URL=http://10.0.2.2:3000`.
* **One-off override** without editing `.env`: `flutter run --dart-define=BASE_URL=http://localhost:3001`.

Seeded dev accounts: customer `sakal@example.com` / `Sakal@123`, partner `leo@example.com` / `Leo@123`.

## Design

The UI follows the HomeServe redesign canvas (Claude artifact "HomeServe app redesign").

* Palette (`lib/core/theme/app_theme.dart`): **Iris `#4F3FE0`** (brand, trust), **Coral `#FF7A59`** (attention:
  decisions, timers, new offers), **Mint `#0FA37A`** (good news: confirmed, done, online) on Ink `#17153A` / Mist `#F7F6FB`.
* Type: Plus Jakarta Sans. Partner screens use Ink headers ("partner mode").
* Shared building blocks live in `lib/core/widgets/` (`common.dart`: buttons, cards, pills, TopBar, SegmentedTabs,
  AppNavBar, StepBar, InfoNote; `countdown.dart`: chip + ring; `static_map.dart`: map + pin).

## Architecture

Feature-first clean architecture with Riverpod 3, Dio, go_router and flutter_secure_storage.

```
lib/
  core/            config (.env), Dio client + envelope unwrapping, Failure, secure session storage,
                   router (auth/setup redirects), theme, shared widgets
  features/
    auth/          signup, login, session restore, 401 -> logout
    onboarding/    intro carousel, first-run address setup
    catalog/       service categories (public, cached per app start)
    addresses/     address book, map-pin address form (OpenStreetMap + current location)
    bookings/      create (with "book again"), list, detail with polling + decision panels
    home/ account/ customer shell, home dashboard, profile + logout
    partner/       partner area under /partner: home (online switch, location), jobs
                   (new / my jobs / history), offer detail (accept, decline, start, complete),
                   services, account, first-run services setup
  each feature:    domain (entities, repository interfaces) / data (datasources, models, repo impls) /
                   presentation (providers, screens, widgets)
```

Key behaviours (from the API guide):

* JWT and role stored in Keychain/Keystore; any 401 outside login/signup clears it and returns to login
  (403 = wrong role / not your record, shown as a message).
* A new customer is sent to **setup** to add an address (lat/long from the map pin) before using the app.
* A new partner is sent to **setup** to add at least one service (they get no offers without one).
* Partners send their device location on open, on resume and every 5 min while online
  (the backend ignores locations older than 3 hours); "Set on map" is the fallback.
* Booking detail polls `GET /bookings/{id}` every 7 s until a final status; countdowns use `decision_deadline_at`.
* After a 422 on cancel/decisions the booking is re-fetched so the screen shows the real status.
* Bookings are for **today only** (30-min slots, at least 30 min ahead): the backend dispatches immediately and
  marks the partner busy on accept without looking at `scheduled_at`, and it accepts past times.

## Test

```powershell
flutter analyze
flutter test
```
