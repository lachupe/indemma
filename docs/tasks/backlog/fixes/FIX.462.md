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

Updated: 2026-11-12 (Europe)
Commit: none
Implemented: nothing
Validation: none
Next action: read why 220, 238, 902, 116112 are not held (deck_held) and whether their words call for a crossing over
open water
Blockers / unverified: the heights are read from shipped data, not seen in the game
