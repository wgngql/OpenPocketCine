# Free-signing Connection Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox syntax for tracking.

**Goal:** Produce build 2 for manual camera-network joining and local-only diagnostics.

**Architecture:** Keep the pinned shared DJI protocol unchanged. Override its public network
port only in an explicit self-use build. A Foundation-only admission owner waits for an
operator confirmation; the Apple adapter verifies the camera network before normal live open.
Redact packet payloads at journal and report boundaries, including historical records.

**Tech Stack:** Swift, SwiftUI, existing DJI Apple transports, Swift Testing, XcodeGen, GitHub Actions.

## Tasks

- [x] Add synthetic regression tests in `Tests/OpenPocketViewCoreTests/SelfUseConnectionTests.swift`.
  Test pending manual requests, address admission, cancellation, expired confirmations and
  bounded timeout. Test removal of clear-text and hex-encoded packet credentials while retaining
  command/error metadata. Run `just swift-test` in the Intel macOS workflow before implementation;
  expect the missing new self-use APIs to fail compilation. Run 47852545533 confirmed this
  expected failure before production implementation.
- [x] Add `Sources/OpenPocketViewCore/ManualCameraWiFiJoin.swift` using `HostClock`, request IDs,
  checked continuations and a 120-second deadline. Expose `join`, `confirm`, `cancel` and `request`.
  A false address check must leave the request pending. Cancellation/timeout must retire it once.
- [x] Add `Sources/OpenPocketViewCore/PocketDiagnosticPrivacy.swift`. Apply existing DJI redaction
  plus packet-payload masking. Wire it into `ControlLiveLog.swift`, `AppDiagnostics.swift`,
  `DiagnosticCenter.swift` and the raw GATT sink in `DJIAppleTransport.swift`.
- [x] Add `ios/OpenPocketCine/SelfUseConnection.swift`: build flag, manual-join sheet, local-report
  sheet and a read-only datalink identity probe. Override `CameraSession.connectionTransport.network`
  for direct camera AP only: no hotspot apply/remove, no fabricated system SSID, preserve credentials.
  A probe must match the Wi-Fi identity read over Bluetooth before admitting the normal live open.
- [x] Wire manual-request presentation and local-only feedback in `AppRoot.swift`,
  `StartupChrome.swift`, `SettingsRootView.swift` and `ProblemReportView.swift`. Disable Sentry
  destination resolution in self-use mode. Preserve legal notices and existing gimbal logic.
- [x] Build with `OPC_SELF_USE_MANUAL_WIFI=YES`, `CODE_SIGN_ENTITLEMENTS=` and
  `INFOPLIST_KEY_CFBundleVersion=2`. Keep the original bundle identifier for stable re-signing.
  Extend `.github/workflows/self-use-ios.yml` for this branch and tests; run portable tests,
  native compilation and the device archive. Inspect ZIP integrity and Info.plist in the IPA.
- [x] Document the iOS-only exception in `docs/PARITY.md`, update self-use and handbook setup notes,
  obtain separate-context review, and open an unmerged PR in the fork. Do not publish or merge.

## Acceptance

Automated checks must pass before delivering a new unsigned IPA. The operator then overwrites
the old app using the same Apple account and automatic bundle-ID setting. Physical manual join,
matching-camera verification and first picture remain explicit user tests, never compile claims.
No real credentials or diagnostic reports are committed, uploaded to a tracker or used in tests.

## Verification Evidence

- Run 47866566311 at `884eef5`: 85 portable tests, 5 native adapter tests, device archive and
  packaged IPA verification passed. The 3 synthetic IPA-verifier tests also passed.
- Downloaded IPA reverified locally: build 2, minimum iOS 17, matching source revision and Watch
  build, explicit manual-mode key `YES`, valid ZIP CRC and no provisioning profile.
- Run 47857569185 was rejected at local artifact inspection because the custom build argument
  did not persist its plist key. It was not delivered. The corrected workflow expands an explicit
  plist entry and withholds candidate IPAs until actual package verification succeeds.
- Separate-context reviews covered connection ownership, cancellation, cached credentials,
  historical journal migration, restored manual-report queues and package delivery gating.
- Full cross-platform CI is not all green: ARM macOS jobs were not allocated runners and the
  latest Android JVM job failed during dependency resolution. Other metadata, handbook, Android
  release and Android debug/lint checks passed. These failures do not substitute for device tests.
- PR 2 remains unmerged. No release was published. Physical joining and first picture remain
  operator acceptance tests; gimbal, voice and head-tracking behavior was not changed or validated.
