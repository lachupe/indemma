---
id: "FIX.704"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.704 — Kits outside: legend_home ways into homes get kit doorways (137 of 158; 50 with the room outside on open land or water), against ADR 0134 no kit walls outside
## Goal and scope

A legend home is a space whose display is `legendhome` (tools/found_gd/layout/layout_placement.gd ~700-733; its way-in icon
`LEGEND_DOOR = "legend_home"`). Outside the home only a door in the side of each entering room is drawn
(src/runtime/rooms/space_entries.gd ~57-71 `add_door_only`; room_sides.gd ~231-234 and `home_door()` ~879-887). That door
is a kit doorway module laid by the bake (bake/side_kits.py `way_in()`, ~210-223) and drawn by
src/runtime/world/side_kit_draw.gd; inside towns the client's cave-kit builder `build_cave_boundary()` (map_room_view.gd
~1039, reached from room_sides.gd ~252-262 / ~290-299 under `SidePieces.city_draws()`) can also draw rock walls. ADR 0134
(open-world houses are models on sockets; the user: no kit walls in the outside world) forbids this outside.

Count from data (the baked edge table `data/world/edges.json.gz` the client reads, world of 2026-11-29): 158 edges carry
the `legend_home` icon; 137 have a kit doorway (not 138): elven/gate-open 84, numenorean 20, dungeonkit 16, dwarven 11,
cavekit 4, mannish 2. By the room outside: city 74, land 46, indoors 13, water 4, so 50 stand on open land or water (the
true "kit outside" set). The other 21: 19 up/down hatches (portal_icon.gd ~234-237), 2 without a doorway.

Repeat the count:
`python3 -c "import json,gzip,collections as C;e=json.load(gzip.open('data/world/edges.json.gz'));L=[v for v in e['edges'] if (v.get('portal') or {}).get('icon')=='legend_home' or any(s.get('icon')=='legend_home' for s in (v.get('portal') or {}).get('spaces',[]))];K=[v for v in L if (v.get('doorway') or {}).get('file')];print(len(L),len(K),C.Counter(v['class_pair'].split('>')[0] for v in K),C.Counter(v['doorway']['file'] for v in K))"`

Sample (room outside on open land or water): 2125 N Prairie (cavekit/gate); 3144 W Maggot's Farm (dungeonkit); 8020 N
Vineyards, Rivendell (elven); 8021 N and 8021 E Fields, Rivendell (elven); 8030 E Bottom of a Waterfall in the Bruinen
(cavekit); 8034 S Fields, Rivendell (elven); 8045 N and 8045 S Path to the Fields (elven); 84 N A Big Pond, Blue Mountains
(dwarven).

## Acceptance

- No kit doorway or kit wall on a legend_home way whose outside room is open land or water: the way in takes its look from
  both rooms' words (the entrance ladder: neighbour's hill or cliff, raised ground, a small boulder with a dark hole; a
  house model on a socket for a building), one rule in bake/side_kits.py `way_in()`.
- A contract check counts kit doorways on non-city, non-indoors sides of legend_home ways and ratchets to 0.
- City and indoors ways keep their kit doors (not in scope).

## Validation

The count command above on the next bake: 0 on land/water. Pictures of 5 of the sample.

## Decisions and evidence

Laptop, 2026-11-29 (L-JOB tickets-1129 from mume-19; the job's "138 ways built from cave-kit walls at run time" corrected:
137, mostly non-cave kits, decided by the bake outside towns). Not verified: which of the 74 city ones the client's cave
builder redraws.

## Handoff / resume

Updated: 2026-11-29 CET
Commit: none (ticket only)
Implemented: nothing
Validation: data count only
Next action: the way_in() rule for land/water outside rooms, with the ratchet
Blockers / unverified: see above

## Track C triage 2026-12-11

Judged maybe-covered by the Track C triage: later work (landed commits named in the survey, <storage>/tmp/survey/trackc/CLOSE-REPORT.md) probably fixed it, and only a picture or live look can show it. Moved to needs-verification for the verifier's pictures; the rooms come from the record.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: 6a68b235a8 edges in Python 4e(3) legend-home way rule tests; a233975447 FIX.951-953 legend home box
