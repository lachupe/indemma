---
id: "FIX.1005"
kind: "fix"
status: "done"
priority: "P0"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "0118e3c27ad8 2026-12-08"
closed: "2026-12-11"
---

# FIX.1005 — Regression: in the Blue Mountains halls (Kizdin Crafts) far walls are lit bright white while the near floor is dark; dungeon objects to remove
## Goal and scope

The user, 2026-12-08 evening, report from the client (request ade157a1ebf3e3dffce486cd88492d83, room Kizdin Crafts,
mume:9982930, space:the-dwarven-halls-of-the-blue-mountains, storey -3), verbatim: "there is some issue with lightning
of the background, remove objects in a dungeon". In chat: "I added new ticket, pull it. Important regression".

The full request, the picture reading and the camera are in [MAPEDIT.1370](../mapedits/MAPEDIT.1370.md) (filed by the
inbox as a map edit; this record owns it). Picture: <keep>/finds/request-pictures/MAPEDIT.1370.webp.

What the picture shows: underground, the near floor is dark with torch light, while far walls and columns of other rooms
stand bright white, as if lit by daylight; a round light pool lies on untiled ground at the lower left. Far rooms in a
dungeon should be dark (or not drawn), never lit white. Find which landing brought it (a regression) and fix that cause.

## Second case, 2026-12-08 evening (the user: "Another adjacent issue, i think, just reported")

Request ea6cd2a9f57f8979baa390e7435c8216, room Outside the South Gate of Tharbad (11602), verbatim: "the city wall and i
think walls kits are too bright white and flaky". Full request in [MAPEDIT.1371](../mapedits/MAPEDIT.1371.md); picture
<keep>/finds/request-pictures/MAPEDIT.1371.webp. The city wall and the kit walls are drawn pure white with only the
relief shading (the colour texture missing), the houses' walls and the far walls too; stone pieces near the gate look
see-through. With the halls case this reads as one cause: kit and wall materials lose their colour texture.

The user's settings at the time (user renderer.cfg): forward_plus on an RTX 3060 Ti, full_textures=false,
light_sdfgi=true, light_ssil=true, light_ssao=true, light_ambient_fill=1.0. Landings since 12-07 that touch materials or
textures: PERF.60 (shader texture inputs), S10 warm-up (warm_kinds), FEAT.556 (Minimum preset, launcher Graphics panel),
the far rings (perf/38), PERF.14 dressing. Check main without each, starting with PERF.60.

## Acceptance

- Kit and city walls show their stone colour (Tharbad's south gate), never plain white.
- In the Blue Mountains halls, rooms away from the player are not lit brighter than the player's room; no white walls
  in the dark.
- The objects the user asks to remove are named with the user before anything is removed.

## Handoff / resume

Updated: 2026-12-08
Next action: bisect against the landings of 12-07/12-08 (far rings, PERF.14 dressing, FEAT.556 safe start, launcher
graphics) in the halls; ask the user which objects to remove.

## Cause and fix (2026-12-08, branch fix/1005-white-walls)

One class of bug, two places: something drawn from a stand-in (PERF.3: in play a kit file not yet read is drawn as a
stand-in) outlived the file's arrival, so the piece kept the stand-in's flat palette colour (white, with only the
model's relief).

- Bake-drawn kit walls (SideKitDraw.material_of(), the city walls of Tharbad's south gate): the palette material was
  kept by the piece's name, made the first time from the stand-in mesh (no texture); the mesh was replaced when its file
  came, the material never. Now kept through ModelMeshes.keep() like the mesh, dropped when the file comes.
- Rooms built in steps (the Blue Mountains halls' rooms away from the body): StandInRenew looked at a room for stand-ins
  as it entered the window, but since PERF.14 S2 such a room lays its tail (materials, kit swaps, walls, props) only once
  its plan is laid; the stand-ins the tail laid were never watched, so the room was never built again. Now a room is
  looked at once it is whole.

Rule tests in tests/kit_load_smoke.gd: a side kit wall asked for while its file is read is drawn in its file's stone
once the file is in; a room built in steps is built again for the stand-ins its finish laid; rooms built late equal
rooms built early in what each piece is drawn in, not only its bounds. The objects to remove are not part of this fix.

## Review 2026-12-11

Verified by the bug fixes session on pictures (main a75a481c4b, off-screen on the edit machine; <storage>/verify-1005-room1-laptop/):
pass. Room 1 (Kizdin Crafts, mume:9982930) from the user's own camera of MAPEDIT.1370 and from the eyes in the room toward
bearings 56.6, 90 and 0: every far wall and column is drawn in its own stone and lit as the near ones are; the flat white
stand-ins of the user's picture are gone. The dungeon objects the user asked to remove are not part of this fix (MAPEDIT.1370).
