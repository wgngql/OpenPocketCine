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

- [ ] Add portable language-contract tests: English default/fallback, Simplified Chinese identity,
  stable stored values and native language names. Trigger the self-use branch workflow and observe
  missing APIs fail before implementation. Add catalog contract checks before catalog generation.
- [ ] Add `AppLanguage.swift` in the app's portable target. Bind the app root and Settings row to
  `OpenPocketCine.language` using AppStorage. Inject locale around the existing root, never `.id(locale)`.
- [ ] MonitorUI worker owns semantic localization in `Sources/MonitorUI/` and translations in
  `tools/localization/monitor-ui.zh-Hans.json`. Do not localize device/user data or change layout.
- [ ] Camera-controls worker owns `Sources/OpenCineCameraControls/` localization and its optional
  Settings language-source row, plus `tools/localization/camera-controls.zh-Hans.json`.
- [ ] Parent owns app-specific localization and `tools/localization/app.zh-Hans.json`, catalog
  generation/verification, the shared dependency bootstrap and pinned user-fork integration.
- [ ] Generate `ios/OpenPocketCine/Resources/Localizable.xcstrings` from the three structured
  translation fragments. Detect conflicting duplicates, invalid placeholders and empty strings.
  Keep English source values intact. Include explicit Chinese keys for visible connection, gimbal,
  system and report actions; unknown values fall back to English.
- [ ] Add native checks for language persistence, lookup and verbatim user-data presentation.
  Exercise language selection and screenshots in simulator portrait and landscape when available.
- [ ] Get separate-context code/resource review. Run portable tests, native tests, metadata and
  resource checks. Report platform-infrastructure failures rather than calling all CI green.
- [ ] Build app / Watch build 3. Verify the actual IPA includes the self-use flag, correct source,
  matching Watch build, English and Chinese resources, no provisioning profile and valid ZIP CRC.
  Download, reverify locally, retain build 2 and write concise Chinese update instructions.
- [ ] Update parity and handbook setup notes. Keep changes on branches and PRs in user-owned forks;
  do not merge, publish a release, upload signing credentials or change camera recording settings.

## Acceptance

English remains selectable and the default for existing installs. Chinese persists after restart.
Switching while the existing fake live session is owned does not create a new connection or camera
command. Data such as a camera named `Continue` stays verbatim. Existing cover-based motion safety
is preserved. Chinese controls fit existing dimensions; no speculative renderer/network fixes are
part of this package. Actual camera continuity and readability require the operator's device test.
