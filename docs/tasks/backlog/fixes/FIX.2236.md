---
id: "FIX.2236"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "a covered, unfound way shows and lights nothing on its covered side after a visit to the open side"}
topic_plan: "self"
fast_check: "hidden_house_side_smoke"
deep_check: "landing gate"
stage: "in-progress"
branch: "fix/kept-side-callers-1229"
worktree: "mume3d-bf-drawnface"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-drawnface", "branch": "fix/kept-side-callers-1229", "started": "2026-12-28T23:02:57Z"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-29", "sha": "af1f99580c66", "verdict": "land", "check": ["house_ways_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-144.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
---

# FIX.2236 — Other places still take a visit indoors for a found secret way
## Goal and scope

Request: follow-up of FIX.2235, found by review 136 (2026-12-29) by reading the code; no test shows it yet.
Outcome: every place that draws or lights a face asks whether the way is kept from the side it is seen from, not whether the way is concealed at all.
Constraints: ADR 0504 (hidden ways are never given away); once found, the way shows from both sides.

## Acceptance

- Seen from outside: `house_ways.gd:41`, `house_fronts.gd:29`; `local_spaces.gd:480` (redraw key) changes with the first.
- Seen from the covered room: `outdoor_ways.gd:5` (daylight through a covered way) and `:35`.
- Judged one by one, cured or named as harmless: `walker.gd:149`, `room_build.gd:106`, `map_room_view.gd:869`, and `shut_bays` on a way without a window.
- `house_reach.gd:134` and `closes_edge` in `side_kit_draw.gd` stay as they are.
- A test red before each cure; the affected places counted over the map.

## Validation

hidden_house_side_smoke, fornost_crowns_smoke, outdoor_ways_rule_smoke.

## Decisions and evidence

storage/topics/bugfixing-1224b/review-independent-136.md. Builds on fix/drawn-face-kept-1228 @ af65dd8630.

## Handoff / resume

Next action: a red test per place.

## Decisions and evidence

29 Dec, ruled by the Bugfixing session: the painted door stays on the street until the way is found, also after a visit indoors. ADR 0504 (the user): "A house with only hidden doors shows a painted shut door; the working door appears once found." house.side_concealed (FIX.1936) says the same of a visit to the other face. The house.shut clause "or by standing in a room that shows it" gives way. At most 45 houses (46 ways). Findings: storage/topics/bugfixing-1224b/2236-findings.md.

## Independent review 2026-12-29 · af1f99580c66 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-29
- sha: af1f99580c66
- verdict: land
- check: house_ways_smoke
- source: storage/topics/bugfixing-1224b/review-independent-144.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
