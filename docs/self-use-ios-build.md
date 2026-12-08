# Self-use iOS cloud build

This fork can build iOS from Windows using the `Self-use iOS build` GitHub
Actions workflow. Build 3 adds English / Simplified Chinese selection to the
experimental build-2 manual-network adaptation described below. Build 1 was
the unmodified app baseline. Keep the last working build-2 package for rollback.
The workflow runs on a public repository only, on GitHub-hosted macOS, and has
no release, publishing, signing or scheduled steps.

## Build

1. Push build changes to `ci/self-use-ios`, `fix/free-signing-connection` or
   `feat/ios-bilingual-build3`.
   The workflow starts automatically.
2. Open the run in the repository's Actions tab.
3. After success, download the `self-use-ios-<run number>` artifact within seven days.

The workflow can also be started manually after its file exists on the default
branch. Changes should remain on a branch and go through review before merging.

The job uses the exact `opencine-pins.txt` revision from the user-owned dependency
fork selected by `opencine-base-url.txt`. It runs repository
hygiene, workflow lint, secret checks and portable Swift tests, then generates
the existing Xcode project and archives for a generic iPhone device. The source
and Xcode versions, test log and archive log are retained with the package.

## Installation Is Separate

`OpenPocketCine-unsigned.ipa` is **not directly installable**. Creating it does not
provide an Apple certificate, provisioning profile or permission to use the
upstream author's app identifier and team. Code signing is disabled for this
build; no Apple account or signing material is sent to GitHub.

Before installation, configure an app identifier you control and validate the
signing method and required entitlements, including the embedded Watch app.
Do not commit Apple credentials, certificates or provisioning profiles.

### Free-account limitations

Apple's [iOS capability table](https://developer.apple.com/help/account/reference/supported-capabilities-ios)
does not include Hotspot or Access WiFi information for free Apple Developer
profiles. The original app requests both entitlements. Removing them to permit
signing does not make the automatic camera Wi-Fi connection work.

Builds 2 and 3 pass `OPC_SELF_USE_MANUAL_WIFI=YES`, expand it into the explicit
`OPCSelfUseManualWiFi` Info.plist key and clears the requested signing entitlements.
The normal build defaults to `NO`. A custom `INFOPLIST_KEY_` build argument alone
did not persist this key, so the workflow verifies the actual packaged IPA with
`tools/verify-self-use-ipa.py` before moving it into the downloadable artifact.
It supports the camera's own Wi-Fi only. Bluetooth approval and credential reads
stay unchanged. In the manual-network sheet, copy the password if needed, join
the displayed network in iPhone Settings, return, confirm the selected network
and Continue. Copying uses a local-only clipboard entry that expires after one
minute. The app requires a camera-network address and a matching network reply
before starting the normal live connection. No system SSID is fabricated.

The manual prompt times out after two minutes or ends on cancellation. Retry
starts a fresh prompt; an old confirmation cannot approve a new connection.
The operator observed joining and first picture on build 2 after DJI Mimo woke
the camera AP. Independent AP wake is still unresolved. Build 3 preserves that
network behavior; it does not remove the current Mimo workaround.

### Language Selection

Open Settings > System > Language / 语言 and choose English or 简体中文.
English is the default, and the explicit choice is retained after relaunch.
The app updates its locale without replacing the session root. Camera names,
network credentials, filenames, legal documents and camera protocol values are
not translated. Camera abbreviations and units such as ISO, HEVC and GHz stay
unchanged. The existing layout and video path are unchanged.

Camera terms follow the DJI references listed in
[`zh-Hans-terminology.md`](zh-Hans-terminology.md). Gimbal mode choices and known
capture categories translate only for display, not as camera commands.

Reviewed translations live in `tools/localization/*.zh-Hans.json`. Run
`python3 tools/build_localization.py` after editing them; `--check` detects a
stale generated catalog. Mandatory hosted tests drive the real Settings picker,
verify a new preference reader and root remount, and capture portrait/landscape
viewport bounds. They do not prove OS-process relaunch or physical rotation.
The system-automation test remains opt-in (`run_xcui`) and has a 15-minute step
limit after cloud screenshot and package-resolution failures. The archive gate
verifies compiled English and Chinese resources in the actual IPA.

### Updating the Installed Test App

Use the same Apple account and the same automatic bundle-ID setting in Sideloadly.
Load the new unsigned IPA and install over the old app; do not uninstall first.
Confirm the installed version is `1.0.0 (3)`. If the signing tool chooses another
identifier, stop rather than deleting the existing app or its saved data.

The self-use feedback action exports a local report and does not submit to the
upstream developer. Do not publish reports from the original build: raw packet
payloads may contain credentials. New exports redact packet payloads, including
older journal lines. Existing diagnostic files are not automatically deleted.

Apple's [Personal Team limits](https://developer.apple.com/help/account/basics/about-your-developer-account)
include provisioning profiles expiring after seven days. Periodic re-signing is
required. [AltStore's Windows guide](https://faq.altstore.io/altstore-classic/how-to-install-altstore-windows)
describes one Windows installation route, not proof of compatibility with this
app. Enter Apple credentials yourself in the signing tool, never in chat or CI.

Compilation and core tests do not verify Bluetooth pairing, camera Wi-Fi,
live-view video or AirPods motion. These need an installed app and physical
hardware. Voice commands and head-tracking improvements are outside this build
setup and require a separate design and device test.
