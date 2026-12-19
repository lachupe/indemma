---
id: "FEAT.678"
kind: "feature"
status: "open"
priority: "P3"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FEAT.678 — Game messages census (b): the lines no source has, from real captures only (wound got, partial cure, potions, end of hunger and thirst)
## Goal and scope

Request: FEAT.419 step 5 (Fable's order, 2026-11-30): "Census (b), the missing lines: only from real transcripts or
captures (the help files have no wound lines; a model reader would invent them). Every line cites a source or is marked
'needs capture'; add a capture of unmatched fight lines."
Outcome: the game lines no source has, taken from real captures, each cited, then added to the line table (indemma-libs
`CombatLines.cpp`) and `data/ui/message_places.json`:
- the line that gives a wound in a fight (no source of six has one; wounds come from `stat` and `info` only);
- which wound a partial cure removed (cure critic: the heal line names none; a `stat` after it settles it today);
- a potion's own start and end lines (`potion` is known from `stat` only);
- the end of hunger and of thirst (the community table has `You do not feel hungry anymore.`, `You are not thirsty
  anymore.`, `You feel less thirsty.`; `You are full.` is said for both);
- MUME's reply to `listen tales`, `listen songs` and bare `ignore`, and the line a player gets when beeped (FEAT.484's
  switch state and beep sound wait for these).
Excluded: lines from help pages or a model's reading; any line without a capture.
Depends on: FEAT.419.
Constraints: docs/current/game-messages.md ("A log is one player's settings, plus additions"); ADR 0123.

Fact and owner: the line table in indemma-libs (`tools/facts.py who affects`).

## Acceptance

- Each line above is quoted with its capture (file and date) in docs/current/game-messages.md, or marked "needs capture".
- Each captured line is read by the line table and has its place row.

## Validation

indemma-libs TestCombatLines for each captured line; `tests/test_message_places.py`; the census run.

## Decisions and evidence

- docs/current/game-messages.md, the catalogue's "Not read, or unknown" column (FEAT.419).

## Handoff / resume

Updated: 2026-12-19 CET
Commit: none
Implemented: none
Validation: none
Next action: a capture plan: which commands and fights in a live session (with the user's word before any live play)
Blockers / unverified: needs live captures
