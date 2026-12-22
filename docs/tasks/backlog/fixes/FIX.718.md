---
id: "FIX.718"
kind: "fix"
status: "superseded"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
superseded_by: "FIX.812"
closed: "2026-12-12"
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

Updated: 2026-11-30 CET
Commit: none
MMapper: https://github.com/lachupe/MMapper.git Indemma 1ffda9565178948e33dc3d7f966e36dbfa86cc7b
Implemented: nothing; filed from the coordinator's landing note.
Validation: none
Next action: make TestClient (and the shared test setup) use a test config.
Blockers / unverified: whether other MMapper tests read getConfig() too.

## Superseded 2026-12-11 by FIX.812

The same ctest, TestClient::defaultCharacterEncodingIsUtf8 reading the real user config; FIX.812 owns the isolation fix. Closed 2026-12-11 in the Track C triage: duplicate of FIX.812.
