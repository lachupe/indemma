---
id: "FEAT.901"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
implementers: ["f4f9633d-52e8-5090-b45b-3bb6686d665e"]
review: {"reviewer": "indemma-reviewer", "model": "opus", "day": "2026-12-29", "sha": "0ddbc381d686", "verdict": "land", "check": ["key_presses_smoke"], "source": "review agent, delta after its hold, 2026-12-29", "topic": {}, "recorded_by": "f4f9633d-52e8-5090-b45b-3bb6686d665e"}
---

# FEAT.901 — A combo fires as the first of its two keys is let go; a key of a combo acts alone only when pressed alone
## Goal and scope

Request: "I want to bind W to fire on release and clean only, with no other keys pressed. I want to bind W+E (W holding) to fire on release or E, and not trigger W on further release of W, because WE already fired. This is the only option. At the same time Alt+1 should fire on holding alt and pressing repeatedly 1 - on every press" (the user, 2026-12-29)
Outcome: with W+E bound, hold W and tap E runs the combo as E is let go, once a tap; W let go after gives nothing; W alone acts on release only when no other key was pressed. No modifier needed.
Left out: the shipped keys stay as they are; no combo ships.
Constraints: ADR 0598 (revises ADR 0483 item 1).

Fact and owner: input.binding (`src/runtime/hud/key_presses.gd:press`)

## Acceptance

- W held, E tapped twice: the combo twice; W let go: nothing.
- W alone: walks when let go. W with any other key pressed over it: nothing.
- Alt held, 1 tapped three times: three runs, each on press.
- A combo with a modifier ended by the modifier runs once. A cut-off release runs none.

## Validation

- `key_presses_smoke` (the pure rules, and in the game with a recording link); `key_cycles_smoke`, `peeks_smoke` for regressions.

## Decisions and evidence

- Which key is let go first does not matter, and of two waiting keys no combo joins only the later one runs: Claude's reading, told to the user.

## Handoff / resume

Updated: 2026-12-29
Commit: branch `feat/clean-combos-1229`
Implemented: `KeyPresses.release()`, `_waited()`
Validation: landing gate PASSED and 10 key tests of 10 @ 0ddbc381d6 on the rented machine; review: land
Next action: land
Blockers / unverified: none

## Independent review 2026-12-29 · 0ddbc381d686 · indemma-reviewer

- reviewer: indemma-reviewer
- model: opus
- day: 2026-12-29
- sha: 0ddbc381d686
- verdict: land
- check: key_presses_smoke
- source: review agent, delta after its hold, 2026-12-29
- recorded_by: f4f9633d-52e8-5090-b45b-3bb6686d665e
