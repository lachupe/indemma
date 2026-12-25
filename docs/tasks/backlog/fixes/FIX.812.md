---
id: "FIX.812"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "ed7966f6c531 2026-12-17"
implementers: ["old bugs pass 2026-12-17"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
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

## Fix 2026-12-17 (old bugs batch 16)

Still open on MMapper `mume3d`: nothing in tests/CMakeLists.txt isolates the settings, and FIX.718's commit
sat unmerged on `fix/test-config-718` (based on the older `indemma` line). The test machine's
~/.config/MUME/MMapper2.conf saves `Character%20encoding=0`; TestClient run on it fails
defaultCharacterEncodingIsUtf8 ("Compared values are not the same").
Carried onto `mume3d` unchanged as branch `fix/812-test-config-1217` (one commit, tests/CMakeLists.txt: every registered
test gets XDG_CONFIG_HOME=<build>/tests/test-config, emptied by the setup fixture TestConfigReset, FIXTURES_REQUIRED on
every test). Validation on the test machine, RelWithDebInfo -j 12, QT_QPA_PLATFORM=offscreen: ctest 24/24; the user's
MMapper2.conf unchanged by sha256; the tests' own settings written under build/tests/test-config. Land with
`--mmapper=fix/812-test-config-1217` (fast-forward of `mume3d`). No bake, no Godot change. The user's mapper needs no
rebuild for this (tests only).

MMapper: https://github.com/lachupe/MMapper.git fix/812-test-config-1217 a7ca8abe3975aceb1a4910d34cebf04503a709a2

## Verification 2026-12-19: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no look needed (an MMapper test-settings fix), but the note says 'Implemented: none', so there is nothing to accept

Pictures:

## Refresh 2026-12-22

Landed 2026-12-17: ed7966f6c5 here.
MMapper `lachupe/mume3d` holds the commit of the `MMapper:` line. The verdict "failed" of 2026-12-19 judged the old line "Implemented: none" in the handoff, not the code. Reviewed before landing (the record did not say so): ready to land, record remarks fixed (<storage>/ticket-analysis-1216/oldbugs-16-review.md). The named check is MMapper's ctest (24 of 24 in the record).

## Sweep 2026-12-24

Fixed: MMapper a7ca8abe39 on the branch mume3d gives every test settings of its own (tests/CMakeLists.txt:628-638). The failed verdict of 2026-12-19 judged an old line. <storage>/topics/bugfixing-1223/sweep-oldest-50.md

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
