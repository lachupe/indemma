---
id: "FIX.2489"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Bugfixing subsessions for MAPEDIT and FIX items"
verification: {"scenario": "No leaf of any crown form, near, middle or far, stands in the library or the hall"}
topic_plan: "self"
fast_check: "mallorn_city_smoke"
deep_check: "a picture of the library from 60 m with the roofs open"
review: {"reviewer": "lorien-reviewer-4", "model": "opus", "day": "2027-01-02", "sha": "ba70ad046b13", "verdict": "land", "check": ["mallorn_city_smoke"], "source": "fresh agent at the tip; clump cut redone on the committed models, none left in a room in any form; picture from 60 m not taken", "topic": {}, "recorded_by": "5c235dbf-c890-43d7-a356-d05fe72d88a6"}
implementers: ["2392d792-fd59-4689-aa26-6a0675bd46d3", "5c235dbf-c890-43d7-a356-d05fe72d88a6", "Bugfixing subsessions for MAPEDIT and FIX items", "bugs-lorien"]
stage: "baking"
branch: "fix/lorien-nobake-0102"
worktree: "mume3d"
stage_note: "package nobake0102d"
assignment: {"session": "2392d792-fd59-4689-aa26-6a0675bd46d3", "name": "Bugfixing subsessions for MAPEDIT and FIX items", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mume3d", "branch": "fix/lorien-nobake-0102", "started": "2027-01-02T17:40:21Z"}
---

# FIX.2489 — Lórien: beyond 48 m the simpler mallorn crown reaches into the library and the hall again
## Goal and scope

Request: found while the near crown was cleared (1d12e24404); the title says it.
Outcome: every leaf form of a great mallorn keeps out of the rooms the city file lists.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- From 48 m and farther no clump of a mallorn crown stands inside the Great Library or the Hall of Celeborn.
- The rest of each crown stays; the near crown is unchanged.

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

## Cause 2027-01-02

CityBatches clears only the forms named in LEAVES_CLEARED (near crown and sprays), so the middle and far crowns keep the leaves that stand in the library and the hall. Their meshes fall apart into clumps like the near one (391 and 59), so the same clearing works: 107 and 19 clumps stand in the two rooms. Fix: every form that carries leaves is cleared, no list of names.

## Independent review 2027-01-02 · ba70ad046b13 · lorien-reviewer-4

- reviewer: lorien-reviewer-4
- model: opus
- day: 2027-01-02
- sha: ba70ad046b13
- verdict: land
- check: mallorn_city_smoke
- source: fresh agent at the tip; clump cut redone on the committed models, none left in a room in any form; picture from 60 m not taken
- recorded_by: 5c235dbf-c890-43d7-a356-d05fe72d88a6

## State 2027-01-02

Fixed at fix/lorien-nobake-0102@ba70ad046b, reviewed land. The smoke at the working copy before the last test edit passed every clearing check; its one red was a hard-coded count of cut forms, since corrected. The landing gate at this SHA has not run: the machine is held for package bake0102 (exit 75 twice). Run it after that landing, then hand over.
