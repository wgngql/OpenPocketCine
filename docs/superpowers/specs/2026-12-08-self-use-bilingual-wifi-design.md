# Self-use Bilingual UI and Camera AP Activation

## Status and Evidence

The operator approved one app with English / Simplified Chinese switching and independent
camera-AP activation in chat on 2026-12-08. A subsequent report adds a separate preview-quality
investigation. This document records the design for operator review before implementation.

Build 2 is the retained baseline. On the physical iPhone, its manual join page appears, but the
camera network was absent from Settings, including after selecting 2.4 GHz. DJI Mimo activated
the network and the phone joined it. After Mimo was closed, OpenPocketCine connected and showed
live video. This proves the assisted join / identity / picture path for this test, not independent
cold-start activation or AirPods tracking. No new raw diagnostic report was provided for the
failed build-2 cold start, and no actual preview dimensions or bitrate were measured on this take.

## Goals

1. A cold-started camera can bring up its AP through this app without first opening Mimo.
2. The free-signing route still uses explicit Settings-based Wi-Fi joining; it must never claim
   that camera activation also removes iOS automatic-join capability restrictions.
3. One iOS app offers English and Simplified Chinese, preserving the existing English wording.
4. Preview quality is investigated against a same-scene Mimo reference, not inferred from the
   camera's recording-format label or improved by an unverified camera command.

## Work Packages

Keep activation, localization and quality investigation separately testable. Do not combine
their protocol, UI-resource and renderer edits in one unreviewable change. Build 2 remains
available until a replacement package passes its checks and operator acceptance.

### A. AP Activation and Manual Join Lifetime

The existing connection run pairs over BLE, sends the existing `53/10` wake, reads credentials
and waits for the manual Settings join. AP restoration is currently conditional on saved station
state. The manual wait does not acquire a dedicated UIKit background-execution lease. These are
investigation points, not established causes of the observed missing network.

- Capture redacted stage evidence for a fresh camera start with Mimo closed: pairing outcome,
  typed Wi-Fi role readback where supported, wake response category, scene transition and BLE
  heartbeat continuity. Never log credentials, raw packet payloads or identifying phone data.
- Reuse the existing single control exchange, documented AP/STA commands and heartbeat owner.
  Do not create a second BLE drain, guess new wake opcodes or change shooting/recording mode.
- Read back supported camera role instead of trusting a command acknowledgment as proof of a
  broadcasting AP. Distinguish unsupported readback, refused activation and an operator wait.
- If confirmed necessary, restore AP role through the existing typed path and use bounded
  wake/retry policy with request ownership. Retired requests cannot send commands for successors.
- Protect only the pending Settings handoff with a bounded background task if the measured
  failure crosses background suspension. Release it on success, cancellation, replacement,
  expiration and failure. It does not authorize continuous background head tracking.
- Retain explicit manual confirmation, camera-subnet admission and matching-camera identity
  verification. No fabricated current SSID, Hotspot apply/remove calls or unbounded retries.
- Timeout and expiration show actionable local messages; they must not masquerade as a
  Bluetooth-permission failure or silently claim activation succeeded.

The acceptance test is a physical camera power cycle with Mimo not opened: this app activates
the expected network, Settings can see/join it, and returning to this app reaches first picture.
Also test cancellation, retry, camera power cycle, Settings return and the Mimo-assisted fallback.
Until that succeeds, report the independent-activation change as a candidate, not a proven fix.

### B. One App, Two UI Languages

- Add `Language / 语言` under Settings > System with `English` and `简体中文` choices. Default
  to English for existing installations and persist the explicit selection across launches.
- Use localization resources and explicit localization at presentation boundaries. SwiftUI
  literal keys and runtime `String` labels both need coverage; changing locale alone is not
  sufficient for the current shared UI's runtime labels.
- Cover all operator-facing iOS flows exposed by the self-use app: camera list, pairing,
  manual join, live controls, settings, gimbal/head tracking, media, alerts and accessibility.
  Keep native system permission sheets under system language control.
- Retain original English resources. Unknown keys fall back to meaningful English rather than
  exposing localization identifiers. Match placeholders and plural rules between languages.
- Do not translate camera names, SSIDs, file names, protocol codes, ISO/EV/AF terminology,
  measurement units, original legal documents or technical diagnostic records.
- Switching language must not recreate AppModel, CameraSession, decoder or the connection run.
  Do not key the root camera hierarchy by locale. Existing cover-based motion suspension stays
  unchanged; changing a label cannot issue a motion, capture, disconnect or network command.
- Preserve original notices and local-only self-use reporting. A language switch cannot restore
  an upstream reporting destination or expose packet bodies.
- Shared UI changes belong in a task-owned OpenCine worktree, with English as its default.
  Any required user-owned dependency fork / remote / pin update is part of the implementation
  authorization review; do not push changes to the original author's repositories.
- This delivery is iOS self-use only. Record the localization exception in `docs/PARITY.md`;
  do not claim Android, other camera apps or the Watch companion have been translated.

Use Chinese-capable system font fallback and check compact labels, help, alerts and accessibility
in portrait and landscape. No truncating a Chinese action into an ambiguous abbreviation.

### C. Preview-quality Investigation

The live HUD's `4K 60p` is recording configuration, not evidence of the incoming preview format.
The repository records historical 720p HEVC observations for Pocket 4 / 4 Pro, but the current
operator stream must be measured from its actual parameter sets. Existing feed upscaling offers
Off, Fast (Lanczos), Quality (MetalFX Spatial) and supported-device AI; the default is Fast.

- Obtain direct iPhone screenshots from both apps with fixed camera position, the same scene,
  orientation, 1x zoom and recording settings, and head tracking stopped during comparison.
- Compare actual incoming width/height, codec and available throughput facts with render-target
  size and selected scaling. Distinguish source compression, extra downscaling, display size,
  enhancement and motion softness. Do not diagnose source bitrate from screenshots alone.
- Use existing Off / Fast / Quality as controlled display comparisons before changing defaults.
  AI-generated detail is not proof of recovered source detail or a higher-resolution feed.
- Make a renderer or stream-profile change only after identifying a specific loss or supported
  negotiation difference. Preserve source fidelity, image aspect, color and the current latency,
  frame pacing, thermal and enable-once policies. Never silently change recorded resolution,
  frame rate or camera recording state to improve phone preview.
- If Mimo's source profile cannot be reproduced through a verified public integration path,
  report that limit. Do not promise 1080p/4K live view or Mimo-equivalent quality without proof.

The comparison screenshots and a new redacted cold-start failure report are operator inputs,
not repository fixtures. Keep them out of commits and public issue / PR attachments.

## Verification and Delivery

Use deterministic clock/event tests for activation ownership, bounded retries, role responses,
background expiration and cancellation. Use resource tests for English fallback, Chinese
coverage, substitution safety and language persistence, plus UI tests for switching while a
fake live session remains owned. Renderer changes require their own input/output evidence and
performance checks instead of being hidden inside localization work.

Run the relevant repository, shared-package and native tests; obtain separate-context review.
Document what could not run. Physical acceptance remains required for independent camera
activation, Chinese readability, preview quality and head-tracking safety after UI changes.

Produce build 3 with matching app / Watch build metadata, the same resigning identity strategy,
self-use flag enabled, both language resources and local-only diagnostics. Extend the existing
IPA gate to verify the intended build and packaged language resources before retaining an IPA.
Reverify the downloaded file and keep the tested build-2 package. No merge, release publication
or signing-credential upload is authorized by this design.
