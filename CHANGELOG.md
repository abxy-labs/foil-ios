# Changelog

## 1.5.0

The first release since 1.2.2. Versions 1.3.0 and 1.4.0 were not published,
so this release includes their changes.

### New

- New `FoilConfiguration` options `clientSessionId` and `clientUserId`.
  Pass your own session or flow ID, and optionally your user ID, when you
  call `configure(_:)`. Your backend passes the same values as
  `client_session_id` and `client_user_id` to
  `POST /v1/sessions/:sessionId/evaluate`, and Foil rejects the call if the
  session started with other values (with `require_client_claim: true`, also
  if it started without them). To bind a new flow, call `configure(_:)`
  again with the new value. Each value is trimmed and can be at most 256
  characters; otherwise `configure(_:)` throws the new
  `config.invalid_client_identifier` code (`.invalidClientIdentifier`).
- `FoilClient.shared.sessionId` returns the live session ID without waiting.
  Send it to your backend and evaluate the session with
  `POST /v1/sessions/:sessionId/evaluate`. It is empty until the first
  exchange with Foil completes and after `destroy()` or `resetLocalState()`.
- New `FoilConfiguration` options, all `true` by default:
  - `enableLocationSignals`: when `false`, the SDK creates no
    `CLLocationManager`.
  - `enableLoopbackProbes`: when `false`, the SDK skips its probes of local
    services on the device.
  - `enableMotionSignals`: when `false`, the SDK skips its startup motion
    sample. With `enableBehavioralSignals` also off, it starts no Core Motion
    updates.
- The binary release adds a Mac Catalyst slice.
- The SDK runs in processes without a `UIApplication`, such as app
  extensions and test hosts.

### Changed

- The first `getSession()` returns sooner. Collection overlaps the session
  handshake, and the first snapshot batch can return the session token, so
  no separate results request is needed.
- `configure(_:)` no longer runs slow setup on your thread.
- With `enableBehavioralSignals` off, the first snapshot is sent shortly
  after `configure(_:)` while the app is in the foreground. A session your
  server evaluates by ID no longer stays `pending` until `getSession()` runs.
- Behavioral batches carry the latest interaction summary, App Attest
  results that finish after the first snapshot, and the motion recorded so
  far, so a session your server evaluates by ID scores on the same evidence
  `getSession()` sends.
- The SDK no longer links PassKit, Contacts, Photos, EventKit, MediaPlayer,
  AppTrackingTransparency, HomeKit or WebKit, so adding it no longer loads
  those frameworks into your app. Loading PassKit on iOS 26.5 removed the
  accessibility labels from the keyboard's Previous, Next and Done buttons
  in a `WKWebView`.
- The SDK uses its own ephemeral `URLSession` instead of `URLSession.shared`,
  so it shares no cookies, cache or registered `URLProtocol` classes with
  your app.
- Motion updates run on a background queue instead of the main queue.
- Startup timing marks can be written to stderr for benchmarking by
  launching the app with `FOIL_PERF_TRACE=1` in its environment. They are
  off by default.

### Fixed

- The SDK never calls `DispatchQueue.main.sync`, so an app that blocks the
  main thread while it waits for `getSession()` no longer deadlocks.
- A publishable key with surrounding whitespace no longer drops
  configuration options.
- A restored session no longer sends its first snapshot again.

## 1.2.2

- The package is `https://github.com/abxy-labs/foil-ios`, and its product,
  module and public API use the Foil name. To upgrade from an earlier
  version, update your package URL, product name, imports and type names.
