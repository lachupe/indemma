---
id: "FIX.2535"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "the stream of a made-up hillside falls with its slope"}
topic_plan: "self"
fast_check: "test_hillside"
deep_check: "Caras Galadhon after the bake of MAPEDIT.1854"
---

# FIX.2535 — A stream cannot run down a stated hillside: a town's water has one level and the slope leaves every water point out
## Goal and scope

Request: found by the Lorien bug session while working on MAPEDIT.1854; the words: "As the stream leaves the crown of the hill, it starts its long journey ... Hurrying down the slope" (21972), "Flowing gently down the slope, heading southeast" (22008)
Outcome: where a space states a hillside, a stream room named on it has its bed and its water surface at the slope, from the crown to the foot; lakes and the sea stay level
Depends on: none. MAPEDIT.1854 waits for it
Constraints: a room's words decide the look; one owner of the water's height
Cause: `frame_land.make()` gives every body one level, and `frame_hill.lay()` takes `water == 0` only

Fact and owner: the town's land and its water, `bake/side_pieces/frame_land.py`

## Acceptance

- On a made-up hillside the bed and the surface of a stream room fall with the slope, and the water is never higher than its banks.
- A town without a hillside has the same land as before.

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
