---
id: "PERF.316"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "Performance tickets"
verification: {"measurement": "with Discovery on the surroundings stand from one found room to the next"}
topic_plan: "docs/plan/performance-track.md"
fast_check: "instance_surround_smoke"
deep_check: "tools/long_frames_probe.gd with --live --discovery, before and after"
implementers: ["Performance tickets", "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb"]
stage: "in-progress"
branch: "perf/316-surround-finds-1231"
worktree: "mume3d-under-body"
assignment: {"session": "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb", "name": "Performance tickets", "machine": "archalpha", "worktree": "mume3d-under-body", "branch": "perf/316-surround-finds-1231", "started": "2026-12-31T07:26:24Z"}
---

# PERF.316 — With Discovery on, the surroundings of a town or cave are gone for seconds after every room found
## Goal and scope

Request: the Performance track (the user, 2026-12-30: "pick the most important and work on them one by one"); found by the Discovery walk of 2026-12-31
Outcome: With Discovery on, a room found no longer takes the surroundings of a town or cave away; the drawn ones stand until the new ones are made. Not in it: how long the making takes (PERF.319).
Depends on: none
Constraints: no bake input is touched

Fact and owner: fact unchanged: InstanceSurround owns the surroundings drawn

## Acceptance

- On a walk with Discovery on, the surroundings of a town or cave stand from one found room to the next, and unfinished work is not thrown away.
- Rock or ground of the old surroundings never stands over a room just found.
- Without Discovery nothing changes.

## Validation

instance_surround_smoke (check_finds); tools/long_frames_probe.gd --live --discovery before and after; pictures in Bree and Moria before and after.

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

## Note 2026-12-31

2026-12-31, main 2081f0838b, the same walk as PERF.317 at one step per 0.4 s with the worker on: after a room is found the surroundings (InstanceSurround) are gone for 1.6 s in the median and 17.4 s at most, since the key holds DiscoveryPolicy.map_revision: every find clears them and drops the unfinished job, and the job takes about 0.6 s. 100 of 106 key changes left nothing standing. Gathering is cheap (median 5 ms). Older than PERF.315, which cured only the ways out in sight. Direction: the old body stands until the new one is ready, one job at a time, the newest state next; the room found must not stay covered by the old rock or ground meanwhile. Needs pictures before and after.

## Note 2026-12-31

Two checks corrected after the walk of 08:38: on a frame land the surround's own ground is never drawn, so it covers no find; and the land itself never stands above a found room (155 finds measured, highest -0.02 m against the room's floor). Discovery walk Bree+Moria: 0 of 106 changes clear the surroundings for a find (17 before with the 4 m check, 100 of 106 left nothing standing before the ticket); what is left are true changes of place or storey, where the first job takes 0.6 s in Bree and about 2 s in Moria, nearly all of it the land mesh.

## Note 2026-12-31

Correction to the note above: the land does stand over some finds. Of 155 measured, five rooms had the old land over their floor: 38120 (0.85 m), 38125 (4.75), 38126 (2.75), 38127 (6.75) in Moria's storey -3 and 38534 (4.75) at the way in; the highest was misread from a cut list. Two of 106 changes also still cleared for a find (38534, 34343). Review: HOLD until the drawn land counts as cover (review-316.md, F1).

## Note 2026-12-31

Second look of the review at 226107b5d5: ACCEPT, F1 to F6 closed. Landing gate passed on 226107b5d5. Final measurement (finds-5.log, walks with a step each 0.4 s): nothing standing after 56 of 106 changes, 100 before; longest gap 15.0 s (17.4 before), median of the timed gaps 3.5 s over 6 (1.6 s over 12 before). The 48 of 106 noted earlier was measured before drawn land counted as cover. On Moria's storey -3 finished work is refused one after another because its land lies over a newer find, so the surroundings stay away for up to 15 s there; that needs the land made faster (PERF.319). The floor of the room entered is not later than before: Moria median 82 ms before, 47 ms now, over 79 steps (floor-before.log, floor-after.log). Lands together with PERF.319 on perf/319-land-parts-1231, merged with integration/bake-1231, because both files conflict with the bake branch.

## Note 2026-12-31

Sent to land after the bake: perf/319-land-parts-1231 @ aff8c7c03756406ecddb0b04b4028b05be195b13, merged with integration/bake-1231; 13 of 13 tests pass on the merged code with main's store list. The landing gate on this tip is left to the landing.
