---
id: "FEAT.129"
kind: "feature"
status: "done"
priority: "P2"
area: "geometry/landmarks"
legacy_id: "FEAT.129"
owner: "unassigned"
closed: "2026-10-29"
---

# FEAT.129 — Landmarks, second pass: every landmark in depth, local spaces measured from inside, a terrain search of the descriptions per area


Numbered FEAT.129 on 2026-10-28 by the coordinator: it was written as FEAT.128 in arch's main checkout, uncommitted, while main's FEAT.128 became land clutter.

## Goal and scope

The user, 2026-10-28, on FEAT.127's first pass: "record not just top 10, we need all of them, all that are on the map
and we have story, lore or descs about. However it feels like you did not dive deep into the instances … we sort of have
the Barrow-downs near the Wight Lord area, we also have the Carrock, but probably in a small instance area as well. May it
be worth going a bit deeper into the descriptions search in the needed areas and also terrain study?"

The first pass (`mume3d-knowledge/proposals/landmarks-2026-10-28/LANDMARKS.md`, 139 landmarks, 78 not as they should be)
measured the overworld land at each room's MMapper cell. For a room drawn in a local space that is not where the room
stands, so its verdicts judge the wrong ground:
- **Barrow-downs:** they are inside `space:the-old-forest` (312 rooms, a patch drawn at base 166,-115, scale 0.26). The
  pass measured empty overworld cells.
- **The Carrock:** the top ("Atop the Carrock", "Wholesome Cave") is a two-room perch miniature at 493,-62. Only the
  overworld rock beside the river was judged (3–5 over the water).
- **Tharbad, "wrong place":** likely a misreading. It compared the space's front cell (247,-171) with the gate rooms'
  MMapper cells, but the space's base is 213,-185, by the gates. Valid part: the fen round it is flat, no dikes or causeways.
- **Blue Mountains, "too small":** the range, not the dwarf halls. Rooms stand on land 7–25 (peak 33.5), no higher than the
  Tower Hills and Far Downs.

Top ten are written in depth; #11–20 and the lower-fame misses are one line each.

## Method

1. **Height tool, from inside.** Extend `landmark_heights.py` (same folder) to read a local space's own room heights,
   its floor and scale, as well as the overworld around its stand cell.
2. **Terrain search of the descriptions, per area.** Sonnet agents read the room readings area by area (59 areas in
   `data/world/readings/`, about 3 per agent) for landform statements: hills, mounds, tors, valleys, cliffs, dikes,
   causeways, falls. This finds landmarks neither the lore list nor the room names caught.
3. **Every landmark in depth:** all its rooms' descriptions, its lore and the numbers. Two verdicts each (overworld,
   interior): present, flat, too small, wrong place, missing.
4. **Re-check** every first-pass verdict made across a local-space boundary.

Cost: about 35–45 agents, mostly Sonnet; Opus for the tool, Fable for the write-up.

## Acceptance

- A complete table of every landmark on the map that lore, story or descriptions speak of, both verdicts each, with room
  ids, quotes and numbers.
- The first pass's local-space verdicts confirmed or corrected (Barrow-downs, the Carrock, Tharbad first).
- Ticket drafts for the misses: a MAPEDIT per place, a FEAT per class (C1 relief inside local spaces, C2 summits off
  their named room, from the first pass).

## Validation

The user's look at the table. The tool and scripts rerun from committed inputs.

## Decisions and evidence

- Extends FEAT.127 (first pass). Related: FEAT.126 (props), FEAT.55 (outdoor height field).
- Bree-hill, measured in the first pass: its three rooms are `space:bree` rooms, left out of the land; Bree stands on
  land 4.6, the surroundings 4.4..6.2. Open decision for the user: the hill in the overworld land at Bree's cell, or in
  the town space's own floor.

## Handoff / resume

Updated: 2026-10-28 CET
Commit: dirty (this file)
Implemented: run started with `mume3d-knowledge/proposals/landmarks-2026-10-28/landmarks2.js`, stopped by the user's
order (token limit) after 29 of ~48 agents: the height tool for local spaces, the 22 per-area description searches and
the merge are done; about 5 of ~20 check chunks done, the rest and the synthesis not run.
Validation: none
Next action: resume in the same Claude session with Workflow({scriptPath: that file, resumeFromRunId: "wf_30ca1bb9-a32"},
same args): the 29 finished agents replay from cache, only the remaining checks and the synthesis run. In a new session
the cache is gone; the finished results are in that run's journal.jsonl under the session's workflows folder
Blockers / unverified: the Bree-hill decision (above)
Proposed TODO / changelog text: none yet
Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): done; the landmark study is finished; FEAT.137 is the plan
