---
id: "PERF.322"
kind: "perf"
status: "open"
priority: "P3"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "The first visit to an area and the return to one left long ago cost no music work over 1 ms on the main thread"}
topic_plan: "self"
fast_check: "music_player_smoke"
deep_check: "the step timing probe of PERF.245"
---

# PERF.322 — Music: the first visit to an area copies its mp3, and a return to one left long ago still seeks
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- The first visit to an area costs no copy of its mp3 on the main thread.
- Coming back to any area already visited, however long ago, costs under 1 ms of music work on the main thread, and the track goes on where it was left.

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

Left over from PERF.245 (perf/245-sound-steps-0101 @ 308b3a5598), found by its review of 2027-01-01. (1) The first entry to an area copies its mp3 on the main thread, 0.8 to 3.8 ms, because the files are imported with loop=false and the loop is set on a copy (src/runtime/audio/sound_engine.gd:296-304). (2) Music keeps the last 3 left tracks (16.9 MB measured, src/runtime/audio/music_player.gd:4); coming back to the fourth-last area or an older one still seeks in the mp3 on the main thread, longer the further it had played. Idea, not tried: loop without a copy (through the playback), which also removes the reason for the small limit. Measurements: storage/topics/sound-steps-0101/STUDY.md; review: REVIEW.md beside it.
