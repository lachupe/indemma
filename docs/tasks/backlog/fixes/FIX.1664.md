---
id: "FIX.1664"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Each reading layer and data/door_reads.json equals its tool's output and each changed row fits the room words"}
topic_plan: "self"
fast_check: "a shipped-file-equals-tool-output test per layer"
deep_check: "bake and look at changed water, mist, climbs, skies"
track: "Bugfixing"
landed: "ac0fd947d9b6 2027-01-01"
landed_work: "e86bed2c3f62"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "98eadd96-ad25-5797-8023-ee0843e66119", "Bugfixing", "Tickets Verification"]
review: {"reviewer": "closing reviewer", "model": "opus", "day": "2027-01-01", "sha": "b23d4ebf76", "verdict": "land", "check": ["test_readings_shipped_plain_run.py"], "source": "<storage>/topics/bugfixing-1230/REVIEW-closing-0101.md", "landed": "ac0fd947d9b6 2027-01-01", "topic": {}, "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a"}
closed: "2027-01-01"
---

# FIX.1664 — Five reading layers are older than the readings they are made from (materials, water, mist, climbs, skies)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- The materials, water, mist, climbs and skies layers and data/door_reads.json are what their own tools write from the stored readings; no row is edited by hand.
- Every changed row has been looked at against the room words.
- One test per layer (as FIX.1328's) fails when a shipped file differs from the tool's output.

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

## Note 2026-12-24

Found by FIX.1634, 2026-12-24, on its branch @ 365a05bdcc. The shipped layers were written before the readings they read were stored again, so a plain run of each tool gives other rows: materials 52, water 205, mist 95, climbs 36; skies could not run on the rented machine (keep/readings-runs/proofreading/final/classes.json is missing there). Ten rooms per layer were judged by their words: mostly the plain run is right; open are mume:11589950, mume:10358174, mm:18157, mume:279151, mume:10036760 (shipped right) and mume:10962662 (quote in doubt). Water loses ten waterfall rows that a hand layer holds anyway. Wanted: each layer written again by its own tool after FIX.1634 has landed, every changed row looked at against the words, and one test per layer like FIX.1328's that the shipped file is what the tool gives. Changes what the bake draws, so it needs a bake. Also open: 46 stored door answers on exits the map gives no door flag: decide them, or let the check refuse them. Evidence: <storage>/topics/bugfixing-1223/b6-1634-findings.md, part B.

## Note 2026-12-24

Also here: data/door_reads.json keeps rows for the five ways FIX.1634 changed from door to passage (mm:113309 south, mume:15166429 west, mume:16608286 north, mume:5120948 west, mume:5978498 east); regenerate it with readings_exits.

## Partial regeneration on fix/1664-refix-1224

Branch fix/1664-refix-1224 @ 568828d418 is stacked on origin/fix/bugfixing-bake-b-1224 @ 47237ae19a (it needs FIX.1634, which is only there); land it after that branch. Written again, each by its own tool: readings_water, readings_mist, readings_climbs and data/door_reads.json. Not hand-edited. Not written: (1) readings_skies: tools/readings_skies.py refuses because mume:15835664, mume:3730414, mume:7422774 and mume:8231176 would lose their sky; --accept-drops was not used. 7422774 was released from SKY_HELD by the user's word, so whether it may lose its sky needs a decision. (2) readings_materials: origin/land/housekit-1224 also regenerates it; do it after that lands. Wrong rows in the new water layer (the stored readings lack the feature; re-read, do not hand-fix): waterfalls lost with no other layer holding them at mume:5590844, mume:4211566, mm:3278; a waterfall added to the long-dry Frozen Waterfall mume:7122024; fast water now slower at mume:10562996, mume:9131806 and, less clearly, mume:13296692. Open: mist row dropped at mume:279151 (cause unknown); climbs mume:10036760 had a better shipped bank than the plain run gives. Unrun: all tests, gate, Godot, imports, bake, screenshots; needs a bake. The per-layer shipped-equals-tool tests were not added. The 46 stored door answers on exits with no map door flag are still open.

## Note 2026-12-24

The user to the verification session, 2026-12-24, answering "B" (let the regeneration erase them) on the four rooms mume:15835664, 3730414, 7422774, 8231176: written with tools/readings_skies.py --accept-drops on fix/1664-refix-1224. readings_materials still waits for land/housekit-1224. Unrun: tests, gate, bake.

## Note 2026-12-25

Review 2026-12-25 of 913345397d, left out of the bake: HOLD. The remade readings contradict the words: waterfalls lost at mume:5590844, mume:4211566, mm:3278; wrong pace at mume:10562996, mume:9131806; mist lost at mume:279151. The materials layer and tests per layer are missing. Detail: storage bake-review-1221/checks/review-next-bake-1225.md

## Note 2026-12-25

2026-12-25 (Bugfixing): fix/1664-layers-1225 @ f9724984d7, landing gate on the rented machine PASSED; at the independent review. Needs the bake.

## Independent review 2026-12-25 · f9724984d7 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: f9724984d7
- verdict: hold
- check: test_readings_shipped_plain_run.py
- remaining: mume:5829223 gets a running waterfall though its reading says dry (water.wet false); skies layer not guarded on the rented machine; changed paces not read against the words
- source: storage/topics/bugfixing-1224b/review-independent-1664.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-25 · 77626eca7e · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: 77626eca7e
- verdict: land
- check: test_readings_shipped_plain_run.py
- remaining: the bake
- source: storage/topics/bugfixing-1224b/review-independent-1664.md
- held_by: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-31 · 96c9af9449 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: 96c9af9449
- verdict: land
- check: test_readings_shipped_plain_run.py
- source: <storage>/topics/bugfixing-1230/review-331.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Note 2026-12-31

31 Dec: closed after review 331 (Neon, LAND, nothing remaining): on main since 25 Dec, baked last in bake1230e. The 46 door answers without a map door flag are FIX.2454.

## Independent review 2027-01-01 · b23d4ebf76 · closing reviewer

- reviewer: closing reviewer
- model: opus
- day: 2027-01-01
- sha: b23d4ebf76
- verdict: land
- check: test_readings_shipped_plain_run.py
- source: <storage>/topics/bugfixing-1230/REVIEW-closing-0101.md
- recorded_by: 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a
