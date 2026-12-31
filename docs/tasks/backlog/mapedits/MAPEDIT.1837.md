---
id: "MAPEDIT.1837"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "High Worker"
verification: {"visual": "the named rooms look as the acceptance says in pictures taken after the bake"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_cave_shell tests.test_cave_tunnels tests.test_edges_kits tests.test_wall_wear"
deep_check: "the edge rule over the whole map, read-only, old records against new"
implementers: ["4b239d31-938c-5f4c-97ec-74f75b0fed03", "High Worker"]
stage: "handed-over"
branch: "mapedit/sewer-review-1231@8431566d1f"
worktree: "mume3d-sewer-review-1231"
stage_note: "landing gate passed; needs the next planned bake"
assignment: {"session": "4b239d31-938c-5f4c-97ec-74f75b0fed03", "name": "High Worker", "machine": "archalpha", "worktree": "mume3d-sewer-review-1231", "branch": "mapedit/sewer-review-1231@8431566d1f", "started": "2026-12-31T19:04:38Z"}
---

# MAPEDIT.1837 — The Tube under Tharbad is a round rusted pipe

## Request

Request: the user, 2026-12-31, on the review of the sewers' walls: "What stands out: / Ow, seems like all f this needs fixing".
Rooms / stable keys: the Tube 11677, 11678, 11679, 11680, 11698, 11699.
Expected result: the Tube is a round pipe of rusted metal, as its words say ("a large, cylindrical tube", "about six feet in diameter",
"The walls of the tube are all rusted"), not a 16 m hall with a flat ceiling, which in 11679 was timber.

## Acceptance

- The six rooms are one round bore, about 5.6 m wide and 5 m high with a bowed floor: wider than six feet so that two can fight and the camera
  has room, never under 4.6 m clear across and 4.3 m high in the middle.
- Its walls, floor and roof are rusted metal; no flat ceiling and no timber.
- The bends join with no doorway or pinch between two rooms of the Tube; the sewage lies along its floor.
- The brick rooms at its ends keep their walls and doorways.
- No other cave in the map becomes metal, and every other cave surface looks as before.

## Validation

Capture rooms: 11678 along the bore, 11679 up, 11698 at the bend, 11699. After the bake.
Before it: the six rooms built in memory and measured; `tests/test_cave_shell.py`, `tests/test_cave_tunnels.py`.

## Edit and acceptance

Fact and owner: cave.tunnel_width, `data/cave_shell_pilot.json` `tunnels` "the Tube"; the rust surface is one more slice of the cave shell's
pictures (`assets/mountain/README.md`).
Follow-up once the look is accepted: the wall kit `finish_rust_tube` has no room left.
Batch: with MAPEDIT.1836.
