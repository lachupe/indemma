"""The water guard of the props bake (the user, 2026-11-01: trees stood in the middle of rivers). What grows on land (a
kind's `on_land` in data/props/rules.json: tree, bush, crops, hedge, flowers ...) is never drawn on the bottom of the
water (UNDER_WATER_TERRAIN: tools/props_bake.py decides it `placement`); in a river's or a lake's own room
(BANKED_TERRAIN) the client stands it on the room's bank only (src/runtime/rooms/prop_land.gd), and the bake counts those. The
shallows (marsh, island, flooded field) are ground with water on it: reeds and trees grow there."""
UNDER_WATER_TERRAIN = {'UNDERWATER'}
BANKED_TERRAIN = {'WATER', 'RAPIDS'}
WATER_GUARD = ('water guard: under water, not drawn, by kind', 'water guard: on the bank only (client), by kind')
