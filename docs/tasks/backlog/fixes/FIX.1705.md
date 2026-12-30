---
id: "FIX.1705"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "927ad807-151c-5fc8-8bcf-b5815dc2ebac"
track: "Performance track"
verification: {"scenario": "the acceptance points hold in a test that is red before the cure"}
topic_plan: "self"
fast_check: "a test red before the cure"
deep_check: "landing gate"
implementers: ["927ad807-151c-5fc8-8bcf-b5815dc2ebac", "Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "in-progress"
branch: "land/release-060"
worktree: "indemma-landing"
assignment: {"session": "927ad807-151c-5fc8-8bcf-b5815dc2ebac", "name": "927ad807-151c-5fc8-8bcf-b5815dc2ebac", "machine": "archalpha", "worktree": "indemma-landing", "branch": "land/release-060", "started": "2026-12-30T06:47:37Z"}
---

# FIX.1705 — Entering room 117061 holds the main thread 439 ms while its large model is stood
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- The first entry of room 117061 has no long frame from the stage room.gems.
- The limit on blocking calls is not raised, and the room looks the same when it stands.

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

## Evidence and scope

Measured on main on the rented machine, run main-1225-023519: the stage room.gems of room 117061 takes 439 ms in one frame on entry. By reading, not by profile: GemStand.stand() does hang_gates, leaves, floor gems and parts in one go. Outcome wanted: no long frame from room.gems on the first entry; the blocking-call limit is not raised. Way: split the work into slices, or build the pieces ahead on a worker, as the castle's draft does on feat/outside-forts-1224 (land that first and reuse it). Check: batch_captures #view 117061, first entry, several runs before and after.

## Independent review 2026-12-30 · 149a2758db4b · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-30
- sha: 149a2758db4b
- verdict: land
- check: gem_ready_smoke
- source: storage/topics/bugfixing-1224b/review-independent-176.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

30 Dec: the gems are readied one mesh or colour per call, landed with fix/bugfixing-nobake-1230c. Left: the crown of Weathertop stands in one call of 685.6 ms (headless); GemStand should give the list that GemReady repeats; nothing measured in play.
