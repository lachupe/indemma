---
id: "FEAT.252"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted cities and instances list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.252 — Kits study 2 captures: the 24 places of section A.5, before any kit change
## Goal and scope

The 'before' pictures every kits-study-2 record (FEAT.240-250, FEAT.253) validates against: off-screen captures on the test machine of the 24 places in STUDY.md section A.5 (one per kit and state: dwarven, ruined and defiled dwarven, elven street and house, elven place in cut rock, mannish street and alley, the Prancing Pony, Numenorean lane and corners, plain dungeon, orcish hewn, orc camp, cut rock under trolls, cave kit, timber look, ents, defiled elven, function pairs), each 'along' a run of rooms at eye height and 'over' the named room with the play camera, as A.5 lists room ids and directions.
Owned: a capture script or set under tools/ (reuse tools/world_capture.gd / tools/batch_captures.sh), output to storage/ (scratch) with a copy of the set beside the study in indemma-knowledge.

## Acceptance

- All 24 places captured on main before any kits-study-2 change lands, named by A.5 row number.
- The set is re-runnable on any later commit with one command, so each kit record can show before/after.
- Nothing in data/world or the bake changes.

## Validation

Off-screen only (CAPTURES), on the test machine (tools/machine.sh TEST_HOST); a look at each picture against its A.5 camera note. No quick_gate tests change unless a tool is added (then quick_gate + handover_check).

## Decisions and evidence

Source: kits study 2 (indemma-knowledge proposals/kits-study-2-1112, STUDY.md), ticket 1; filed on the user's word, 2026-11-12 ("Yes, file both"). Do this first: the look records use these as their 'before'.

## Handoff / resume

Updated: 2026-11-12 (Europe/Berlin)
Commit: filed on tickets/kits-study-2-1112
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: nothing yet
Validation: none yet
Next action: see Goal
Blockers / unverified: none

## Closed by the user, 2026-12-25

> Close

Source: in chat to Orga Small, 2026-12-25 (pasted cities and instances list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
