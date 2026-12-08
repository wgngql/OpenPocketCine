# Bilingual Build 3 Implementation Plan

> **For agentic workers:** Use superpowers:subagent-driven-development or executing-plans. Keep each worker's file ownership disjoint.

**Goal:** Deliver one iOS self-use IPA with persistent English / Simplified Chinese selection, preserving build-2 connection, picture and layout behavior.

**Architecture:** The app owns language preference and a main-bundle string catalog. The root injects locale without replacing its identity. Shared UI localizes semantic labels at presentation boundaries; camera identities, SSIDs, paths, numbers and protocol values remain verbatim. A single optional language row extends existing Settings > System.

**Tech Stack:** SwiftUI, Foundation, String Catalog, XcodeGen, Python resource checks, GitHub-hosted Intel macOS.

## Scope Update

The operator explicitly prioritized the bilingual package on 2026-12-08. AP activation repair,
transient blur during interface switching and layout redesign are deferred. The earlier combined
design remains background; this plan supersedes its build-3 delivery scope. Reference apps are
research only, not replacements, compatibility claims or permission to copy their interfaces.

## Tasks

- [x] Add portable language-contract tests: English default/fallback, Simplified Chinese identity,
  stable stored values and native language names. Trigger the self-use branch workflow and observe
  missing APIs fail before implementation. Add catalog contract checks before catalog generation.
- [x] Add `AppLanguage.swift` in the app's portable target. Bind the app root and Settings row to
  `OpenPocketCine.language` using AppStorage. Inject locale around the existing root, never `.id(locale)`.
- [x] MonitorUI worker owns semantic localization in `Sources/MonitorUI/` and translations in
  `tools/localization/monitor-ui.zh-Hans.json`. Do not localize device/user data or change layout.
- [x] Camera-controls worker owns `Sources/OpenCineCameraControls/` localization and its optional
  Settings language-source row, plus `tools/localization/camera-controls.zh-Hans.json`.
- [x] Parent owns app-specific localization and `tools/localization/app.zh-Hans.json`, catalog
  generation/verification, the shared dependency bootstrap and pinned user-fork integration.
- [x] Generate `ios/OpenPocketCine/Resources/Localizable.xcstrings` from the three structured
  translation fragments. Detect conflicting duplicates, invalid placeholders and empty strings.
  Keep English source values intact. Include explicit Chinese keys for visible connection, gimbal,
  system and report actions; unknown values fall back to English.
- [x] Add native checks for language persistence, lookup and verbatim user-data presentation.
  Exercise language selection and screenshots in simulator portrait and landscape when available.
- [x] Get separate-context code/resource review. Run portable tests, native tests, metadata and
  resource checks. Report platform-infrastructure failures rather than calling all CI green.
- [x] Build app / Watch build 3. Verify the actual IPA includes the self-use flag, correct source,
  matching Watch build, English and Chinese resources, no provisioning profile and valid ZIP CRC.
  Download, reverify locally, retain build 2 and write concise Chinese update instructions.
- [x] Update parity and handbook setup notes. Keep changes on branches and PRs in user-owned forks;
  do not merge, publish a release, upload signing credentials or change camera recording settings.

## Acceptance

English remains selectable and the default for existing installs. Chinese persists after restart.
Switching while the existing fake live session is owned does not create a new connection or camera
command. Data such as a camera named `Continue` stays verbatim. Existing cover-based motion safety
is preserved. Chinese controls fit existing dimensions; no speculative renderer/network fixes are
part of this package. Actual camera continuity and readability require the operator's device test.

## Qualification Record

- Test-first cloud run `47993214940` failed on the missing `AppLanguage` API before implementation.
- Local resource tests failed on the missing catalog before generation. The initial 818-entry
  catalog passes six resource/builder tests and four synthetic IPA-validator tests.
- Separate-context reviews found format validation, duplicate-key handling, display casing and
  identity-as-phase issues. Each has a scoped fix and review follow-up; no blocking finding remains.
- Run `48045951264` was deliberately canceled after its portable tests passed, to include those
  review fixes before completing native compilation. It produced no installable candidate.
- Run `48047031424`, source `b341ee1`, passed 87 portable and 20 native tests with no skips.
  System automation failed at the first screenshot request, before switching language; no IPA.
- Run `48052425377`, source `770c33e`, repeated the native success, then stalled in the second
  Xcode invocation at `Resolve Package Graph`. It was canceled; no IPA. The build now reuses
  downloaded packages with the resolved versions and no remote update checks.
- Mandatory hosted integration now drives the actual Settings picker and language scope,
  checks the same session/page and root lifetime, rereads saved preferences after a root remount,
  and captures real UIKit renderings at portrait/landscape bounds. The system-automation suite
  is retained as an opt-in 15-minute check. Process relaunch, touch hit-testing, physical rotation
  and camera continuity remain operator/device qualification, not hosted-test claims.
- The app review is stacked in user-fork PR 3; shared UI is in user-fork PR 1. Neither is merged.
- Run `48074837779`, source `17888c2` and shared pin `f6de975`, passed 87 portable
  and 21 native tests with zero failures. Hosted screenshots and the unsigned app/Watch
  archive succeeded. The downloaded IPA passed local metadata, language and ZIP checks:
  SHA256 `98238db9bc178f3c2043829d57c6c3f649889eefa6ab785759fbd1e62fe0c08f`.
  The optional process-level XCUI check was not run. This is retained qualification evidence,
  not the final terminology-corrected delivery.
- On 2026-12-09 the operator requested a DJI terminology review before delivery. A separate
  review identified active-link, LUT-look, axis and pairing-copy corrections. The catalog
  now has 842 entries, including missing gimbal/capture terms. Extended resource tests
  failed on the old translations first, then passed after corrections. A new hosted capture
  test checks translated vocabulary while an unknown value remains verbatim. A fresh cloud
  qualification is required for these final presentation corrections.
- Review caught that Foundation's `String(localized:locale:)` formats with the
  locale but does not select its translation language. The gimbal adapter now
  selects an explicit main-bundle language resource using the injected locale.
  Run `48103130423` was canceled early to include this correction and a hosted
  gimbal-language regression test in the final candidate.
- Run `48104230689` passed the portable/native gates, API export, device archive
  and IPA validation. Artifact creation then failed with `ENOTFOUND`; the run has
  no downloadable artifact. This is not a delivered package. The workflow now
  retries artifact retention up to three times and still fails if all attempts
  fail. No product code changes accompany this delivery retry.
- Final run `48112838817`, app `527fc61` and shared pin `a707fbe`, succeeded:
  87 portable tests, 23 native tests with zero failures, compiled API export,
  app/Watch build-3 archive, IPA gate and artifact upload. The optional XCUI suite
  was not run. Local revalidation passed; both compiled language dictionaries
  exactly match all 842 source entries. Chinese portrait/landscape screenshots
  were inspected with the correct selected language and readable controls.
- Delivered `.local/install-build-3/OpenPocketCine-build-3-unsigned.ipa`,
  19,237,168 bytes, SHA256
  `d6feb54e0dc901b18fc7be65ca1d3041f147b778ba3c62e7f352c9baa757c0db`.
  The folder includes Chinese installation instructions and verification metadata;
  build 2 remains untouched. Physical installation, AirPods operation, real camera
  continuity and independent AP activation remain operator qualification.
