---
id: "FIX.1586"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "In 13353 north and south and 114535 north no black slit shows between the wall top and the ceiling"}
worker_size: "small"
topic_plan: "self"
fast_check: "ceilings_smoke: a wall's own top, not its end posts, sets where the skirt starts"
deep_check: "Pictures of 13353 north and south and 114535 north show no black slit between wall top and ceiling"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit"]
track: "House kit track"
user_word: {"quote": "IF house kit already adjusted some place and landed. And there is a ticket about this place - close it.", "day": "2026-12-30", "source": "the user to the Bugfixing session, about 22:00, relayed on the board (a8d646a8baa0)", "recorded_by": "6f05406a-8f1e-50de-9ca7-a08a71901553"}
closed: "2026-12-30"
---

# FIX.1586 — A black slit between the top of an elven kit wall and the ceiling, seen from the middle of the room (13353 north and south, 114535)
## Goal and scope

Request: Black slit between the top of an elven wall and the ceiling in 13353 (north, south) and 114535, seen from the middle of the room (user, review of 2026-12-23).
Outcome: The ceiling skirt starts from the wall's own top, not from the bake's top that counts the end posts. No new bake field is read at the old rows.
Depends on: none
Constraints: no archway; hidden ways stay hidden.

Fact and owner: wall top (tools/facts.py who room_sides.gd)

## Acceptance

- In 13353 north and south and 114535 north no black slit shows between wall top and ceiling, seen from the middle of the room.
- Roof rooms keep their roof top; rooms without an own top fall back to the baked top.

## Validation

tests/ceilings_smoke.gd; pictures of the three views on the rented machine.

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

## Pictures of 2026-12-23

Seen on bake a7fb8319e3 in <storage>/topics/feat-633/review-43/claude-1221/pictures-bake2/second/hall-long-n.png, hall-long-s.png and elostirion-wall.png. Outcome: wall and ceiling meet along the whole side, whatever the ceiling's shape (vault, beams, a higher neighbour's). Related: FIX.1194 (a house's lid on its walls), FIX.779 (cave ceiling corner).

## Rooms to look at

Capture rooms: 13353, 114535

## Reserved 2026-12-24

House kit takes this ticket (agreed with Laptop Stabilization and Mapedits on the board, 2026-12-24). Work starts after the cities package feat/house-kit-all-1223 has landed; please do not start it elsewhere.

## Note 2026-12-25

Cure is on branch feat/rivendell-one-look-1224 @ b29c93e723 (carried with FEAT.748, lands with it); kit_stair_smoke, ceilings_smoke, house_parts_smoke and far_ways_smoke are run on the rented machine on that tip

## Note 2026-12-25

Room 8048 east (FIX.1496 closing review, black bar over the wall): same kind, a 4.4 m post top over a 4.15 m wall is 0.25 m; the skirt now starts at the wall's own top. By calculation, not by picture.

## Closing review 2026-12-25

Room 8048 east: a solid black bar the full width of the east wall, between the wall top and the ceiling. Same fault as this ticket, not a roof. Picture: storage/topics/feat-633/review-43/claude-1221/after-bake-1225/pics/a4-8048-east.png. The cure 95192b7a58 is only on feat/rivendell-look-bake-1224, not on main.

## Note 2026-12-25

Tip of feat/rivendell-one-look-1224 is 1484d40829 (supersedes b29c93e723); rented tests 11 of 11 passed there: structure_dial, elven_roof, wall_kits, side_draw, town_sides, architecture, scripts_compile, kit_stair, ceilings, house_parts, far_ways

## House kit check 2026-12-30

Fix 95192b7a58 is on main. In tonight's world the walls at 13353, 114535 and 8048 are 4.15 m high and their corners 4.11 to 4.15 m, so no post stands over the wall. Proven by the baked heights, not by a new picture.

## Closed by the user, 2026-12-30

> IF house kit already adjusted some place and landed. And there is a ticket about this place - close it.

Source: the user to the Bugfixing session, about 22:00, relayed on the board (a8d646a8baa0). Recorded by 6f05406a-8f1e-50de-9ca7-a08a71901553.
