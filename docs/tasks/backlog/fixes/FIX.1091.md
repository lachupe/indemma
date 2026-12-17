---
id: "FIX.1091"
kind: "fix"
status: "needs-verification"
priority: "P0"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "622ea7723c0f 2026-12-12"
asked_user: "2026-12-16 622ea7723c0f 30ed83660e24a632 the user decided 2026-12-16: \"put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it\""
stage: "user"
branch: "fix/release-map-shape"
---

# FIX.1091 — A way's head model sank by the way's floor_rise: the well and head_model() read two different way frames (5640, 5808, 13189)
## Goal and scope

catacomb_entrance_smoke (map tier), red on main fc4dbcdaed and 470966baa1 (green on 2026-12-08): `5640: the catacomb's ground layer on the land, a little into it (-1.97..-1.22)`, the same at 5808 (-1.51..-1.12) and 13189 (-1.61..-1.42): the ruined catacomb over a room's way down sank 1.1-2.0 into the land.

Fact and owner: way.height (owner tools/found_gd/ways/way_heights.gd:row_of; floor_rise is its foot); the way's frame in the room is now one function, src/shared/map/way_shape.gd:frame.

## Acceptance

- The way well (MapRoomView.build_vertical_exit) and every piece set to the land inside it read one frame, WayShape.frame(): turn, foot_of() (point.y + floor_rise), the drawn scale.
- No head model sits deeper than its ground line.

## Validation

catacomb_entrance_smoke by name: the three heads land (5640 -0.59..0.16, 5808 -0.39..0.00, 13189 -0.30..-0.11; <storage>/jobs/rs-cata.log); its one red left is 10972's hatch lid, FIX.1092, another cause. tools/quick_gate.sh.

## Decisions and evidence

- Cause: cc545ba21b (2026-12-09) put the record's floor_rise into the well's position, but RoomWaysBuilder.head_model() read the land through WayShape.in_room(), which has no floor_rise: the head was set to the land's height in the room inside a frame already floor_rise lower. Two descriptions of one frame.
- Fix: WayShape.frame() is the one; the well's transform is it; head_model() reads the land into it (WayShape.ground_in_frame()). WayShape.in_room() (xz uses: the walker, the bake's way rules) is unchanged here: moving its y onto frame() changes bake inputs (tools/found_gd/ways/way_rules.gd, way_heights.gd) and the walker, a follow-up for the ways lane.

## Handoff / resume

Updated: 2026-12-11 Europe/Riga
Commit: branch fix/release-map-shape
Implemented: WayShape.frame()/ground_in_frame(); MapRoomView.build_vertical_exit() and way_scale(); RoomWaysBuilder.head_model().
Validation: the three heads land; 10972's lid is FIX.1092.
Next action: none
Blockers / unverified: WayShape.in_room() still has no floor_rise for its other readers (heights not read there today).
