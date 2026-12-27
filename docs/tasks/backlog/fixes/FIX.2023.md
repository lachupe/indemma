---
id: "FIX.2023"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "AGY mapedits+fixes"
verification: {"scenario": "the answer is the same during and after a room's build"}
topic_plan: "self"
fast_check: "a smoke red before the cure"
deep_check: "landing gate"
review: {"reviewer": "3fdb8e63-59d1-42f3-88c8-ad1111e2c24e", "model": "inherit", "day": "2026-12-27", "sha": "e4891edbd2", "verdict": "land", "check": ["built_room_readers_smoke", "town_hillside_smoke", "play_zone_smoke", "active_area_smoke", "crowd_smoke", "architecture_smoke"], "source": "storage/topics/bugfixing-1224b/2023-review.md", "topic": {}, "recorded_by": "unregistered"}
implementers: ["AGY mapedits+fixes", "a9a91e17-df8f-46ad-abdc-539d15cf2989"]
stage: "handed-over"
branch: "fix/2023-built-room-readers-1227@b64b386b14"
worktree: "mume3d-fix-2023"
stage_note: "Smokes and landing gate passed; wakes 8t"
assignment: {"session": "a9a91e17-df8f-46ad-abdc-539d15cf2989", "name": "AGY mapedits+fixes", "machine": "archalpha", "worktree": "mume3d-fix-2023", "branch": "fix/2023-built-room-readers-1227@b64b386b14", "started": "2026-12-27T09:47:29Z"}
---

# FIX.2023 — Ten readers of a room's records answer empty in silence once the room is built (people in stalagmites, lost rock colour, flat floor on a slope)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- No reader answers empty for a built room; a test fails when one asks a built view for its catalogue.
- Each of the ten named readers gives the same answer during and after the build.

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

## Finding

From FIX.1747 (storage/topics/bugfixing-1224b/1747-findings.md): end_build() sets the view's catalogue to null and ten readers ask it later and get nothing: room_area.make, shaped_rooms.beside_floor, prop_slots.room_faces, prop_wall_art.wall_parts, land_rock.under, natural_rock (way_mouth.stamped), way_model.is_way, map_props.pillar_parts_of, cave_formations.footprints, room_bands.side_facts. Seen as runtime call chains; what each does on screen is not shown. Cure the class, not ten places: what is needed later is recorded at begin_build(), and asking a built view for its catalogue is an error a test sees.

## Independent review 2026-12-27 · e4891edbd2 · 3fdb8e63-59d1-42f3-88c8-ad1111e2c24e

- reviewer: 3fdb8e63-59d1-42f3-88c8-ad1111e2c24e
- model: inherit
- day: 2026-12-27
- sha: e4891edbd2
- verdict: land
- check: built_room_readers_smoke, town_hillside_smoke, play_zone_smoke, active_area_smoke, crowd_smoke, architecture_smoke
- source: storage/topics/bugfixing-1224b/2023-review.md
- recorded_by: unregistered
