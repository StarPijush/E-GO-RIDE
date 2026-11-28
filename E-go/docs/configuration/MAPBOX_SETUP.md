# Passenger Mapbox setup

The Passenger app reads its public Mapbox token from `E-go/.env` at startup.
The `.env` file is a Flutter asset, so its contents are included in the app
bundle. Treat a `pk.` token as public client configuration, not as a secret.

## Local setup on Windows

1. Create a public token in the [Mapbox Access Tokens page](https://account.mapbox.com/access-tokens/).
2. Copy `.env.example` to `.env` in the `E-go` folder.
3. Replace the placeholder with your token:

   ```env
   EGO_MAPBOX_PUBLIC_TOKEN=pk.REPLACE_WITH_YOUR_PUBLIC_TOKEN
   ```

4. From `E-go`, run:

   ```powershell
   flutter pub get
   flutter run
   ```

The app validates that the value is a non-placeholder `pk.` token. When no
usable token is available, it starts in mock mode and the map shows the
Mapbox setup message. It does not initialize the Mapbox SDK in that state.

## Build and CI

For a local release APK:

```powershell
flutter build apk --release
```

The local `.env` asset is bundled in that APK. A CI pipeline should create the
asset from its protected environment configuration before building, or supply
the token through the compile-time override below. Do not assume a developer's
ignored `.env` file exists in CI.

To override the local `.env` value for a build:

```powershell
flutter run --dart-define=EGO_MAPBOX_PUBLIC_TOKEN=pk.YOUR_PUBLIC_TOKEN
flutter build apk --release --dart-define=EGO_MAPBOX_PUBLIC_TOKEN=pk.YOUR_PUBLIC_TOKEN
```

A valid compile-time define takes precedence over `.env`; an invalid or
placeholder define falls back to a valid `.env` value.

## Token handling

- Use a `pk.` public token in Flutter. It is visible in the installed app and
  must have only the public scopes needed for map display.
- Never put an `sk.` secret token in this file, Flutter source, assets, or an
  APK. Future server credentials belong in the backend secret store.
- Use a dedicated token for the Passenger app and restrict/monitor it in the
  Mapbox account where the token type and platform support those controls.
- `.env` and `.env.*` are ignored by Git. `.env.example` contains only a
  placeholder and is safe to commit.
- If the map says “Mapbox is not configured”, check that `E-go/.env` exists,
  is listed as an asset in `pubspec.yaml`, and contains a usable `pk.` value;
  then restart the app so Flutter repackages the asset.

Map display may incur usage under the Mapbox account's current plan. This
configuration does not make paid Directions or Geocoding requests; Passenger
route and place-search flows continue to use local mock data.
