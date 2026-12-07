---
id: "FIX.862"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "bdc3e4337e0f 2026-12-04"
prove_by: "startup_in_game_smoke"
stage: "shots"
stage_note: "Proof deferred: native core required; runs on the test machine. Recorded prove checks pass on 2bf649aade; standalone exit LEAK failure waits for FIX.986. Record-only handoff; no rerun."
---

# FIX.862 — Logged in while the game still loads: the room card stays 'At the menu' with its line twice, though the character is in
## Goal and scope

The user, 2026-12-04, logging in while the game still loaded (Starting Indemma 28 %, compiling shaders): "I was allowed
to login into still loading game. Was this planned?" Logging in during the load is by design (the loading line moves
above the action bar in play). But the screen showed MUME's in-game welcome (last login, free rent, streak, hungry,
thirsty) and the auto commands (info MMXP, prac, stat) had run, while the room card still read "At the menu" with its
line "No character is in the game. MUME is at its account menu." twice (once as the card's text, once more under it),
and the world stayed dark. Find which state decides the card (away_words "menu") and why it stays at the menu once the
character is in during the load; and why the line shows twice.

Fact and owner: the away card's state (src/runtime/app/away_words.gd); look up its row with `tools/facts.py who`.

## Acceptance

- Logged in during the load, the card leaves "At the menu" when the character is in.
- The away card's line shows once.

## Validation

A smoke that logs in with the map still loading; the user's look online.

## Decisions and evidence

- Picture: the user's screenshot of 2026-12-04 (session images, 5.png).

## Handoff / resume

Updated: 2026-12-04 CET

## Proof (2026-12-04, verify backlog)

The landing commit bdc3e4337 holds the rule in tests/startup_in_game_smoke.gd (logs in with no map: the card leaves the menu, its line once).
