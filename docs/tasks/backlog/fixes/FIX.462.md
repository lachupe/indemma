---
id: "FIX.462"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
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

Updated: 2026-12-17 (Europe)
Commit: fix/462-unheld-deck-clearance-1217
Implemented: still present on main 1a36bd05f7: 238 0.19, 220 0.61, 902 0.66, 116112 0.86 over their reach's level (water.json), `held`
false, `arch` 0; every other unheld deck over a river clears it by 3 or more. Their words want a passage (220: "put a boat on it, and
sail"; 238 over the Lhun; 902 hostile waters below; 116112 a stream below), none a ford or a pontoon. Cause: the settle lifts an unheld
deck to BRIDGE_CLEARANCE_MIN over its own guess of the river's level (the mean of the river's course ends before the dip), and the water
bake sets the reach's level after it, on the final land; arch_verdicts(), the one stage that sees both, gave the passage only to held
decks. Now settle.arch_rise(clear, held): every deck's crown underside clears the reach's level by BRIDGE_CLEARANCE_MIN (the passage);
a held deck rises further toward BRIDGE_CLEARANCE as before; an unheld deck clear of the water stays at its banks' level. On today's
floors the four rise 2.01, 1.59, 1.54, 1.34 (16-unit decks); no other bridge changes. Fact row bridge.arch added.
Validation: tests/test_arch_verdicts.py (the rule on made-up decks, held and not; the shipped read-back).
Next action: lands with a release bake (planes stage writes the arch); pictures of 220, 238, 902, 116112 from the bank and the water.
Blockers / unverified: not seen in the game.

Capture rooms: 220, 238, 902, 116112

(Older handoff below, history.)

Updated: 2026-11-12 (Europe)
Commit: none
Implemented: nothing
Validation: none
Next action: read why 220, 238, 902, 116112 are not held (deck_held) and whether their words call for a crossing over
open water
Blockers / unverified: the heights are read from shipped data, not seen in the game
