---
id: "FEAT.416"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted HUD and MMapper list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.416 — MMapper fork: merge upstream master into Indemma; its map shows when the user runs it
## Goal and scope

The user (2026-11-29): "In mmapper branch re-enable the map showing, if the user starts it. Update it to the latest
origin main btw."

The patched MMapper (fork branch `mume3d`, the "existing" choice of FEAT.415) pauses its map rendering while a frontend
is attached (fork commit "Pause map rendering while a frontend client is attached (P.0)"). When the user starts MMapper
himself, its map shows as usual while Indemma is attached. Also merge upstream MMapper (`origin` = MUME/MMapper; its
default branch is `master`) into `mume3d` (5 commits behind on 2026-11-29). Then bring the core branch `exp/core-backend`
along (merge `mume3d` into it; "Keeping in sync" in its CORE-BACKEND.md; the core branch is on lachupe).

## Acceptance

- MMapper started by the user draws its map while Indemma is attached; nothing else of the pause's purpose is lost (if it
  was for performance, say what it costs).
- `mume3d` contains upstream master; MMapper's ctest passes; Indemma's protocol smokes pass against it.
- `exp/core-backend` merged forward, its ctest passes.

## Validation

MMapper ctest (QT_QPA_PLATFORM=offscreen) on both branches; Indemma protocol_frames/protocol smokes.

## Decisions and evidence

Only the integrator pushes `mume3d` on lachupe: the worker hands over branch + SHA.

## Handoff / resume

Updated: 2026-11-29 Europe/Berlin
Commit: none (ticket only)
Implemented: nothing yet.
Validation: none.
Next action: the laptop's sub-session.
Blockers / unverified: whether "if the user starts it" means "always when started by hand" (assumed) or a setting.

## Upstream 26.12 merged 2026-12-21

Fork branch merge/upstream-26.12 @ e56e83e2 (lachupe) holds upstream 4e53da7b (v26.12.0 and later) and our mume3d 873286ac; ctest 28/28. Core branch feat/upstream-26.12 @ 309c8a90 in indemma-libs; ctest 32/32. Lands after the client's FIX.1337 (channel copies): the new core makes MUME send speech twice. Not touched: the map showing when the user starts MMapper, so this ticket stays open for it.

## The user's answer, 2026-12-22

On starting MMapper once and checking that its map shows: "will do". It waits for the landing of MMapper d7b464aa and the rebuild of build-frontend; the session "C++ libraries and sync: finish and land" tells them when it is ready.

## Note 2026-12-22

2026-12-22 23:42: the user's MMapper is rebuilt from lachupe/mume3d f1516c542e with libraries 780a841e14 (build-frontend, exit 0). It is ready for the user to start once and check that its map shows; that check is what keeps this ticket open.

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted HUD and MMapper list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
