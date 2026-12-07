# Self-use iOS cloud build

This fork can validate the original iOS app from Windows using the
`Self-use iOS build` GitHub Actions workflow. It does not change camera behavior.
The workflow runs on a public repository only, on GitHub-hosted macOS, and has
no release, publishing, signing or scheduled steps.

## Build

1. Push build changes to `ci/self-use-ios`. The workflow starts automatically.
2. Open the run in the repository's Actions tab.
3. After success, download the `self-use-ios-<run number>` artifact within seven days.

The workflow can also be started manually after its file exists on the default
branch. Changes should remain on a branch and go through review before merging.

The job uses the existing `opencine-pins.txt` dependency revision, runs repository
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

A free-account version needs a separately designed and tested manual-network
connection path. This workflow does not implement that adaptation. Do not assume
that signing the original IPA will provide a working camera connection.

Apple's [Personal Team limits](https://developer.apple.com/help/account/basics/about-your-developer-account)
include provisioning profiles expiring after seven days. Periodic re-signing is
required. [AltStore's Windows guide](https://faq.altstore.io/altstore-classic/how-to-install-altstore-windows)
describes one Windows installation route, not proof of compatibility with this
app. Enter Apple credentials yourself in the signing tool, never in chat or CI.

Compilation and core tests do not verify Bluetooth pairing, camera Wi-Fi,
live-view video or AirPods motion. These need an installed app and physical
hardware. Voice commands and head-tracking improvements are outside this build
setup and require a separate design and device test.
