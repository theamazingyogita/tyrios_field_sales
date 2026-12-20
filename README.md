# TYRIOS Field Sales Lite

An offline-capable CRM app for field sales reps, built as a Flutter monorepo with Melos and Dart pub
workspaces.

## Setup and running

### Requirements

- Flutter stable (Dart 3.10 or newer)
- Xcode and CocoaPods for iOS, Android Studio or the Android SDK for Android

### Install

```bash
git clone <repo-url>
cd tyrios_field_sales
flutter pub get
```

`flutter pub get` at the root resolves the whole workspace: the app and every package share one
`pubspec.lock`. Melos is a dev dependency of the root package, so `dart run melos` works without a
global install.

### Run the app

The app has two flavours, `dev` and `prod`. Always pass one:

```bash
cd apps/field_sales
flutter run --flavor dev
flutter run --flavor prod
```

|                        | dev                           | prod                      |
|------------------------|-------------------------------|---------------------------|
| App name               | TYRIOS Dev                    | TYRIOS                    |
| Android application ID | `com.tyrios.field_sales.dev`  | `com.tyrios.field_sales`  |
| iOS bundle ID          | `com.tyrios.fieldSales.dev`   | `com.tyrios.fieldSales`   |
| API base URL           | `https://dev.api.tyrios.test` | `https://api.tyrios.test` |

Both flavours can be installed side by side. The base URLs are placeholders on the reserved `.test`
domain, because the brief has no backend. The request logs show which base URL each flavour calls.

In Android Studio, add `--flavor dev` (or `prod`) to the run configuration's additional run args.

Crash reporting with Sentry is off unless a DSN is passed at build time. No key is committed:

```bash
flutter run --flavor dev --dart-define=SENTRY_DSN=<your-dsn>
```

### Log in

All three accounts use the password `Pass@123`:

| Email                 | Role          | Sees                               |
|-----------------------|---------------|------------------------------------|
| `rep1@tyrios.test`    | Sales Rep     | Only rep1's leads                  |
| `rep2@tyrios.test`    | Sales Rep     | Only rep2's leads                  |
| `manager@tyrios.test` | Sales Manager | All leads, and can set Won or Lost |

### The mock API

There is nothing to start. The mock lives in `packages/mock_api` and is plugged into Dio as its
`HttpClientAdapter`, so it answers every request inside the app. All interceptors (auth, token
refresh, logging) still run exactly as they would against a real server.

| Method | Path              | Behaviour                                                                         |
|--------|-------------------|-----------------------------------------------------------------------------------|
| POST   | `/auth/token`     | Checks email and password, returns `{accessToken, refreshToken}`                  |
| POST   | `/auth/refresh`   | Returns a new token pair for a valid refresh token                                |
| GET    | `/leads?page=&q=` | 20 per page, search by name. Reps get only their own leads, managers get all      |
| POST   | `/leads`          | The client sends the lead's UUID. Repeating the same id returns the existing lead |
| PATCH  | `/leads/{id}`     | Returns 409 if `version` is stale, 403 if a rep sets Won or Lost                  |

To make the demo realistic:

- Access tokens are JWT-shaped, carry the user's `role` claim, and expire after 60 seconds.
- About 10% of requests fail with a 500.
- When the device has no internet, every request fails with a connection error.
- Data lives in memory. 30 sample leads (15 per rep) come back each time the app starts.

To use a real backend, remove `httpClientAdapter: MockApiAdapter(...)` from
`apps/field_sales/lib/main.dart`.

### Try offline sync

- Android emulator: `adb shell cmd connectivity airplane-mode enable` (and `disable`), or the
  airplane mode tile.
- iOS Simulator: turn off your Mac's Wi-Fi. The simulator has no airplane mode.

Within about 3 seconds a red "You are offline" bar appears. Create or edit a lead: it is saved at
once and shows a cloud icon. Turn the network back on: a green "Back online" bar shows, the change
syncs, and the cloud icon goes away.

### Tests and analysis

```bash
dart run melos run analyze   # flutter analyze in every package
dart run melos run test      # flutter test in every package that has a test folder
```

| Package       | Test file                  | What it covers                                                                                                                      |
|---------------|----------------------------|-------------------------------------------------------------------------------------------------------------------------------------|
| core_network  | `core_network_test.dart`   | Token refresh: refresh and retry on 401, only one refresh for parallel 401s, logout when refresh is rejected, session kept on a 500 |
| core_storage  | `core_storage_test.dart`   | Secure token storage (read, write, delete) and clearing every Hive box on logout                                                    |
| feature_leads | `sync_service_test.dart`   | Sync queue: sends in order, keeps items offline, merges an edit into an unsynced create, server wins on 409, survives a restart     |
| feature_leads | `lead_list_bloc_test.dart` | `bloc_test` for the lead list: first page, next page, search, error state, offline                                                  |
| feature_leads | `lead_form_test.dart`      | Form validation, Indian mobile check, reps not offered Won or Lost, keyboard behaviour                                              |
| feature_leads | `lead_tile_test.dart`      | Status chips have equal width, tile shows the date the lead was added                                                               |

CI (`.github/workflows/ci.yml`) runs `flutter pub get`, then the same two Melos scripts on every
push and pull request.

## Architecture

### Packages

```
apps/field_sales        the app: startup, login, routing, connectivity banner, flavours
packages/core_network   ApiClient (Dio), auth and logging interceptors, typed ApiError, ConnectivityService
packages/core_storage   SecureTokenStorage (flutter_secure_storage), LocalDatabase (Hive setup)
packages/feature_leads  everything about leads: domain, data (API, cache, sync), presentation (blocs, screens)
packages/mock_api       in-memory mock server served through a Dio adapter
```

Dependencies only point downwards:

```
field_sales ──> feature_leads ──> core_network
     │                └────────> core_storage ──> core_network
     ├──> mock_api
     └──> core_network, core_storage
```

- Core packages have no UI and know nothing about leads, so another TYRIOS app could reuse them.
- `feature_leads` is a full vertical slice. The app only gives it an `ApiClient`, a session and
  navigation callbacks.
- Feature packages never depend on each other, and no package depends on the app.
- Each package owns the URLs it calls: auth URLs are in the app, `/leads` is in `feature_leads`, and
  `core_network` has none (the app passes it the refresh path).

### Layers in feature_leads

| Layer        | Contents                                                                                                     |
|--------------|--------------------------------------------------------------------------------------------------------------|
| Domain       | `Lead`, `LeadRepository` (interface), `LeadPermissions` (role rules), `LeadFailure`                          |
| Data         | `LeadsApi` (calls `ApiClient`), `LeadsCache` (Hive), `SyncQueue` (Hive), `SyncService`, `LeadRepositoryImpl` |
| Presentation | `LeadListBloc`, `LeadFormBloc`, screens and widgets                                                          |

Widgets only send events and render state. Rules such as "only managers can set Won or Lost" live in
the domain layer and are checked in the repository, not just by hiding options in the UI. The mock
server checks them again with a 403.

Every screen uses Bloc with separate event and state files (`LoginBloc`, `LeadListBloc`,
`LeadFormBloc`, `ConnectivityBloc`). The lead list needs events for start, refresh, next page,
search, connectivity and sync results. The simpler screens use the same structure so the codebase
has one pattern.

### Login and session

1. `POST /auth/token` is sent without a token.
2. Both tokens are saved with `SecureTokenStorage`.
3. The user id and role are read from the JWT's `sub` and `role` claims. The role is never stored
   separately.
4. On the next app start, the tokens are read back and the role is decoded again, so the session
   survives a restart.
5. Logout deletes the tokens and calls `LocalDatabase.clearAll()`, which empties every Hive box
   (lead cache and sync queue).

### How token refresh works

`AuthInterceptor` in core_network:

1. Every request gets `Authorization: Bearer <accessToken>` from token storage.
2. On a 401, it checks whether the token this request sent is still the stored one. If another
   request already refreshed, it retries straight away with the new token.
3. Otherwise it calls `POST /auth/refresh` on a separate Dio that has no auth interceptor, so a
   failing refresh can't trigger another refresh.
4. Only one refresh runs at a time. The first 401 starts it, and every other 401 that arrives
   meanwhile waits on the same `Completer`. Five failing requests make one refresh call and five
   retries.
5. The new tokens are saved and the request is retried once. A request is never retried twice.
6. If the refresh token is rejected (400, 401 or 403), the tokens are deleted and `onSessionExpired`
   sends the user to login. If refresh fails with a 500 or no network, the request fails but the
   session is kept, so a flaky network or the mock's random 500s don't log reps out.

Example from a real run, where two requests hit an expired token at the same time:

```
GET  https://dev.api.tyrios.test/leads?page=1&q=     expired token
GET  https://dev.api.tyrios.test/leads?page=1&q=     expired token
POST https://dev.api.tyrios.test/auth/refresh        one refresh for both
200  https://dev.api.tyrios.test/auth/refresh
Session refreshed
GET  https://dev.api.tyrios.test/leads?page=1&q=     retried with the new token
GET  https://dev.api.tyrios.test/leads?page=1&q=     retried with the new token
200  https://dev.api.tyrios.test/leads?page=1&q=
200  https://dev.api.tyrios.test/leads?page=1&q=
```

Errors from Dio are mapped to a typed `ApiError` (`connection`, `timeout`, `unauthorized`,
`forbidden`, `notFound`, `conflict`, `server`, and so on) inside an `ApiResult`, so callers never
handle raw Dio exceptions.

### How offline sync works

Reading leads (`LeadRepositoryImpl.getLeads`):

1. If online, it sends any pending changes first, then fetches the page from the API and saves it to
   the Hive cache. Leads with pending local changes are not overwritten.
2. The page shown always comes from the cache, sorted by last update. So the list looks the same
   online and offline, and local changes appear immediately.
3. If offline, or the API fails, the cached leads are shown. The error screen only appears if the
   cache is empty.

Creating or editing a lead:

1. The repository checks the role rules first.
2. A new lead gets a client-generated UUID. Retrying the same create can never make a duplicate,
   because the server returns the existing lead for a known id.
3. The lead is written to the cache, so it shows in the list straight away with a "waiting to sync"
   icon.
4. The change is added to the sync queue, a Hive box keyed by lead id. It survives app restarts.
   Editing a lead that is still queued updates the same entry, so an unsynced create plus an edit is
   sent as a single create.
5. `SyncService` sends queued changes in order:
    - on success, the server's copy replaces the cached lead and the entry is removed;
    - on no network, a timeout, a 500 or a 401, it stops and keeps the queue, then tries again 15
      seconds later, when the network comes back, or on pull-to-refresh;
    - on a 409 conflict, see below;
    - on 403 or 404 the change can never succeed, so it is dropped and the next refresh restores the
      server's copy.

### Connectivity

`ConnectivityService` (core_network) uses connectivity_plus only as a trigger. It confirms that the
internet is actually reachable with a DNS lookup, on every network change and every 3 seconds while
something is listening. connectivity_plus on its own only reports whether a network interface
exists, and on the iOS Simulator it often misses reconnects.

The app shows the result as a red "You are offline" bar, and a green "Back online" bar for 3
seconds. The sync service and the lead list use the same stream to sync and reload when the network
returns.

## Conflict strategy: server wins

Every lead has a `version`. An edit is sent with the version it was based on, and the server returns
409 if the lead has changed since.

On a 409:

1. The 409 response includes the server's current lead, and that copy replaces the local one in the
   cache.
2. The local edit is dropped from the queue.
3. The user sees a message naming the lead, saying it was changed on the server and their edit was
   replaced by the latest version.

Why this strategy:

- **It is predictable.** The server stays the single source of truth, and every device ends up with
  the same data.
- **It suits this data.** A lead is a few short fields. A rep can redo a lost edit in seconds, while
  silently overwriting someone else's change (for example, a manager marking a lead Won) would be
  worse.
- **It never loops or gets stuck.** Retrying with the new version ("client wins") could keep
  overwriting other people's changes, and merging field by field would need rules for every field.
  Both add complexity the brief doesn't ask for.
- **The user is told.** A change is never lost without the user knowing.

A production version could keep the rejected edit and offer "keep mine or keep theirs". That is a
small addition on top of this approach, because the queue entry is still available at the point the
conflict is detected.

## How I used AI tools

I used Claude (Anthropic) as an assistant during the assignment:

- **Mock API and the `feature_leads` package.** Both contain a lot of repetitive work (endpoint handlers, sample data, models, cache and queue plumbing), so I used AI to write them and then reviewed and adjusted the code.
- **Melos.** This was my first time using Melos, so I used AI to guide me through setting up the workspace, the scripts and the CI commands.
- **Tests.** I used AI to help write the tests.
- **Clean abstractions.** I used AI as a guide on how to split the code into clean layers and packages.

I ran the analysis and tests locally and in CI, tested the app on the simulator, and can explain and change any part of the code.
