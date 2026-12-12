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
