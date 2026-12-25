---
id: "FIX.1590"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "far_ways_smoke passes, and pictures show no gap or black beside or under the stair at 37879 north"}
worker_size: "small"
topic_plan: "self"
fast_check: "tests/far_ways_smoke.gd: a passage in a built opening fills it jamb to jamb"
deep_check: "off-screen pictures of 37879 north, 1496 north and other kits on the rented machine"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit"]
landed: "45ceeea9b8dd 2026-12-24"
landed_work: "45ceeea9b8dd"
track: "House kit track"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1590 — A stair up or down in a built opening is narrower than the opening: black gaps left and right of it (Moria 37879 north)
## Goal and scope

Request: the user's words of 2026-12-23, below.
Outcome: the flight a room's side draws to a room on another storey fills its opening jamb to jamb in the stone of the room's kit. Not here: the gate's height (FIX.1566), the floor's shape (FIX.1585, FIX.1589), the ways up and down inside a room (FIX.1587).
Constraints: ADR 0330 (a stair is part of the building it climbs through), ADR 0506 (ladders, ropes and cave steps keep their kind)

Fact and owner: new: way.far_flight, src/runtime/features/far_ways.gd

## Acceptance

- In every finished room the flight in a side's opening is as wide as the opening; no black beside or under it (37879 north).
- It wears the stone of the room's own kit, and its foot stands on the drawn floor.
- Natural cave rooms, ladders and ropes are drawn as before.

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

## The user's words 2026-12-23

On <storage>/topics/feat-633/review-43/claude-1221/pictures-bake2/second/gate37879-straight.png and gate37879-along.png: "Also, such stairs should take the space at least. there should be no openings left and right". Outcome: a stair in a built opening is as wide as the opening, jamb to jamb, its sides closed by the wall; it is made of the room's own stone, and nothing black shows beside or under it. By rule for every built kit; ladders, ropes and natural cave steps stay as they are.

## Note 2026-12-23

Capture rooms: 37879

## Note 2026-12-23

Built on fix/stair-width-1590-1223 @ 45ceeea9b8, no bake needed. far_ways_smoke, kit_stair_smoke, architecture_smoke, scripts_compile_smoke pass on the rented machine; not gated. Unverified: the look with the gate raised (FIX.1566).

## Note 2026-12-24

The user, 2026-12-24: all Moria tickets belong to the House kit session.

## Parked 2026-12-24

Parked (status unchanged, in verification). On main; m37879-side-north.png shows the stair jamb to jamb, no black beside it. Missing: a flight going down, an independent review. Stage 1a. Related fault with no ticket: every hall-to-hall stair is 6 units wide whatever the words say (37597), part of stage 3a. Head ticket: FEAT.451 (hand-over for a fresh agent; plan and readings in the knowledge repo, readings/moria-hall-or-cavern-2026-12-24/plan/).

## Closing review 2026-12-25

Held. The rising flight at 37879 north is shown, jamb to jamb in kit stone with rails. Missing: the down flight in a built room. 119969 south is a natural-rock room; its flight is the old plank passage (far_ways.gd build_passage), so it does not prove the built flight. Cheapest proof: eyes and side view at the lower end of the 37597 west stair (partner 37598, east side), if that room is built, or a recorded far_ways_smoke run on main.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
