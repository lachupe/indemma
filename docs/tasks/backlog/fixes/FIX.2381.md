---
id: "FIX.2381"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "In 4020 the floor is open over the way down with nothing found; 3852 alone shows nothing"}
topic_plan: "self"
fast_check: "a smoke on CaveSecretFaces for 4020 down"
deep_check: "pictures of 4020, nothing found and all found"
track: "Bugfixing"
landed: "4aa79e65d4bb 2027-01-01"
implementers: ["2e348d3e-1bd7-53f9-a43e-a98404ee970d", "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing", "mume-7c"]
review: {"reviewer": "independent reviewer of reviews 392-407", "model": "Fable 5.2", "day": "2027-01-01", "sha": "377092dba1", "verdict": "land", "check": ["test_cave_shell.py"], "remaining": "Review 398b: cave_secret_patches_smoke and four views (been above, only below, found from below, Discovery off) are owed.", "source": "<storage>/topics/bugfixing-1230/review-392-397.md", "landed": "4aa79e65d4bb 2027-01-01", "topic": {}, "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a"}
stage: "live"
stage_note: "Missing to close: the rest of the work: Review 398b: cave_secret_patches_smoke and four views (been above, only below, found from below, Discovery off) are owed. \u00b7 planned: scenario \u00b7 In 4020 the floor is open over the way down with nothing found; 3852 alone shows nothing"
---

# FIX.2381 — A cave floor stays whole over a way down that is open to see from above
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- In 4020 the floor is open over the way down to 3852 with nothing found.
- A player who has only been in 3852 is shown nothing of the way up.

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

## Note 2026-12-30

Seen in pictures of 4020 for FIX.2366: with nothing found, 4020 shows a small down arrow on a whole floor, no grate and no opening. The way down from 4020 to 3852 is an ordinary door that anyone in 4020 sees; only the way up from 3852 is hidden. The baked floor cut is keyed 3852:up, and CaveSecretFaces.known() asks for that key alone, so the floor opens only once the way up is found from below. Wanted: the cut also opens when the player has been in the upper room and its own way down is not hidden; it must give nothing away to a player who has only been in 3852.

## Note 2026-12-30

Correction: the cause in the first note is wrong. The baked cut is keyed 4020:down, not 3852:up (read from the frame's secrets rows). edges.json.gz says 3852:up|4020:down is secret from 3852 only (secret_b false), and KnownWays.secret_of(4020, down) reads that face, so by the code the floor should open without any find. The picture u4020e shows it whole with a down arrow. Cause not known: start at which of the two is off, the baked cut (4020:down made a hidden way although its own side is open), or the client's opening of it. Pictures: storage/rented/results/fix-2366-grass-in-cut-1230-1230-043949-3277091/u4020e.png and f4020e.png.

## Note 2026-12-30

Cause (2418-2381.md): the baked cut 4020:down exists and counts as known with nothing found, but its floor is whole over the ladder, because shell_spots in way_records.py skips ground ends. The ladder hangs outside the cliff over 3852's pond. Decision by the map-fix session, not the user (one obscure room, decided from the reading): end the tunnel at the lip as an open mouth in the cliff, since 3852's waterfall comes from "a hole in the side of the cliff"; not a lined shaft, which would hang as a rock tube in the air. The mouth must not show from 3852 until the way up is known. This is a new kind of patch end (shell and town cliff open too), more than a small fix: free to take, plan first.

## Note 2026-12-31

Plan only, not built (branch fix/ways-next-0101). The level side passage to the recorded lip already exists since 57b436bab0; still missing are the open end of the tunnel mesh past the lip, the cut in the cliff face, the cover until the way is known, and pictures. Four owners. First step: after the next bake, look whether the tunnel reaches the lip.

## Note 2026-12-31

31 Dec: counted, the only way of its kind among 3957 cave rooms. The level passage to the lip is already carved in the bake since 57b436bab0; missing are the open end past the lip, the cut in the cliff over the pond and its cover until the way up is known. First look after the next bake whether the tunnel reaches the lip. Plan: storage/topics/bugfixing-1230/o2-ways/findings.md

## Independent review 2027-01-01 · 377092dba1 · independent reviewer of reviews 392-407

- reviewer: independent reviewer of reviews 392-407
- model: Fable 5.2
- day: 2027-01-01
- sha: 377092dba1
- verdict: land
- check: test_cave_shell.py
- remaining: Review 398b: cave_secret_patches_smoke and four views (been above, only below, found from below, Discovery off) are owed.
- source: <storage>/topics/bugfixing-1230/review-392-397.md
- recorded_by: 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a
