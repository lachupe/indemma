---
id: "FIX.1575"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "With the wallkits and texture_variants packs pushed, the picture elf-arch.png shows one plaster from corner to corner"}
topic_plan: "self"
fast_check: "tests/test_shared_plaster.py"
deep_check: "picture elf-arch.png, no bake"
landed: "490a177244ac 2026-12-24"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit"]
review: {"reviewer": "agent a669954669be1d1bd", "day": "2026-12-24", "sha": "b0bf5cc589", "verdict": "land", "check": ["test_shared_plaster.py"], "source": "storage/topics/feat-633/review-43/claude-1221/review-after-bake-closing-1224.md", "landed": "490a177244ac 2026-12-24", "topic": {}, "recorded_by": "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a"}
closed: "2026-12-24"
---

# FIX.1575 — Elven wall beside an arch (13338 south): outer panels plain and flat next to textured ones, a visible seam
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- The picture elf-arch.png shows one plaster from corner to corner on the wall with the arch.
- Which bays are plain and which have a window stays as it was.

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

## Cause

No texture is missing. The plain bay, wall-plain, has a picture of its own, and its plaster lies on 12 large faces with about 41 texels to the unit and almost no grain (spread 1.3 of 255). The windowed pieces wall and wall-half have about 100 or more texels to the unit, a mottled plaster (spread 4.3) and a darker, cooler tone (198 197 193 against 212 210 205). Side by side the joint shows. Cure: tools/meshy/shared_plaster.py gives the plain bay the windowed bay's plaster by place, x mirrored, so both sides of a joint have one tone. Only UVs of those faces and the picture change; which bay is plain or windowed does not. The first cure (one look for a whole side) was reverted. elven_house_ruined has no such pair: its windowed piece is bare stone, and both pieces are weathered alike.

## Verification 2026-12-24: failed

The landing b0bf5cc58907 names it in a `Fixes:` trailer, but its rooms (13338) printed the same before and after the package (tools/room_changes.py show FIX.1575): an unchanged room cannot pass, so it is open again.

## Independent review 2026-12-24 · b0bf5cc589 · agent a669954669be1d1bd

- reviewer: agent a669954669be1d1bd
- day: 2026-12-24
- sha: b0bf5cc589
- verdict: land
- check: test_shared_plaster.py
- source: storage/topics/feat-633/review-43/claude-1221/review-after-bake-closing-1224.md
- recorded_by: 1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a
