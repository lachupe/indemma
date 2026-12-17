---
id: "FIX.812"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.812 — MMapper test TestClient::defaultCharacterEncodingIsUtf8 reads the real user config (~/.config/MUME); a test must not
## Goal and scope

MMapper's ctest `TestClient::defaultCharacterEncodingIsUtf8` reads the running user's real MMapper2.conf. On the test
machine that file saves `Character encoding=0` (Latin-1), so the test fails on every branch there. A test must run on
its own settings: give the test an isolated QSettings (a temporary organization/application name or
QStandardPaths::setTestModeEnabled(true)) so it sees only defaults. Found by the FEAT.461 worker, 2026-12-02.

Fact and owner: none (a test isolation fix in MMapper's tests).

## Acceptance

- The test passes on a machine whose real MMapper config saves another encoding, and never reads or writes ~/.config/MUME.

## Validation

ctest offscreen on the test machine: 23 of 23.

Named checks: the MMapper unit test (ctest in the MMapper checkout) TestClient::defaultCharacterEncodingIsUtf8 uses isolated settings and passes on a machine whose real config saves another encoding.

## Decisions and evidence

- Log: <storage>/mmapper-frontendcfg/ctest.log.

## Handoff / resume

Updated: 2026-12-02 CET
Commit: none
Implemented: none
Validation: none
Next action: isolate the test's settings in MMapper (branch off mume3d)
Blockers / unverified: none

## Note 2026-12-11 (Track C triage)

FIX.718 (superseded here) asks the same, and adds: check whether other MMapper tests read getConfig() too, not only TestClient.

## Branch notes 2026-12-16 (branch cleanup)

Notes from branch chore/record-718 copied 2026-12-16; branch deleted. FIX.718 (superseded by this ticket) was worked in MMapper on branch `fix/test-config-718` (lachupe/MMapper, still on the remote; its tip was 2984d7a, spelled out here without an `MMapper:` line on purpose: land.sh would push that branch to the MMapper target when this record lands; put the full line in when the MMapper change is meant to land): tests/CMakeLists.txt gives every registered test `XDG_CONFIG_HOME=<build>/tests/test-config`, emptied by the setup fixture `TestConfigReset` (FIXTURES_REQUIRED on every test, so a test added later gets it too). Other tests that read getConfig(): TestGroup, TestMainWindow and those that save the configuration (they wrote the user's file); all covered by the one rule. Validation then (arch, RelWithDebInfo, QT_QPA_PLATFORM=offscreen): ctest 24/24 with and without XDG_CONFIG_HOME in the caller's environment; the user's ~/.config/MUME/MMapper2.conf unchanged (sha256 before and after). Linux only by design: QSettings on Windows and macOS use the registry and plist, not XDG. Next action: land the MMapper branch (fast-forward lachupe/indemma), then the user's MMapper/libs rebuild.
