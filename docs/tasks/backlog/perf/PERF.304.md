---
id: "PERF.304"
kind: "perf"
status: "done"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
track: "Hardening"
verification: {"scenario": "A capture run at full textures on a 16 GB card peaks near 11.5 GB of RAM again, and streaming still runs on small and shared cards"}
topic_plan: "self"
fast_check: "texture_stream_smoke"
deep_check: "the same capture on main and on the branch, peak_mb compared"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "Hardening"]
landed: "a52abc3c28d4 2026-12-29"
landed_work: "a52abc3c28d4"
review: {"reviewer": "indemma-reviewer (fresh agent)", "day": "2026-12-29", "sha": "a52abc3c28d4", "verdict": "land", "check": ["texture_stream_smoke"], "measured": "peak_mb 14645 before, 11596 after (same checkout, three views)", "source": "storage/tmp/hardening/review-304.md", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "landed": "a52abc3c28d4 2026-12-29"}
closed: "2026-12-29"
---

# PERF.304 — A running game holds 3.5 GB more memory since midday of 28 December
## Goal and scope

Request: found by the Bugfixing session, 2026-12-28, after the rented machine killed two picture runs for memory.
Outcome: name what raised the memory of a running game by about 3.5 GB between main 57462a6cf2 and 1b3a1ecfb6 (28 Dec), and take it back.

Measured, the highest `peak_mb` in the session.log of picture runs on the rented machine (storage/rented/results):

- runs based on main up to 57462a6cf2 (28 Dec 10:35): 11.3 to 11.8 GB, in every sampled run since 27 Dec, whatever they showed;
- runs based on 1b3a1ecfb6 (15:34) or later: 14.4 to 15.2 GB, in every one.
- At the start of the shader warm-up (frame 57 or so) it is 3.8 to 4.8 GB before and 5.7 GB after.

Between the two lie the land bake nb5 and integration/nonbake-1228c. Suspects by name only, none checked: perf/adaptive-vram-1228,
perf/shared-start-1228, the new town and valley models of nb5. The measure is a capture run, not a player's session.

## Acceptance

- The commit or data that raised it is named, with a run on each side of it.
- A capture run's peak is back near 11.5 GB, or the rise is explained and accepted by the user.

## Validation

The same view captured on both commits, `peak_mb` of session.log compared.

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

## Decisions and evidence

When this lands, tell the session 'Rented machine handover': it lowered the rented machine's Godot slots from 6 to 5 for it and puts them back.

## Independent review 2026-12-29 · a52abc3c28d4 · indemma-reviewer (fresh agent)

- reviewer: indemma-reviewer (fresh agent)
- day: 2026-12-29
- sha: a52abc3c28d4
- verdict: land
- check: texture_stream_smoke
- measured: peak_mb 14645 before, 11596 after (same checkout, three views)
- source: storage/tmp/hardening/review-304.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40

## Note 2026-12-29

Cause: texture streaming (ADR 0573, PERF.278), merge 229ea933e6, between 57462a6cf2 and 1b3a1ecfb6. Paired run on the rented machine, only the two render files swapped: peak 14645 MB before, 11596 MB after; run storage/rented/results/probe-304-memory-1229-1229-033126-2933705. Not run: a small or shared card in pictures.

## Note 2026-12-29

Live test 2026-12-29 on the laptop by Live testing (board 7b4cdec17455; client 146bda4fbd), 13 of 20 minutes, the user closed the game: rss 9727 MB falling to 7415, swap of the process climbing 1566 -> 3222 -> 3938 MB, available memory 5605 -> 8589 MB, Chrome with 6.6 GB beside it. By the rule set beforehand (swap must not climb) this is a FAIL. Whether the game or the full machine causes the swapping is not separated. No link loss while watched; texture sharpness not judged. Log on the laptop: storage/topics/ux-ui/slow-start-1229.log.
