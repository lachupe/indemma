---
id: "FIX.1095"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "The east rock door fits the falls in 12353 and the pictured West-gate in 14967 retains its opening and face."}
topic_plan: "self"
fast_check: "Run rock_door_size_smoke for doorway bounds and pictured West-gate dimensions."
deep_check: "Run way_object_smoke and inspect whole-room east-facing views in 12353 and 14967 with found doors visible."
landed: "9ca51ad1bf29 2026-12-15"
implementers: ["1fad1507-6854-5983-b851-e93746d39bdd", "coordinator-1417f3c6c2d2"]
visual_proof: {"landed": "9ca51ad1bf29 2026-12-15", "pictures": ["<keep>/finds/after-pictures/FIX.1095/c863aad44310736c21f4e64bcc1a4933bed198a306937f14028633b47b9f4dc9-2026-12-15-12353-play-east.png", "<keep>/finds/after-pictures/FIX.1095/816b258d601a61a0613c04846c2775a4333c39ff59c797205932ef75e7811b13-2026-12-15-12353-play-west.png", "<keep>/finds/after-pictures/FIX.1095/0c39fb2e6e400919d6b747bb1ab308c8331b4e586ddc7ddad55e07cfa0e238ed-2026-12-15-12353-side-east.png", "<keep>/finds/after-pictures/FIX.1095/ecffa3b6dc7ea026bdfe7e7a5343790fc776d92bb1ce0c111bcc655c714e4d20-2026-12-15-12353-side-west.png", "<keep>/finds/after-pictures/FIX.1095/453336db932f096ba4c6ef42b974433a6894f21dc716b460a813f0732acbef21-2026-12-15-12353-overview.png", "<keep>/finds/after-pictures/FIX.1095/43afbccde8980d1f5c0635954711a4c7bc4cb6b8a18b16c7f57fc22a8e8ff107-2026-12-15-12353-close.png", "<keep>/finds/after-pictures/FIX.1095/611620c3ecef453ac77481367d4ace107939f418b0ee9d970bc447431b403c15-2026-12-15-14967-play-east.png", "<keep>/finds/after-pictures/FIX.1095/f17fdba34a94838050deac0f72fd0b3d1a00ac1912355a28d44517193ae6e4e2-2026-12-15-14967-play-west.png", "<keep>/finds/after-pictures/FIX.1095/0441824eb27f0be2100b91f6d27b5f4709d9a71a2e0069fb776bbbfa14f83f78-2026-12-15-14967-side-east.png", "<keep>/finds/after-pictures/FIX.1095/55db001467ca9c9148e409f654eebb7ce38cac86594a3b5638948c71936e2ebd-2026-12-15-14967-side-west.png", "<keep>/finds/after-pictures/FIX.1095/7a5c3db216a2a549375bf9d4e9df2220ebc8fdd302c1259ef081ba556ef9f4e3-2026-12-15-14967-overview.png", "<keep>/finds/after-pictures/FIX.1095/1ae6f5644240432b41b4830e9cd56ee16de62e2bd89a7ec255b5c1bb74237d24-2026-12-15-14967-close.png"], "scope": "e2a9318cd9db4778d83a819f8cef4208b8d9508969613389554363821cd3ff2d", "condition": "The east rock door fits the falls in 12353 and the pictured West-gate in 14967 retains its opening and face.", "head": "4d8e6a2d0dc274e7cf6cf4e19bbfbeba44a1e782", "reason": "Yes. 12353-side-east shows paired stone leaves inside a narrow surround between the boulders at water level. Play-east and overview show open banks and pool around it. 14967-side-east preserves the inscribed paired leaves recessed in the tall, broad West-gate face. Play-east, west, close and overview show the forecourt and lake approach clear. All twelve views inspected."}
review: {"reviewer": "coordinator-799c2c1a41bf", "model": "gpt-6.3-astra", "day": "2026-12-15", "scope": "1be0d3f7704cb053db92f582b384923da9fe73afb8f2180be485242884df9589", "topic": {}, "checks": {"ticket-1": ["pass", "rock_door_size_smoke checks eight openings across flat, wall and slope meshes. The former 13.8 width exceeds the 9.55 bound for 2.75 by 3.4. The landed gate passed these bounds including height and depth."], "ticket-2": ["pass", "WayInlayLook.opening_of and scale_of retain the pictured OPENING and scale 1. The width assertion covers the flat and both feathered edges. 14967-side-east shows the inscribed pair recessed into the broad face."], "ticket-3": ["pass", "12353-close and side-east show a narrow rim around the pair at pool level between the boulders. In play-east the banks remain visible on both sides."], "fast_check": ["pass", "Package rock1095g land.log records rock_door_size_smoke exit 0 in 5s including pictured scale, width and opening."], "deep_check": ["pass", "gate1095-1215 ran way_object_smoke with exit 0 in 6s and nine error lines beginning with missing fixture way records. Verified actual rendered doors separately in all twelve verify1095-265ad6 views from 4d8e6a2d0d."], "visual": ["pass", "12353-play-east shows the small stone surround within the falls. 14967-side-east shows the decorated seam and tall recessed opening. Reverse and overview views preserve the pool and forecourt approaches."], "regression": ["pass", "Reviewed 9ca51ad1bf against its first parent. WayLooks.build passes leaf size through the shared inlay path. Applying ordinary door scaling to pictured inlays would shrink the West-gate. The kind and pictured condition retains its scale and strokes, protected by the pictured checks and 14967-side-east."]}}
stage: "user"
branch: "coord/1095-1215"
stage_note: "Visual checks and independent review passed"
---

# FIX.1095 — A found rock door's face is sized from the West-gate, not its own doorway (12353 Glanduin falls, MAPEDIT.465)
## Goal and scope

The user, 2026-12-11, of the picture `<storage>/mapedit-shots-1211/eregion/b1/MAPEDIT.465/12353-play-north.png`: "the entrance to
the Glanduin falls (MAPEDIT.465, room 12353) looks about 4 times too big. This likely is a regression, that happened after bake
changes. Worth looking into"

The slab is the found look of the secret door 12353 east -> 119476 (found_leaf "rock" -> WayLid.FOUND_AS "rockdoor" ->
WayInlayLook). The face was built from the West-gate of Moria's constants (OPENING 4.4 x 5.9, rim 0.6 + 3 + 1.1 each side, depth up
to 14) whatever the door's own doorway (here 2.75 x 3.4): 13.8 wide, 8.7 tall, 13 times the doorway's area. A found rock door's face
is now sized from its own doorway (the row's leaf.size); the pictured West-gate (14967 east, MAPEDIT.148) keeps its picture's opening
and its door_sizes scale. Paths: src/runtime/rooms/way_looks/inlay_look.gd, way_looks.gd.

Fact and owner: way.side_opening (bake/edges/way_opening.py:fitted_leaf) owns the doorway; WayInlayLook is a reader.

## Acceptance

- A found rock door's face stays within its doorway plus twice its height wide, twice its height tall, three times deep
  (tests/rock_door_size_smoke.gd, over door sizes and land shapes).
- The West-gate's face and opening unchanged.
- 12353's found door reads as a door in the rock about its doorway's size (8.2 wide, 5.2 tall incl. 0.5 sunk, was 13.8 x 8.7).

## Validation

Capture rooms: 12353, 14967

tests/rock_door_size_smoke.gd; quick_gate. Look at 12353 in the next package's shots.

## Decisions and evidence

- Regression in what shows, since ac44eca896 (2026-12-09): WayObject.is_found() became DiscoveryPolicy.row_known(), true for every
  secret while discovery is off (captures, mapedit shots), so all 153 found_leaf "rock" doors now show the face. The oversized face
  itself dates from before 2026-12-01 (InlayDoor). The baked row is unchanged since 12-04.
- Changes: every found_leaf "rock" door (153 rows) when shown found, and the three unpictured inlay/rockdoor rows (113001 west, 943 west,
  15279 east: 2.2 x 2.95 at scale 0.5 before, their own doorway now).
- Related: FIX.483 (grey slab door too big) and FIX.526 (Moria-gate stone as every rock-wall way in); neither records a user decision on
  the found rock door's size. Findings: `<storage>/hunt/falls-rockdoor-1211.md`.

## Handoff / resume

Updated: 2026-12-11 (Europe/Berlin)
Commit: branch fix/falls-rockdoor-size
Implemented: WayInlayLook.opening_of/scale_of/face_of; the rock door's rim and reach scale by its doorway's height
Validation: rock_door_size_smoke, way_object_smoke pass; quick_gate below
Next action: land; look at 12353 in the package's shots
Blockers / unverified: no capture taken (workers do not capture during a package)

## Verification 2026-12-15: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/FIX.1095/c863aad44310736c21f4e64bcc1a4933bed198a306937f14028633b47b9f4dc9-2026-12-15-12353-play-east.png
- <keep>/finds/after-pictures/FIX.1095/816b258d601a61a0613c04846c2775a4333c39ff59c797205932ef75e7811b13-2026-12-15-12353-play-west.png
- <keep>/finds/after-pictures/FIX.1095/0c39fb2e6e400919d6b747bb1ab308c8331b4e586ddc7ddad55e07cfa0e238ed-2026-12-15-12353-side-east.png
- <keep>/finds/after-pictures/FIX.1095/ecffa3b6dc7ea026bdfe7e7a5343790fc776d92bb1ce0c111bcc655c714e4d20-2026-12-15-12353-side-west.png
- <keep>/finds/after-pictures/FIX.1095/453336db932f096ba4c6ef42b974433a6894f21dc716b460a813f0732acbef21-2026-12-15-12353-overview.png
- <keep>/finds/after-pictures/FIX.1095/43afbccde8980d1f5c0635954711a4c7bc4cb6b8a18b16c7f57fc22a8e8ff107-2026-12-15-12353-close.png
- <keep>/finds/after-pictures/FIX.1095/611620c3ecef453ac77481367d4ace107939f418b0ee9d970bc447431b403c15-2026-12-15-14967-play-east.png
- <keep>/finds/after-pictures/FIX.1095/f17fdba34a94838050deac0f72fd0b3d1a00ac1912355a28d44517193ae6e4e2-2026-12-15-14967-play-west.png
- <keep>/finds/after-pictures/FIX.1095/0441824eb27f0be2100b91f6d27b5f4709d9a71a2e0069fb776bbbfa14f83f78-2026-12-15-14967-side-east.png
- <keep>/finds/after-pictures/FIX.1095/55db001467ca9c9148e409f654eebb7ce38cac86594a3b5638948c71936e2ebd-2026-12-15-14967-side-west.png
- <keep>/finds/after-pictures/FIX.1095/7a5c3db216a2a549375bf9d4e9df2220ebc8fdd302c1259ef081ba556ef9f4e3-2026-12-15-14967-overview.png
- <keep>/finds/after-pictures/FIX.1095/1ae6f5644240432b41b4830e9cd56ee16de62e2bd89a7ec255b5c1bb74237d24-2026-12-15-14967-close.png

## Independent review 2026-12-15 · 9ca51ad1bf29 2026-12-15 · gpt-6.3-astra · coordinator-799c2c1a41bf

- ticket-1 pass · rock_door_size_smoke checks eight openings across flat, wall and slope meshes. The former 13.8 width exceeds the 9.55 bound for 2.75 by 3.4. The landed gate passed these bounds including height and depth.
- ticket-2 pass · WayInlayLook.opening_of and scale_of retain the pictured OPENING and scale 1. The width assertion covers the flat and both feathered edges. 14967-side-east shows the inscribed pair recessed into the broad face.
- ticket-3 pass · 12353-close and side-east show a narrow rim around the pair at pool level between the boulders. In play-east the banks remain visible on both sides.
- fast_check pass · Package rock1095g land.log records rock_door_size_smoke exit 0 in 5s including pictured scale, width and opening.
- deep_check pass · gate1095-1215 ran way_object_smoke with exit 0 in 6s and nine error lines beginning with missing fixture way records. Verified actual rendered doors separately in all twelve verify1095-265ad6 views from 4d8e6a2d0d.
- visual pass · 12353-play-east shows the small stone surround within the falls. 14967-side-east shows the decorated seam and tall recessed opening. Reverse and overview views preserve the pool and forecourt approaches.
- regression pass · Reviewed 9ca51ad1bf against its first parent. WayLooks.build passes leaf size through the shared inlay path. Applying ordinary door scaling to pictured inlays would shrink the West-gate. The kind and pictured condition retains its scale and strokes, protected by the pictured checks and 14967-side-east.
