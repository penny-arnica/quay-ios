# quaystone-ios

The Quaystone mobile app for iOS: sign in (with two-factor), browse invoices and customers, and see your profile.
It talks to the v1 compatibility API served by the Quaystone gateway. This is the iOS twin of `quaystone-android`:
same screens, same API calls, same bundle id (`com.quaystone.mobile`).

Swift 5 mode, SwiftUI, no third-party dependencies. iOS 17 or later, iPhone. Built with Xcode 26.6.

## Building

```bash
xcodebuild -scheme Quaystone -sdk iphonesimulator \
  -destination 'platform=iOS Simulator,name=Arnica Test iPhone' \
  -derivedDataPath build build
```

The default configuration is Debug. The app is written to
`build/Build/Products/Debug-iphonesimulator/Quaystone.app`
(`/Users/eranmedan/Dev/quaystone/quaystone-ios/build/Build/Products/Debug-iphonesimulator/Quaystone.app` on the build machine).
It is signed ad hoc and runs on the Simulator only. Any iPhone Simulator on iOS 17 or later works as the destination.

## Running on a Simulator

Start the compose stack in `quaystone-infra` first (`docker compose up --build -d`). The gateway listens on
`127.0.0.1:8480`. The Simulator shares the host network, so the app reaches it at `127.0.0.1:8480` (the Android
emulator needs `10.0.2.2:8480` for the same thing).

```bash
xcrun simctl boot "iPhone 17 Pro"
xcrun simctl install booted build/Build/Products/Debug-iphonesimulator/Quaystone.app
xcrun simctl launch booted com.quaystone.mobile
```

Sign in with one of the sample accounts from the seed script. Accounts with two-factor sign-in ask for the code from
the authenticator app after the password.

## Server address

Debug builds default to `http://127.0.0.1:8480`; release builds default to `https://app.quaystone.io`. The default is the
`QuaystoneDefaultBaseURL` key in `Config/Info.plist`, filled from the `QUAYSTONE_DEFAULT_BASE_URL` build setting of each
configuration. To use another server, tap **Advanced** on the sign-in screen and change the server address. It is saved
on the device.

App Transport Security stays at its default. Debug builds add an exception that allows plain HTTP to `127.0.0.1` and
`localhost` only, which is what the debug network config does on Android. Release builds have no exception.

To inspect the app's HTTPS traffic with a proxy on the host, install the proxy's CA into the Simulator:
`xcrun simctl keychain booted add-root-cert ca.pem`. The app does no certificate pinning.

## Layout

| Path | What |
| --- | --- |
| `Quaystone/Data/` | API client (`URLSession` and `JSONSerialization`), models, saved session and settings |
| `Quaystone/UI/` | SwiftUI screens, theme and shared components |
| `Quaystone/AppModel.swift` | App state: sign-in, invoice paging, customers |
| `Quaystone/HelpBridge.swift` | Script bridge used by the in-app help center |
| `Config/Info.plist` | URL scheme, default server, debug-only ATS exception |
| `tools/make-icon.swift` | Renders the app icon from the same artwork as the Android launcher icon |

## License

Proprietary. Copyright (c) 2026 Quaystone Ltd. All rights reserved.
