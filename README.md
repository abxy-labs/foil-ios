# Foil iOS SDK

Foil is a native iOS SDK for collecting encrypted device, app, runtime,
and behavioral signals that help your backend make risk decisions for signup,
login, checkout, account recovery, and other sensitive flows.

The public iOS package is distributed through Swift Package Manager as a
protected binary XCFramework. Source code, private symbols, and internal build
artifacts are retained privately.

## Package

| Package | Required | Description |
| --- | --- | --- |
| `https://github.com/abxy-labs/foil-ios` | Yes | Protected binary SwiftPM package for the Foil iOS SDK. |

## What's new in 1.5.0

1.3.0 and 1.4.0 were not published. If you are upgrading from 1.2.2, this
release includes their changes.

- The first `getSession()` returns sooner. Snapshot collection overlaps the
  session handshake, and the first snapshot batch can return the session
  token, so no separate results request is needed.
- `FoilClient.shared.sessionId` returns the live session ID without waiting.
  Send it to your backend and evaluate the session with
  `POST /v1/sessions/:sessionId/evaluate`.
- New `FoilConfiguration` options `clientSessionId` and `clientUserId` record
  your own session and user IDs on the Foil session. Your backend passes the
  same values to `/evaluate`, and Foil rejects a session ID copied from
  another app session. See
  [Bind the Foil session to your session](#bind-the-foil-session-to-your-session).
- With `enableBehavioralSignals` off, the first snapshot is sent shortly
  after `configure(_:)` while the app is in the foreground.
- `configure(_:)` no longer runs slow setup on your thread.
- New `FoilConfiguration` options `enableLocationSignals`,
  `enableLoopbackProbes` and `enableMotionSignals`, all on by default.
- The SDK no longer links PassKit, Contacts, Photos, EventKit, MediaPlayer,
  AppTrackingTransparency, HomeKit or WebKit, so adding it no longer loads
  those frameworks into your app.
- The binary release adds a Mac Catalyst slice.

## Requirements

- iOS 14+
- Swift 5.9+
- Xcode 15+
- A Foil publishable key, starting with `pk_live_` or `pk_test_`

## Installation

Add the SDK with Swift Package Manager:

```swift
.package(url: "https://github.com/abxy-labs/foil-ios", from: "1.5.0")
```

Then add the `Foil` product to your app target.

The release asset for this version is
`Foil-1.5.0.xcframework.zip`.

## Quick Start

Configure Foil once when your app starts:

```swift
import SwiftUI
import Foil

@main
struct MyApp: App {
    init() {
        try? FoilClient.shared.configure(
            FoilConfiguration(
                publishableKey: "pk_live_your_publishable_key"
            )
        )
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
```

When the user performs a sensitive action, request a sealed session handoff
and send it to your backend with the rest of the action payload:

```swift
func submitSignup() async throws {
    let handoff = try await FoilClient.shared.getSession()

    try await api.signup(
        SignupRequest(
            email: email,
            password: password,
            foilSessionId: handoff.sessionId,
            foilSealedToken: handoff.sealedToken
        )
    )
}
```

Your server verifies the sealed token with Foil and decides whether to
allow, challenge, review, or deny the action. Do not make trust decisions in
the app itself.

## Configuration

```swift
let config = FoilConfiguration(
    publishableKey: "pk_live_your_publishable_key",
    enableBehavioralSignals: true,
    enableCloudIdentifier: false,
    enableAutoAttachTouches: false,
    apiEndpoint: URL(string: "https://api.usefoil.com")!,
    initialPath: "/checkout"
)

try FoilClient.shared.configure(config)
```

| Option | Default | Description |
| --- | --- | --- |
| `publishableKey` | Required | Your client-side Foil key. Must start with `pk_live_` or `pk_test_`. Secret keys are rejected. |
| `enableBehavioralSignals` | `true` | Captures native lifecycle, navigation, viewport, scroll, form, clipboard, selection, motion, and touch behavior. |
| `enableCloudIdentifier` | `false` | Enables an optional iCloud continuity hint when available. |
| `enableAutoAttachTouches` | `false` | Automatically attaches touch dynamics to visible windows. Leave off if you attach touches manually. |
| `apiEndpoint` | Production API | Override only for development or private deployments. |
| `initialPath` | `nil` | Optional route attached to the first session document. Do not include query strings or sensitive values. |
| `clientSessionId` | `nil` | Your own ID for the app session or flow Foil protects, such as a checkout ID. Your backend passes it to `/evaluate`. At most 256 characters. |
| `clientUserId` | `nil` | Your own ID for the signed-in user. Your backend passes it to `/evaluate`. At most 256 characters. |

Runtime integrity and anti-tamper collection is always enabled. It is part of
the baseline SDK behavior rather than an app-side integration option.

### Bind the Foil session to your session

Pass your own session ID when you configure Foil, so your backend can prove
that the Foil session ID it receives came from this app session:

```swift
try FoilClient.shared.configure(
    FoilConfiguration(publishableKey: "pk_live_...", clientSessionId: checkoutSessionId)
)
```

Foil records the value on the Foil session. When your backend calls
`POST /v1/sessions/:sessionId/evaluate`, it passes the same value as
`client_session_id`, and Foil rejects the call if the session started with
another value. A Foil session ID copied from another app session then fails
evaluation. Send `require_client_claim: true` to also reject a session that
started without a value. You can also pass `clientUserId` and send it as
`client_user_id`.

To bind a new flow, such as a new checkout or onboarding session, call
`configure(_:)` again with the new value. Foil trims leading and trailing
whitespace. `configure(_:)` throws a `FoilError` with code
`config.invalid_client_identifier` if a value is empty after trimming or
longer than 256 characters.

## Session Handoff

`getSession()` returns a `SessionHandoff`:

```swift
public struct SessionHandoff {
    public let sessionId: String
    public let sealedToken: String
}
```

- `sessionId` identifies the Foil session.
- `sealedToken` is the server-verifiable handoff token.
- The SDK does not expose scores, verdicts, visitor IDs, or risk decisions to
  the device.

Call `getSession()` immediately before the sensitive action. Avoid calling it
only at app launch, because Foil is most useful when it includes the
behavior leading up to the action.

## Backend Verification

Send `sessionId` and `sealedToken` to your own backend. Your backend should
verify the token with Foil, then apply your product policy.

Example request shape:

```json
{
  "email": "user@example.com",
  "foil": {
    "sessionId": "sess_...",
    "sealedToken": "..."
  }
}
```

Recommended policy:

- Keep Foil secret keys on your server only.
- Treat the mobile SDK as an evidence collector, not a policy engine.
- Make allow/challenge/deny decisions server-side.
- Decide explicitly whether each flow should fail open or fail closed if
  Foil is unavailable.

## Behavioral Capture

When `enableBehavioralSignals` is enabled, Foil starts native behavioral
capture automatically. The SDK avoids collecting raw form values, raw
placeholders, or raw view identifiers.

Touch dynamics can be attached manually for screens where gesture behavior is
important:

```swift
import Foil

override func viewDidAppear(_ animated: Bool) {
    super.viewDidAppear(animated)
    FoilClient.shared.observeTouches(on: view, contextId: "checkout")
}
```

`observeTouches` attaches a non-consuming gesture recognizer. Existing
gesture handlers continue to work.

## SwiftUI Forms

SwiftUI `TextField` and `SecureField` controls are observed through their
underlying UIKit text inputs. For best signal quality, set stable
accessibility identifiers on important fields:

```swift
TextField("Email", text: $email)
    .accessibilityIdentifier("checkout.email")

SecureField("Password", text: $password)
    .accessibilityIdentifier("signup.password")
```

Identifiers are hashed before telemetry is emitted. Do not put user-entered
text in them; prefer stable field-purpose IDs.

## iCloud Continuity

`enableCloudIdentifier` is optional. When enabled and available, it gives
Foil a cloud-backed continuity hint for the same Apple account. Apps that
use custom entitlements or iCloud container configuration should validate the
behavior in their own provisioning setup.

Apps without iCloud continuity still use the core SDK normally.

## Permissions and Privacy

The SDK does not require location, contacts, photos, microphone, camera, or
advertising identifier access. Your app needs network access to talk to the
Foil API.

Foil collects encrypted signals that help distinguish trustworthy,
automated, tampered, replayed, or anomalous sessions. Signal categories
include:

- Device and OS characteristics
- App and installation characteristics
- Network and runtime environment shape
- Runtime integrity and tamper-resistance signals
- Native behavioral timing and interaction patterns
- Optional iCloud continuity hints
- Apple platform attestation support facts

The SDK is designed to avoid collecting raw form input values. Sensitive
values should stay in your app and backend; Foil receives encrypted
session evidence for server-side verification.

## API Reference

| API | Description |
| --- | --- |
| `FoilClient.shared.configure(_:)` | Validates configuration and starts collection. |
| `FoilClient.shared.getSession()` | Flushes a bounded batch and returns a server-verifiable handoff. |
| `FoilClient.shared.waitForFingerprint()` | Waits for the durable fingerprint to be ready. Optional for most integrations. |
| `FoilClient.shared.pauseCollection()` | Temporarily pauses active collection without destroying SDK state. |
| `FoilClient.shared.resumeCollection()` | Resumes active collection after a pause. |
| `FoilClient.shared.dispatchHealth()` | Returns dispatch-channel health for integration diagnostics. |
| `FoilClient.shared.observeTouches(on:contextId:)` | Manually attaches touch dynamics to a view. |
| `FoilClient.shared.resetLocalState()` | Clears local SDK session state for development and test flows. |
| `FoilClient.shared.destroy()` | Stops collection and releases resources. Mostly useful in tests. |

## Error Handling

Foil throws SDK-defined errors for configuration, transport, and handoff
failures.

Handle failures explicitly and keep the product policy in your backend:

```swift
func foilHandoff() async throws -> SessionHandoff {
    do {
        return try await FoilClient.shared.getSession()
    } catch let error as FoilError {
        telemetry.record(error.serverCode, error.requestId, error.retryable)
        throw error
    }
}
```

Do not silently substitute an unverified action for a missing handoff. Choose
and enforce the product policy on the backend.

If Foil fails, choose a product-appropriate policy. Many apps log the
error and continue without a handoff; high-risk flows may choose to challenge
or fail closed.

## Security and Distribution

The public repository contains package metadata and documentation only. It is
not a source mirror.

The public SwiftPM package references a protected binary XCFramework release
asset. Private symbols and debug artifacts are retained by Foil.

## Versioning

Foil follows semantic versioning for public mobile SDK packages.

```swift
.package(url: "https://github.com/abxy-labs/foil-ios", from: "1.5.0")
```

Pin exact versions in production builds and upgrade intentionally.

## Support

For SDK access, integration help, or production verification setup, contact
Foil support.
