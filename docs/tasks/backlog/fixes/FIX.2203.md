---
id: "FIX.2203"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Hardening"
verification: {"scenario": "Herb Quay shows its planks, wharf edge and bollards along the water at its new width"}
topic_plan: "self"
fast_check: "waterfront_smoke"
deep_check: "landing gate and pictures"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "72fa9de07a60 2026-12-29"
landed_work: "72fa9de07a60"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-29", "sha": "dc2d126c3075", "verdict": "land", "check": ["waterfront_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-148.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "72fa9de07a60 2026-12-29"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.2203 — Herb Quay 1662 has lost its timber planks and wharf edge since the room was widened
## Goal and scope

Seen by a player: Herb Quay in the Grey Havens has a plain floor and no wharf edge or bollards on the water side. Cause by reading: build_quay_edges (src/runtime/rooms/map_room_view.gd) returns early unless MapLayout.unit_room, and MAPEDIT.1579 (065f082920) made 1662 1.5 x 1.0. MAPEDIT.1579 itself asks to keep the water edge. Room 1650 (also 1.5 x 1.0) has probably lost its stone quay edge: a guess until seen. Client only, no bake expected.

Found 28 Dec 2026 in the map tier on main 98a5503365 (release 0.5.1), sorted by reading only; no test was run for the sorting. Notes: storage/topics/bugfixing-1224b/map-tier-reds-98a5503365.md.

## Acceptance

- 1662 has its planks, wharf edge and bollards along its whole water side at its new width; 1650 its stone edge.
- All quay rooms that are not one plain cell are counted over the map, and the edge follows the room's own rectangle by rule.
- waterfront_smoke is green. The smoke's checks stay as strict as they are; loosening one needs the user.

## Validation

waterfront_smoke; pictures of 1662 and 1650 from the water side and from inside.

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

## Independent review 2026-12-29 · 721cbb6ab9bb · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-29
- sha: 721cbb6ab9bb
- verdict: land
- check: waterfront_smoke
- source: storage/topics/bugfixing-1224b/review-independent-146.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-29 · dc2d126c3075 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-29
- sha: dc2d126c3075
- verdict: land
- check: waterfront_smoke
- source: storage/topics/bugfixing-1224b/review-independent-148.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
