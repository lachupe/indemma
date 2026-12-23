---
id: "FIX.1586"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.1586 — A black slit between the top of an elven kit wall and the ceiling, seen from the middle of the room (13353 north and south, 114535)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- <Each requested result and how to observe it.>
- <Compatibility requirement when relevant.>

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

## Pictures of 2026-12-23

Seen on bake a7fb8319e3 in <storage>/topics/feat-633/review-43/claude-1221/pictures-bake2/second/hall-long-n.png, hall-long-s.png and elostirion-wall.png. Outcome: wall and ceiling meet along the whole side, whatever the ceiling's shape (vault, beams, a higher neighbour's). Related: FIX.1194 (a house's lid on its walls), FIX.779 (cave ceiling corner).

## Rooms to look at

Capture rooms: 13353, 114535

## Reserved 2026-12-24

House kit takes this ticket (agreed with Laptop Stabilization and Mapedits on the board, 2026-12-24). Work starts after the cities package feat/house-kit-all-1223 has landed; please do not start it elsewhere.
