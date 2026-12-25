---
id: "FIX.1238"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "in the explorer a door and a Zone at the same point: thing_at picks the door; in an instance no Zone tint, pick or far region name (tests/door_over_zone_smoke.gd)", "visual": "891 zoomed in: a click on the scree door selects the door, no region mark drawn"}
topic_plan: "self"
fast_check: "tests/door_over_zone_smoke.gd"
deep_check: "a picture of 891 zoomed in after a click on the door"
landed: "ea5f662b15b6 2026-12-19"
implementers: ["agy-ca702afd", "db542ac0-5eb8-5e4d-b6e7-e5644d9a611e"]
review: {"reviewer": "fresh reviewer e68e2747 (Antigravity subagent)", "day": "2026-12-19", "sha": "ea5f662b15", "verdict": "land", "check": ["door_over_zone_smoke"], "source": "reviewer's own transcript, Antigravity session e68e2747 (verdict PASS at ea5f662b15)", "landed": "ea5f662b15b6 2026-12-19", "topic": {}, "recorded_by": "de1f7735-7aa1-43a8-b8e6-bbcdf0609d17"}
requests: ["9a6da16ab024d823fb290aa494be9bb4"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1238 — In an instance, a click on a door picks the region label (Lhun Valley) behind it; region marks stay drawn while zoomed well in
## Goal and scope

Request: the user, 2026-12-17 20:29 UTC, from their install 86c4c606 (request 9a6da16ab024d823fb290aa494be9bb4, Dark Alcove
891), verbatim: "I cannot click on the door, it selects the Lhun Valley instead. Remove this marks while in the instance and
zoomed well in"
Picture: `<keep>/finds/request-pictures/9a6da16ab024d823fb290aa494be9bb4.webp`. An orbit view from above the small cave room
891 inside its rock; the character stands in the room; the door's name "scree" is drawn over the doorway at the room's back.
No region mark is visible in the picture itself; the click went to "Lhun Valley".
Outcome: (1) a click on a door (or anything of the room) inside an instance reaches it, never a region label or mark of the
outside map behind or over it: find the one place that orders click targets and fix it there; (2) the outside map's region
marks are not drawn (and not clickable) while the player is in an instance and zoomed well in. Which marks "this marks" are is
read from the client at that view (region names, the door's name label, or both); record what was found.
Depends on: none known.
Constraints: one click-target order, no per-room exception; tests guard the rule.

Fact and owner: `click.target` (`CommandRunner.thing_at`, the one order of click and hover targets) and `map.outside_marks`
(`CameraController.outside_map_size`, whether the outside map's region marks exist in the view); both rows added here.

## Acceptance

- In 891 (an instance), zoomed in, a click on the scree door selects the door, never Lhun Valley.
- While in an instance and zoomed well in, no region mark of the outside map is drawn or clickable.
- A rule test: a room's own pickable (door, way) wins over a region label at the same screen point.

## Validation

Rule test: tests/door_over_zone_smoke.gd. A picture of 891 zoomed in with the click result after the fix.
Capture rooms: 891

## Decisions and evidence

Filed by the Stabilize session from the user's request, 2026-12-17. The neighbouring request on the same room (the scree
cover not filling the doorway) went to FIX.1199's Covers.

Fixer findings, 2026-12-17:
- Why the click went to Lhun Valley: two click orders. `InputController._input` asked `ZoneController.mouse` before
  `CommandRunner.mouse`, so a Zone (FEAT.6 region) under the pointer took any left click, door or not; hover had the same
  second path. Fix: the Zone is one kind in `CommandRunner.thing_at`, after figure, loot, container and door and before room;
  the left click opens its card from `CommandRunner.mouse`; hover reads it through `WorldHover`. `ZoneController.mouse`,
  `click` and the old `hover(cell, amount, pointer)` are deleted, and `InputController` no longer holds the Zones.
- "This marks": the outside map's region marks, i.e. the Zone tint, its hover tip and card, and the far place names
  (`PlaceLabelView`), all driven by `CameraController.area_amount()` / `far_share()`. Those come from `whole_map_size()`,
  which measured the horizon of the frame shown; in an instance that is the instance's own small span, so even zoomed in the
  view counted as "far" on the outside map. The door's own name label is the room's, not a region mark, and stays.
- Rule, from the existing notions only: the outside map has a whole size only in `MapLayout.WORLD`
  (`window.active_frame`, the same "in an instance" notion `atlas_amount` uses). In an instance there is no Zone tint, tip,
  pick or far name at any zoom, so "zoomed well in" needs no new threshold. No look question is left open.
- Upper storeys (review D2): `whole_map_size()` measured the shown storey's horizon, so a sparse high storey counted as
  "far" at play zoom. It now measures the world's level-0 ground (`MapHorizon.ground_span()`) whatever storey is shown,
  behind the same frame gate; the overview's fitted size no longer enters the rule.
- Hover (review D1): `WorldHover.update()` reset `zone` only in `clear()`, so moving from a Zone straight onto a door,
  figure or item kept the Zone's tip and tint beside the door's pill. `zone` is now set from `thing_at` on every path.
- Rule test: `tests/door_over_zone_smoke.gd`, driven through `InputController._input` and real pointer motion (a door wins
  over a Zone at the same point; a Zone away from the room's things is hovered and opens its card; moving from it onto the
  door unhovers it; on an upper storey the size is the ground's; in an instance nothing of the outside map is drawn or
  pickable). `tests/zones_smoke.gd` follows the new API.

## Handoff / resume

Updated: 2026-12-17 Europe
Next: land branch `fix/1238-door-click-instance-1217`; then a picture of 891 zoomed in with a click on the scree door.

## Pictures read 2026-12-22

A fresh verifier read the pictures of 2026-12-19 (<storage>/ticket-shots/stabilize-nobake-1219/laptop and its two retake folders; full text in <storage>/topics/stabilize-1221/VERDICTS-1222.md). Reading: retake: no region mark is drawn, but no picture shows the state after a click on the scree door. View wanted: 891:orbit:0:0.6:18 after a live click. Not applied as a verdict: tools/verify_tickets.py takes only its own capture as evidence, and these were custom views, so stage and status stay.

## Independent review

Reviewer: an independent reviewer (not named), 2026-12-18. Judged SHA: 1dee8aa7e4. That is older than what landed: the landed commit ea5f662b15 was made on top of it. Verdict: LAND, "The picture of 891 is still owed after landing". Original: <storage>/ticket-analysis-1216/review-1238.md.

## Independent review 2026-12-19 · ea5f662b15 · fresh reviewer e68e2747 (Antigravity subagent)

- reviewer: fresh reviewer e68e2747 (Antigravity subagent)
- day: 2026-12-19
- sha: ea5f662b15
- verdict: land
- check: door_over_zone_smoke
- source: reviewer's own transcript, Antigravity session e68e2747 (verdict PASS at ea5f662b15)
- recorded_by: de1f7735-7aa1-43a8-b8e6-bbcdf0609d17

## Note 2026-12-22

Reopened 2026-12-22: request camera in request 9a6da16ab024d823fb290aa494be9bb4 (<keep>/finds/remote/records), room 891, camera pose 544.54:10.32:184.19:358.9:19.5, field of view 40. Picture missing: no passed picture of the whole room from this camera on or after the landing ea5f662b15b6 2026-12-19. The review of 2026-12-22 and its named check stand.

## Request link 2026-12-22

the request's words, room and day are this ticket's own; the intake held it for this ticket (requests 9a6da16ab024d823fb290aa494be9bb4)

## Retake 2026-12-24

The verifier could not answer from the pictures (tools/verify_tickets.py apply): stills cannot show this: the ask includes a click on the scree door selecting the door instead of the Lhun Valley region label, and no picture shows a click, cursor, selected target or its result. The two stills do show 891 zoomed in with no region mark drawn, but the click-target outcome is not shown.
Missing view: room 891, zoomed in, a captured click/hover on the scree door showing the door selected (not Lhun Valley), plus zoomed well in showing no region marks
Capture plan: 858c321c370caafe28f8019b37c79a86fdb4e882414c88a16629a618387d4708

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
