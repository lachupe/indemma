---
id: "FIX.1899"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "AGY mapedits+fixes"
verification: {"scenario": "No player-race titled characters (Name the Elf/Dwarf/Orc/etc.) pass tools/room_mobs.gd filtering or remain in data/mobs/room_mobs.json while genuine titled mobs (e.g. X the shaman) stay"}
topic_plan: "self"
fast_check: "room_mobs player filter test"
deep_check: "landing gate"
review: {"reviewer": "4eca4b9e-2797-43e1-9acc-ee253d001209", "model": "inherit", "day": "2026-12-27", "sha": "dd41388e3f", "verdict": "land", "check": ["room_mobs_smoke"], "source": "FIX.1899 independent re-review subagent 4eca4b9e-2797-43e1-9acc-ee253d001209 (2026-12-27)", "topic": {}, "recorded_by": "unregistered"}
implementers: ["AGY mapedits+fixes", "a9a91e17-df8f-46ad-abdc-539d15cf2989"]
stage: "handed-over"
branch: "fix/1899-room-mobs-players-1227@dd41388e3f"
worktree: "mume3d-fix-1899"
stage_note: "Rebuilt room_mobs.json, smokes and landing gate passed"
assignment: {"session": "a9a91e17-df8f-46ad-abdc-539d15cf2989", "name": "AGY mapedits+fixes", "machine": "archalpha", "worktree": "mume3d-fix-1899", "branch": "fix/1899-room-mobs-players-1227@dd41388e3f", "started": "2026-12-27T09:28:47Z"}
---

# FIX.1899 — The room mob list holds player characters from saved room contents (about 80 names, 130 rooms)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- `tools/room_mobs.gd` excludes player-character lines of the form `Name the <race>` when absent from `data/mobs/mobs.json`, while keeping genuine titled mobs (such as `X the shaman`) and database mobs.
- `data/mobs/room_mobs.json` contains no player characters removed by that rule (rebuilt by the fixed rule/tool, not a hardcoded name list).
- A focused regression test fails before the fix and passes after it, proving player lines are excluded and genuine titled mobs remain.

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

## Found

While checking where orc mobs are recorded (26 December): data/mobs/room_mobs.json holds about 80 names of the form 'Name the Elf / Dwarf / Orc' in about 130 rooms, nearly all with source line, a few contents or reading. None is in data/mobs/mobs.json. They read as player characters who stood there when the room's contents were saved. tools/room_mobs.gd says it leaves players out; the rule misses this form. Effect: Mobs where they belong draws them as residents, and shipped data names players. Root to find: how the tool tells a player's line from a mob's. Mobs whose name has the same form ('X the shaman') must stay: judge by the race word and the mob database.

## Independent review 2026-12-27 · dd41388e3f · 4eca4b9e-2797-43e1-9acc-ee253d001209

- reviewer: 4eca4b9e-2797-43e1-9acc-ee253d001209
- model: inherit
- day: 2026-12-27
- sha: dd41388e3f
- verdict: land
- check: room_mobs_smoke
- source: FIX.1899 independent re-review subagent 4eca4b9e-2797-43e1-9acc-ee253d001209 (2026-12-27)
- recorded_by: unregistered
