---
id: "FIX.2178"
kind: "fix"
status: "superseded"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
track: "House kit track"
closed: "2026-12-30"
superseded_by: "MAPEDIT.1592"
---

# FIX.2178 — Cream pillars and thin slabs stand on the street before a house (3895 south)
## Goal and scope

Request: found by the bug fixing session on 2026-12-28 in the pictures of FIX.2083; no words of the user.
Outcome: nothing of a room's own inside dressing stands outside its house.
Lead (inferred, not proven): TerrainDressing.colonnade() of room 3917 drawn outside its house. Pictures: storage/rented/results/probe-2083-look-1228-1228-131215-3815264.

## Acceptance

- 3895 south shows no pillars or slabs on the street before the house, in a picture before and after.
- The node that draws them is named by a probe, and the same case is counted over the map and cured by a rule, not by rooms.

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Decisions and evidence

28 Dec: the pillars and slabs are the Library portico of room 3895, placed by hand from its words ("past a row of massive columns", FEAT.633). No placement rule is broken. Open for the user: keep it as it is, or give the columns a lintel and the wall's stone.

## Superseded 2026-12-30 by MAPEDIT.1592

Picture of main bfe3f8e1bf, 2026-12-30 (pics library, library-over): the columns stand in two pairs at the Library's entrance as its portico ('past a row of massive columns'), none stands loose on the street any more; MAPEDIT.1592 placed them anew on 29 Dec and holds the user's look at the place.
