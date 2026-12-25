---
id: "FEAT.461"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close all of this", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.461 — MMapper fork: the frontend endpoint for Indemma on by default, with a checkbox and a port field in Preferences
## Goal and scope

Playing "beside your own client" (README, "Two ways to play"): the player's client connects to our MMapper fork, MMapper
to MUME, Indemma to MMapper's frontend endpoint (`ws://127.0.0.1:4243`). Until now the endpoint was off by default and
had no setting in MMapper's window: only a line in MMapper's config file, so a new player's MMapper could not be found.
The user, 2026-12-02: "MMapper fork: turn the endpoint on by default (it already accepts only local connections), and
add a checkbox and a port field to MMapper's settings." -> "Yes".

Fact and owner: MMapper's `connection.frontendEnabled` / `frontendPort` (src/configuration/configuration.cpp), read by
MainWindow at start and by Preferences > General.

## Acceptance

- A fresh MMapper config listens on 127.0.0.1:4243; a saved "Frontend protocol enabled=false" stays off.
- Preferences > General > Local Proxy: checkbox "Let Indemma (and other frontend clients) connect on this computer",
  port 1024-65535; both say local connections only; a change takes effect after restarting MMapper.

## Validation

MMapper build (Debug, Ninja) and ctest offscreen: 22 of 23; the red TestClient::defaultCharacterEncodingIsUtf8 reads
the test machine's real MMapper config and fails on every branch (FIX.812). Notes: <storage>/mmapper-frontendcfg/.

## Decisions and evidence

- Live apply not built: FrontendServer is set up once at start and wired to several signals; restarting it while
  MMapper runs is not small. The page says so.

## Handoff / resume

Updated: 2026-12-02 CET
Commit: MMapper feat/frontend-settings
MMapper: https://github.com/lachupe/MMapper.git feat/frontend-settings 4a21604908ae85d5a2cff715331a74494c71a47d
Implemented: default on, checkbox and port field in Preferences > General
Validation: build OK, ctest 22/23 (the red is FIX.812, not this change)
Next action: land with `land.sh --mmapper=feat/frontend-settings` (the Coordinator)
Blockers / unverified: not started with a GUI; not connected to MUME

## Refresh 2026-12-22

Landed: MMapper `lachupe/mume3d` holds the commit of the `MMapper:` line, and configuration.cpp reads the endpoint as on by default. "Next action: land with land.sh" is over. Open: one start of the fork with its window, an independent review.

## Closed by the user, 2026-12-25

> Close all of this

Source: in chat to Orga Small, 2026-12-25. Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
