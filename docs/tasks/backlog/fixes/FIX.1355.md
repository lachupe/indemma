---
id: "FIX.1355"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "made-up pair has no rib and 109292's cause of no change is named"}
topic_plan: "self"
fast_check: "the made-up case of the acceptance"
deep_check: "landing gate"
implementers: ["509f6c5f-7a9a-40b3-b8cd-0c577d46a8f3", "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "98eadd96-ad25-5797-8023-ee0843e66119", "Bake", "Big Stabilization", "Bug fix tickets", "Tickets Verification", "d869c508-761f-535d-9205-e0d6efccbc04"]
landed: "4a317362f8c0 2026-12-25"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1355 — Cave rooms on one storey with a floor step between them get a rock rib instead of an open passage
## Goal and scope

Request, the user's words:

- MAPEDIT.1335, 2026-12-01, 109292 Submerged Cavern:
  > may be move this room next to the rooms with exit D into it and just lower it a little bit. Like place it on the same storey, but a meter or two lower and open up the cave. Exit down will lead into the submerged cavern

Outcome:

A vertical way between two rooms on one storey, side by side with a step of floor, is a passage: the shell opens the side and the way is a slope or steps.

Area: cave shell. Priority: 15 baked pairs stand this way (the first count, 17, could not be reproduced); 7 of them open.

### Symptom

15 baked pairs of cave rooms on one storey, joined by a vertical way, have a rib between them. 109292 is the case the user named.

### Cause

"Proven" means a function was run or the baked data shows it. "Read" means the code only. "Inferred" means neither.

- Proven: `bake/cave_shell/rooms.py` leaves a vertical edge with `continue` before `joined.add`, so the pair counts as not joined.
- Proven: `side_passage()` in `bake/ways/shell_ways.py` (and its GDScript copy in `tools/found_gd/ways/way_rules.gd`) returned false when both storeys are equal.

## Acceptance

- Made-up case: two cave rooms side by side on one storey, 2 apart in floor and joined by "down" and "up", have no rib between them. A door, a climb, a ladder or a one-way pair keeps it.
- 109292 lies beside the rooms that lead down into it, a metre or two lower, and the cave is open between them.
- The 15 pairs are listed before and after.

## Validation

A rule test on the made-up case above; the rooms on pictures after the bake.
Capture lines:

```
submerged-cavern:109292:orbit:0:0.6:30
```

## Decisions and evidence

- Map edits: MAPEDIT.1335
- FIX.1192 (ways down).

### Finished edits that wait for this

The line for 109292: (515,-71), storey -1, elevation -2, in `space:entrance-to-a-tunnel`. The line that stands today is in `hand_20261119_mirkwood_west.json`.

## Handoff / resume

Updated: 2026-12-21
Commit: none
Implemented: nothing (filed while covering all open map edits)
Validation: none
Next action: refine and route, then a fixer
Blockers / unverified: see the proof levels under Cause

## Implemented 2026-12-22

Rule (way.vertical, the ways step): two shell rooms on one storey take a side passage when their floors differ by more than 0.3, the planned piece is steps or a path, both ways lead to each other, and neither is a DOOR or a CLIMB. One room draws the piece; the shell reads the passage and lays no rib. Read on the shipped world (older than the base), all had 0 open before unless said: open: 8143>8144 "deeper and deeper the passage makes its way"; 8154>8163 "descends to the west"; 13909>13910 "winds down to the fissure's base"; 14179>14178 "extremely steep angle", a rope for support (gets steps, milder than its words); 60839>60838 "four steps have been dug into the solid granite floor"; 108248>108249 "slopes gently upwards and northwards" (5.1 open before); 109558>109555 "a steep, inclining tunnel". closed, one-way: 8132>8133 "sharply-slanted shaft", "scramble down"; 112314>112310 "a giant crack in the floor". closed, climb: 60204>60205 "a tight pit"; 119382>119381 "a ledge high up". closed, ladder: 8608>8607 "leading down into a narrow hole". closed, door: 9361>9362 "hidden granite goblin door"; 109557>109560 "caved in"; 115088>115081 "a dark hatch made of timber". 111388>111384 is a door too and stays open by its level exit. Open point: 109290>109292 is one-way on the map (109292 up leads to 109291 only), so after MAPEDIT.1335 only the side to 109291 opens.

## Verification 2026-12-22: failed

The landing 89cca6448a11 names it in a `Fixes:` trailer, but its rooms (109292) printed the same before and after the package (tools/room_changes.py show FIX.1355): an unchanged room cannot pass, so it is open again.

## Fault in bake1300, 2026-12-22

tests.test_vertical_ways_census: arrow_buried 1, room 60838 down. The new side passage 60838 to 60839 (one storey, step 6.13) raises the shell's ground to 0.57 over the arrow of the stairs down at (1.45, 4.2), floor -1.53. The stairs are unchanged; their seat does not know the passage. No map data changed there. Routed to the coordinator for Bake workers.

## Note 2026-12-23

Stays open. The rule (fa7a163f69) is on main and bake1300 baked it, but room 109292 printed unchanged for a real reason: it has not been moved beside its neighbours yet (MAPEDIT.1335 is open), so the second acceptance line is not met. The fault at 60838 below is also unanswered.

## Note 2026-12-24

Second look 2026-12-24 (reading and the rule functions on the baked edges, no bake): 109292 printed the same after 89cca6448a11 because the hand line of MAPEDIT.1048 held it a storey under 109291, so the pair was never the one-storey case this rule covers. The line of MAPEDIT.1335 (515,-71, storey -1, elevation -2.0) is applied in the package nb1233 (bea8a0673a). With it floor_step and side_passage answer True for 109291 to 109292: the cave opens there. 109290 to 109292 is one-way and keeps its rock; FIX.1453's branch gives it a climb at the side. No code change needed. Of the 15 pairs 7 stand open; the 8 others are one-way, climbs, ladders or doors, as the acceptance says. Next: after nb1233 has landed, read the pair in the baked data and take the picture submerged-cavern:109292:orbit:0:0.6:30, then close. Findings: storage/topics/bugfixing-1223/b6-1355-findings.md.

## Note 2026-12-24

2026-12-24: way_placement_smoke is red on main (839bdf4484) at this ticket's own made-up pair, floor step 200 / 201: the 2.0 step given by a room entry's elevation ends as 0.00 between the floors, so no side passage is planned. The pairs beside it (DOOR, CLIMB, one-way, 4.6 step) keep their step, so only a two-way unflagged cave pair is levelled. Not found yet: which step levels it, and whether real pairs lose their passage the same way. The smoke is map tier and in no gate. Seen by FIX.1208's run; not caused by that branch.

## Note 2026-12-24

2026-12-24: the red way_placement_smoke pair (floor step 200/201) is a setup error in the smoke, read in code, not run. It made the step with a room entry's elevation, which the made-up bake applies to no world room (space_elevation.apply_hand leaves the world frame to the land step, and the made-up map had no land), so every floor was 0. The note above that only 200/201 is levelled is wrong: run_all.sh prints a smoke's first 8 failure lines only, so the pairs 220-250 were cut off and, by reading, were level too. Changed on fix/1355-refix-1224: the step is now a sampled land (BakedFixture.land). The side passage rule is unchanged, and by this reading real pairs do not lose their passage this way (their heights come from the land step). Unrun: way_placement_smoke, gate. Still open from before: the picture of 109292 and the arrow fault at 60838.

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
