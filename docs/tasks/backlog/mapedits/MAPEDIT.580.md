---
id: "MAPEDIT.580"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
implementers: ["17 orphaned map edits from Mapedits", "3c62fd97-50b1-44a3-9966-0f198f3d4c4e", "5ca783d7-c4f8-40ba-9cc1-e11b40cb304e", "Mapedit orphans", "Mapedits"]
landed: "28b562ca1a86 2026-12-28"
landed_work: "291312e8e367"
review: {"reviewer": "Fresh Opus review of orphan batch", "model": "opus", "day": "2026-12-27", "sha": "9b8c5f559c", "verdict": "land", "check": ["test_city_fillers.py"], "remaining": "The open question stands and no picture after the bake.", "source": "Opus re-review at 9b8c5f559c, 2026-12-27", "topic": {}, "recorded_by": "5ca783d7-c4f8-40ba-9cc1-e11b40cb304e", "landed": "28b562ca1a86 2026-12-28"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# MAPEDIT.580 — Ost-in-Edhil: filler buildings in every empty cell of the 3x3 block west of 13303 Cobblestone Street

## Request

Request: The user, Ost-in-Edhil, from 13303 Cobblestone Street: "literally every hole" in the 3x3 block west of 13303 gets placeholder buildings; named cells 1w, 1w1n, 3w, 3w3n (relative to 13303). Filler houses only (no rooms, no exits); match the city: ruined elven stone, same scale as the drawn houses there.
Rooms / stable keys: 13303 Cobblestone Street (Ost-in-Edhil) and the 3x3 block to its west
Expected result: every empty cell (no room, no building) of that block holds a filler building in ruined elven stone

Small compatible requests share one batch owner/worktree and validation report;
follow the batch workflow in `docs/agent-workflow.md`.

## Edit and acceptance

Batch / shared handoff: unassigned
Map identity: current main map
Authoring frame / displayed frame: <fill when processing>
Edit / owned layer entries: filler house entries in the overlay (hand fix, no new rule), provenance: user request 2026-11-13
Undo: overlay journal entries of this ticket
Undo restores: before values from the journal
Dependencies / unresolved choices: FEAT.278 (S8, the general city holes filler, P3) comes later and may replace these entries; keep them marked as hand fillers

## Result and handoff

Geometry acceptance: not checked
Focused checks / batch quick gate: none yet
Found refresh: not needed
Visual acceptance: not inspected
Branch / SHA / dirty paths: none
Status / next action / blockers: open; next: process in a map-edit batch

## Outcome 2026-11-13 (batch 1113)

Skipped 2026-11-13 (batch 1113, no edit made).

## Open questions

- The hand layer has no way to put a building in a cell without a room: props and house models hang on a room (`hand` props, `house_model`), and the rules' houses come from spaces of rooms. A filler house in an empty cell of the 3x3 block west of 13303 needs a new kind of overlay entry (a roomless `filler` building: cell, model, culture, provenance) and its reader in the layout/bake, which is code, not a hand line: it is the FEAT.278 mechanism. Question for the lead: do FEAT.278's hand-filler entry type first (then these nine cells are data), or accept a one-off using a room-less prop list at the cell? The model is clear: ruined elven stone, the scale of the drawn houses (the Ost-in-Edhil ruin houses of assets/town/meshy-elven).

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: a landing or hand spec names it; verify pictures before the user

## Map-edit package 2026-12-21

The cause is not a placement on the map. FEAT.278 covers it; this place is in its note of 2026-12-21.

## Independent review 2026-12-27 · 9b8c5f559c · Fresh Opus review of orphan batch

- reviewer: Fresh Opus review of orphan batch
- model: opus
- day: 2026-12-27
- sha: 9b8c5f559c
- verdict: land
- check: test_city_fillers.py
- remaining: The open question stands and no picture after the bake.
- source: Opus re-review at 9b8c5f559c, 2026-12-27
- recorded_by: 5ca783d7-c4f8-40ba-9cc1-e11b40cb304e

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
