---
id: "FEAT.749"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "At dusk ground floors are mostly lit, upper floors few and dim; late at night homes are dark, inns and the watch lit"}
topic_plan: "self"
fast_check: "window light smokes"
deep_check: "dusk and night pictures of Bree before and after"
implementers: ["8a4720e5-4b8c-5511-b19f-daf42d23a017", "Graphics"]
landed: "2fb7ca921e4d 2026-12-24"
landed_work: "2fb7ca921e4d"
review: {"reviewer": "Exit line reviewer, wrote no code, 2026-12-24", "model": "sonnet", "day": "2026-12-24", "sha": "ea8dcde1d0fd", "verdict": "land", "check": ["window_light_smoke"], "remaining": "Door light and the lamp shadow trial, not started. The smoke misses the one-second timer, the line that adds Night, and SmallTown.panes().", "source": "<storage>/topics/bree-finish/1223/evening-windows-review.md", "topic": {}, "recorded_by": "8a4720e5-4b8c-5511-b19f-daf42d23a017", "landed": "2fb7ca921e4d 2026-12-24"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FEAT.749 — Bree's evening: windows lit by floor and use, restrained light at doors, late hours, a trial of lamp shadows
## Goal and scope

Request: see the sections of 2026-12-24 below (the user's words are quoted there)
Outcome: Bree's evening reads by its windows: lit by floor and use, homes dark late at differing hours, restrained door light, a trial of lamp shadows on the highest setting
Depends on: the ground-floor bays of kit houses wait for feat/house-kit-all-1223 on main
Constraints: ADR 0538 (windows do not follow the blue hour); night fill, exposure, carried light and DARK rooms stay

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- At dusk ground floors are mostly lit, upper floors fewer and dimmer; seen in Bree pictures before and after.
- Late at night homes go dark at differing hours, some stay up; inns and the watch stay lit.
- With an unknown game hour the windows stay as in the evening.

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

## Request and plan 2026-12-24

Step 8 of docs/plan/bree-finish.md, idea 3 of FEAT.624 (light as a guide). The user, 2026-12-23, to the order street, evening with idea 3, materials, daily life: 'Sounds good. 3, 4, 5, 6 sounds great!'. Study: storage/topics/bree-finish/1223/evening-study.md. Steps: 1 windows by floor and use (runtime, near no cost, needs House Kit's agreement); 2 restrained door spill with 3 a cap on overlapping lights; 4 late hours; 5 a trial of one shadowed street lamp, last, with an ADR. Night fill, exposure, carried light and DARK rooms stay as they are; 117711 names no lamp and stays dark. Check before step 1: which meshes use the second, always lit window glow in house_relief.gdshaderinc:222-237. Open with the user: homes dark late, the old lamp at 117088 dim, the lamp shadow trial, door light only on Forward+ Enhanced.

## House Kit's answer 2026-12-24

House Kit agrees that Graphics changes class Panes in house_kit_crown.gd, room_windows.gd and model_windows.gd (board b4e1b2e0a9d1). The ground-floor window bays are drawn by side_kit_draw.gd glazed_field() and lit alike by house_relief.gdshaderinc; both files are being changed on feat/house-kit-all-1223, so the ground floor follows after that branch is on main.

## The user's decision 2026-12-24

The user, 2026-12-24 about 01:20. On 'Should homes go dark late at night?': 'yes, with may be some diversity.' On 'May I try lamp shadows on one street lamp, highest setting only?' (a trial judged from pictures): 'yes, highest settings should do that'. Built as: homes go dark at different hours, seeded per house, some stay lit late; lamp shadows as a trial on the highest setting only.

## Pictures 2026-12-24

Before/after at 20:00 and 23:00 in storage/topics/bree-finish/1223/shots/evening-pairs/round2-*.png (branch @ 03fcfc1022, 0 script or shader errors). Found and fixed on the branch: window_glow.gdshader never converted its glow colour back, so upper windows shone near white; now warm, gain 1.85 to 1.2. Waits for the user's look, then review and gate. Known gap: ground-floor bays stay lit late until feat/house-kit-all-1223 is on main.

## The user's decision 2026-12-24, landing

The user, 2026-12-24 about 09:30, on 'may the evening windows land as shown' (pictures round2-*.png): 'I do not see any difference, really. Land it'. So: land steps 1 and 2. The change is too subtle to be noticed in play views; later evening steps must be visible at a glance or not be done.

## Independent review 2026-12-24 · bf5722229ae4 · fresh indemma-reviewer subagent, wrote no code

- reviewer: fresh indemma-reviewer subagent, wrote no code
- day: 2026-12-24
- sha: bf5722229ae4
- verdict: land
- check: window_light_smoke
- remaining: Fix later: the smoke misses the one-second timer, the line that adds Night, and SmallTown.panes(); pane_row scans every placement per small pane (on a worker). Ground-floor bays stay lit late until feat/house-kit-all-1223 is on main. Door light and lamp shadows not built: ticket stays open.
- source: storage/topics/bree-finish/1223/evening-windows-review.md
- recorded_by: 8a4720e5-4b8c-5511-b19f-daf42d23a017

## Note 2026-12-24

Landing gate on arch PASSED at bf5722229a; PLEASE LAND sent.

## Independent review 2026-12-24 · ea8dcde1d0fd · Exit line reviewer, wrote no code, 2026-12-24

- reviewer: Exit line reviewer, wrote no code, 2026-12-24
- model: sonnet
- day: 2026-12-24
- sha: ea8dcde1d0fd
- verdict: land
- check: window_light_smoke
- remaining: Door light and the lamp shadow trial, not started. The smoke misses the one-second timer, the line that adds Night, and SmallTown.panes().
- source: <storage>/topics/bree-finish/1223/evening-windows-review.md
- recorded_by: 8a4720e5-4b8c-5511-b19f-daf42d23a017

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
