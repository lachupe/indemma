---
id: "FIX.462"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "22f90e8e691e 2026-12-17"
review: {"reviewer": "Stabilize evidence review, Sonnet worker list 00", "model": "Claude Sonnet", "day": "2026-12-23", "sha": "53801977dd", "verdict": "land", "check": ["test_arch_verdicts.py"], "source": "storage/topics/stabilize-1223/verdicts-00.md; the named tests ran green on 53801977dd on 2026-12-23", "landed": "22f90e8e691e 2026-12-17", "topic": {}, "recorded_by": "unregistered"}
stage: "live"
stage_note: "Missing to close: the builder's name, to know the review is independent (ticket_review.py attribute FIX.462 --session=NAME)"
implementers: ["session of commit c7c09aba06, name not recorded"]
---

# FIX.462 — Unheld bridge decks sit almost on the water with no arch (220, 238, 902, 116112)
## Goal and scope

Four bridge decks over water that are not held by the arch rule (no `river` held in heights.json `fixed`, so
settle.arch_rise() gives them no arch) stand only 0.1-0.6 over the water: 220, 238, 902, 116112. A player sees the deck
lying almost on the river, with no room under it. Found by the FEAT.164 arch worker (fix/bridge-arch, 2026-11-12);
not checked in the game.

## Acceptance

- Every bridge or deck over water either clears the water's surface by a passable height (the FEAT.164 rule) or is a
  deliberate low ford/pontoon by its words.
- One rule decides it (settle.deck_held / arch_rise), no hand rows per bridge.

## Validation

Preview of the planes stage plus captures of the four rooms; tests/test_arch_verdicts.py extended with the rule.

## Decisions and evidence

- FEAT.164 Fable decision B1 (storage-notes/coordinator/FABLE-DECISIONS-1112.md): arch at most 1/8 of the span, crown
  underside 1.5 over the water.

## Handoff / resume

Updated: 2026-12-17 (Europe), round 2 after the review's HOLD
Commit: fix/462-unheld-deck-clearance-1217
Implemented: one owner, bridge.passage: settle.passage_floor(level) = the water stage's reach level + BRIDGE_CLEARANCE_MIN +
DECK_UNDERSIDE (the deck's underside clears the water by 1.5). Cause: settle_surface() lifted an unheld deck (and a deck in its river's
own cell) to its own guess of the river's level + 1.5, without the underside; the guess is the mean of the course ends before the dip,
1.5 over the reach the water stage levels in the normal case (decks 3.0 over the water) and under it at the sea (220, 238, 902, 116112
over reach 48 at the sea's 0: 0.19-0.86). Both settle lifts deleted (the held branch's max with the guess too, and the settle's own arch
count); the floor stage (fine_stage, after hand.water_floors() levels the reaches with water_levels(), the rule the water stage reads)
raises each deck its banks rise to level to passage_floor() in deck_floor.deck_floor() (rim_decks(); the banks' ramps and `across`
follow). A deck in its river's own cell (7619) records `over` (its rooms of water) and takes the highest. Held decks keep their arch
(arch_verdicts on water.json), whose least rise is the same passage_floor(). The branch's round-1 arch of unheld decks is gone.
Level, not arched (decision): main's meaning stands, an unheld deck's banks rise to it, level; no ADR asks for an arch (ADR index
"bridges": 0108, 0228, 0249, 0332 none on it) and the words (planks, a tree trunk, pine boards) want no hump; round 3's "deck at its
banks' level, the clearance a minimum" is kept.
Old way forbidden: facts row bridge.passage forbids BRIDGE_CLEARANCE_MIN outside settle.py. Drawn check: bake/verification/checks.py
deck_passage (rule): every deck over water in the shipped heights.json, held or not, arched or not, read against water.json; on today's
world it lists exactly 220, 238, 902, 116112 (7619 has no `over` record until the bake).
Decks that change (shipped floors, water.json levels): rise 220 0.608->2.200 (+1.59), 238 0.190->2.200 (+2.01), 902 0.656->2.200
(+1.54), 116112 0.859->2.200 (+1.34), 7619 21.141->21.606 (+0.47, underside 1.03 over 19.41 before). Fall, where the guess lift was
binding (decks 3.0 over the water: they stand at their higher bank, still over the passage): 2791 -0.13, 3080 -0.46, 3184 -0.13,
11924 -0.80, 12637 -0.12, 96230 -0.09, 116180 -0.43, 116798 -0.33; likely too (the lift binding with a river let down later, an
estimate from today's banks): 3473, 7014, 7176, 8537, 9124, 11216, 12151, 12156, 21229, 96263, 117014, 184 (to their higher bank).
Exact list: the bake's fine report `decks_raised` and the heights.json `fixed` diff.
Validation: tests/test_arch_verdicts.py (passage, arch, deck_floor, deck_water, rim_decks, read-back on made-up decks),
tests/test_bake_rules.py check_settle (no guess lifts a deck).
Next action: lands with a release bake (floor stage 3 and planes); the drawn check deck_passage must read 0; pictures of 220, 238,
902, 116112, 7619 and two falling decks (3080, 11924) from the bank: a visible change, needs a look.
Blockers / unverified: not baked; the floor stage's reach levels are assumed equal to water.json's (the read-back catches a gap).

Capture rooms: 220, 238, 902, 116112, 7619, 3080, 11924

(Older handoff below, history.)

Updated: 2026-11-12 (Europe)
Commit: none
Implemented: nothing
Validation: none
Next action: read why 220, 238, 902, 116112 are not held (deck_held) and whether their words call for a crossing over
open water
Blockers / unverified: the heights are read from shipped data, not seen in the game

## Retake 2026-12-19

The verifier could not answer from the pictures (tools/verify_tickets.py apply): all twelve pictures look down on the decks (220 timber deck, 238 grey stone deck, 902 long brown deck); from above the gap between deck underside and water cannot be read (902-play-north hints at posts under the south end, nothing more). 116112 and the falling decks 3080, 11924 are not captured.
Missing view: 220, 238, 902 and 116112 each from the bank at eye height, looking along the water at the deck's side, so the room under the deck shows

## Independent review

Reviewer: a fresh reviewer, second round, 2026-12-17. Judged SHA: c7c09aba06. That is older than what landed: the landed commit 22f90e8e69 was made on top of it. Verdict: LAND, "visible change: needs the pictures the notes list after the bake". Original: <storage>/ticket-analysis-1216/deck-462-r2-review.md.

## Independent review 2026-12-23 · 53801977dd · Stabilize evidence review, Sonnet worker list 00

- reviewer: Stabilize evidence review, Sonnet worker list 00
- model: Claude Sonnet
- day: 2026-12-23
- sha: 53801977dd
- verdict: land
- check: test_arch_verdicts.py
- source: storage/topics/stabilize-1223/verdicts-00.md; the named tests ran green on 53801977dd on 2026-12-23
- recorded_by: unregistered
