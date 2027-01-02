---
id: "FIX.2514"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
track: "Bugfixing"
landed: "cf1699592814 2027-01-02"
review: {"reviewer": "Antigravity worker 5724e939 (independent, read only)", "model": "antigravity", "day": "2027-01-01", "sha": "cf16995928", "verdict": "land", "check": ["test_sky_record.py", "room_sky_smoke"], "remaining": "the .uid of record_sky.gd, the refresh of data/overlays/found.json, room_sky_smoke and found_tool_smoke, the bake", "source": "storage/topics/bugfixing-1230/review-2514-agy.md", "topic": {}, "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "landed": "cf1699592814 2027-01-02"}
stage: "live"
stage_note: "Missing to close: the rest of the work: the .uid of record_sky.gd, the refresh of data/overlays/found.json, room_sky_smoke and found_tool_smoke, the bake; the builder's name, to know the review is independent (ticket_review.py attribute FIX.2514 --session=NAME)"
---

# FIX.2514 — 60 sunlit rooms (castle yards, battlements, roofless ruins) are recorded as roofed: the sky record leaves out the sunlight the rest of the bake reads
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

## Note 2027-01-01

Found 2027-01-01 by the audit the user asked for ("Make sure to check for similar errors in the code, this is a good catch."). Two deciders of room.sky disagree on 86 of 30057 rooms: the record (data/overlays/found.json facts.sky, read by the cave shell, the props, the side pieces and the land) and the bake's own rule (bake/room_rules/room_facts/sky.py, which gives the rooms' look, walls and lid). Cause of 60: tools/found_gd/steps/found_tool.gd skies() and masonries() ask SpaceRules.GridSky, which switches reads_water, reads_sun and reads_tops off for finding the spaces; they switch water and tops on again and not the sun. With the sun left out of the Python rule the 60 agree and no other room changes. Left: 6 ship decks (the vessel's open deck is not asked), 4 rooms opened by hand (house_types.json open), 16 under rock, which were compared without the laid out map and may be right. Mend: the record asks the whole rule (sun, decks, rooms opened by hand); the spaces' own reading stays as it is. Then one test that both answer alike for every room, and bake/room_rules/room_facts/sky.py named as a mirror in docs/contracts/facts.json. Needs a found refresh and goes with the next planned bake. All 3962 recorded wall kinds agree. Not looked at in the game yet.

## Note 2027-01-01

Measured over all 30057 rooms with the map's own grid: 71 rooms recorded wrongly, all under open sky by the whole rule: 58 sunlit, 6 ships' decks, 4 opened by hand, 3 'Above the Clouds'. The 16 rooms under rock counted earlier were an effect of the comparison without a layout; they agree. Mend: fix/sky-record-0101 (tools/found_gd/steps/record_sky.gd); owed: .uid, found refresh, one Godot run.

## Independent review 2027-01-01 · cf16995928 · Antigravity worker 5724e939 (independent, read only)

- reviewer: Antigravity worker 5724e939 (independent, read only)
- model: antigravity
- day: 2027-01-01
- sha: cf16995928
- verdict: land
- check: test_sky_record.py, room_sky_smoke
- remaining: the .uid of record_sky.gd, the refresh of data/overlays/found.json, room_sky_smoke and found_tool_smoke, the bake
- source: storage/topics/bugfixing-1230/review-2514-agy.md
- recorded_by: 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a
