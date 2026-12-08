# Free-signing iOS connection test build

## Evidence and Limits

The original device build installs and launches with Personal Team signing.
Physical testing reached camera discovery, Bluetooth approval, access-point wake
and successful network-credential reads. Automatic Wi-Fi joining repeatedly
returned platform refusal code 8 and ended before a video connection.

Code 8 means an internal refusal, not a unique diagnosis of missing entitlements.
The signed application's effective entitlements have not been inspected. Local
Network permission was requested, not confirmed allowed or denied. The installed
source remains the original app behavior, without a manual-network adaptation.

The diagnostic export includes raw control-reply payloads containing network
credentials. No real report, packet bytes, passwords or device identifiers belong
in commits or fixtures. Synthetic examples must be used for regression tests.

## Approved Direction

Windows development and cloud macOS builds, free Personal Team signing, manual
camera Wi-Fi joining, and periodic re-signing. The next build is experimental and
requires physical verification; it is not a completed camera-control app.

## Connection Design

- Add a self-use build option, leaving the default upstream connection unchanged.
- Do not request Hotspot Configuration or Access WiFi Information in that build.
- Preserve Bluetooth pairing and the existing camera protocol and identity checks.
- Show the target network and an explicit manual-join state. Keep its password on
  the device; revealing or copying it requires a deliberate operator action.
- Let the operator join in iPhone Settings, then explicitly continue in the app.
- Verify a usable camera-network address and the existing target-camera handshake.
  An unknown SSID or an address alone must not be presented as verified identity.
- Never call the system hotspot-apply operation in manual mode, and never remove
  networks joined by the operator. Keep cancellation and stale-attempt fencing.
- Preserve connection credentials on a local manual-join failure. Surface the
  required action instead of repeatedly retrying an unsupported automatic join.

## Diagnostics and Feedback

- Keep local Share Diagnostics. Hide upstream report submission and support-email
  instructions in the self-use build. Preserve license, NOTICE and attribution.
- Redact secret-bearing control payloads before persistence and at report export,
  including older saved journal lines. Retain opcode and refusal-code metadata.
- Inspect excessive Bluetooth scan creation separately; do not claim a lifecycle
  root cause solely from repeated log lines.

## Verification

Use failing regression tests first for manual join admission, cancellation,
absence of hotspot mutations, and raw credential-payload redaction. Use synthetic
credentials only. Run targeted repository checks, portable tests, native tests
and an unsigned device archive on cloud macOS. Record this iOS-only self-use
exception in the parity document and update connection/setup documentation.

On the physical iPhone, verify manual joining, camera identity, first live video,
cancel/retry, and return from Settings. Confirm renewed installation preserves
the same app identity. Do not claim these checks passed from compilation alone.

## Out of Scope

No Apple passwords or certificates in chat or CI, paid membership, publishing,
automatic recording, new gimbal movement, voice commands or head-tracking changes.
Implementation begins after review of this written design.
