---
id: "FIX.718"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.718 — MMapper TestClient::defaultCharacterEncodingIsUtf8 reads the user's real config
## Goal and scope

MMapper's ctest is not hermetic: TestClient::defaultCharacterEncodingIsUtf8 calls getConfig(), which reads the
user's own MMapper settings (~/.config/MUME/MMapper2.conf). Where the user has set a character encoding, the test
fails on a correct build; with an empty XDG config (39/39) it passes. Found by the coordinator, 2026-11-30, landing
FEAT.419's MMapper lines. Owned path: MMapper tests/TestClient.cpp (and the test setup that picks the config).

## Acceptance

- Every MMapper test reads a test-only config (for instance QStandardPaths::setTestModeEnabled(true), or a temporary
  XDG_CONFIG_HOME set by the test), never the user's settings.
- ctest passes the same with the user's real config as with an empty one.

## Validation

MMapper ctest twice: with the user's config in place and with XDG_CONFIG_HOME pointing at an empty folder.

## Decisions and evidence

- The failure is the test's, not the code's: the default encoding is UTF-8 only where no setting overrides it.

## Handoff / resume

Updated: 2026-12-02 CET (Release build session)
Commit: none in Indemma (the change is MMapper's; lands by fast-forwarding indemma)
MMapper: https://github.com/lachupe/MMapper.git fix/test-config-718 2984d7a7ed16b2266e426f475e3205cf72d6446e
Implemented: tests/CMakeLists.txt gives every registered test XDG_CONFIG_HOME=<build>/tests/test-config, emptied by the setup fixture
  TestConfigReset (FIXTURES_REQUIRED on every test): one place, a test added later gets it too. Whether other tests read getConfig():
  yes (TestGroup, TestMainWindow, and those that save the configuration wrote the user's file); all are covered by the one rule.
Validation: arch, RelWithDebInfo, QT_QPA_PLATFORM=offscreen: ctest 24/24 passed, the same with and without XDG_CONFIG_HOME in the caller's
  environment; the user's ~/.config/MUME/MMapper2.conf unchanged (sha256 before and after); the tests wrote their own MMapper2.conf in
  test-config.
Next action: land the MMapper branch (fast-forward lachupe/indemma); then the user's MMapper/libs rebuild as after any MMapper landing.
Blockers / unverified: Linux only by design: QSettings on Windows and macOS use the registry and plist, not XDG (not reported there).
