---
id: "FIX.703"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Cities Icons session (Bree)"
---

# FIX.703 — Houses: miniature houses near 118170 (Staddle, Combe, Village Trail) stand on pale-green square turf aprons - FIX.668's no-plate rule covers world-land houses only
## Goal and scope

Houses near 118170 (and 118088) stand on pale-green SQUARE pads, the look FIX.668 removed ("house socket = land levelled to
the model footprint, keeping the area surface; no green square plate"). Seen in the laptop's s1129g pictures on main
f5d0a4581: arch `storage/tmp/shots-s1129g/118170-play.png` and `118088-play.png` (L-JOB shots-1129-bree, 2026-11-29 10:45).

They are not surface.json `house_pads` (none near here). The houses are miniature rooms (plate kind "built") carrying hand
models (edges.json.gz `models`, from the overlay's `house_model`):
- Staddle: 118112 Barn, 118122 and 118123 Cosy_Hut, 118126 Village_Timber;
- Village Trail: 118164 Small_Cabin, 118155 Small_Shed (117867 Pipeweed Barn has no `models` entry);
- Fields of Combe: 118156 and 118157 Timbered_House, 118139 and 118154 Small_Shed;
- 118007 Lumberjack's Hut, a single-room terrace.

Likely source: the turf apron in src/runtime/rooms/map_roof.gd (~404-408) is drawn unless `on_house_floor()`, and
`MapLayout.house_floor()` (src/shared/map/map_layout.gd ~717-719) is false for realised (miniature) rooms. The apron is
`Smial.apron_mesh()` (src/runtime/rooms/smial.gd ~273): the room area plus 2.6, in `TURF` #666b5a (smial.gd ~57). So
FIX.668 covers world-land houses only. Matches the 2026-11-28 acceptance note on 9904: "May be because its a miniature it is
still broken". Owned paths: map_roof.gd apron, map_layout.gd house_floor().

## Acceptance

- One rule for every house model, world-land or miniature: no square apron/plate under it; the ground under a house keeps
  its area surface (FIX.668's rule), and a test forbids an apron under any room that carries a house model.
- 118170's and 118088's neighbourhoods (and 9904) show the houses on their own ground in pictures.

## Validation

Unit/contract test over the layout: rooms with a house model get no turf apron. Pictures of 118170, 118088, 9904 play view
after the landing.

## Decisions and evidence

Laptop, 2026-11-29 (L-JOB tickets-1129 from mume-19), from the pulled world pack and the two pictures. Not verified: which
pad in the pictures belongs to which room, and whether the miniature terrace plates (surface `terraces`, levels 5.57, 9.25,
5.15) add to the look. Related: FIX.668.

## Handoff / resume

Updated: 2026-11-29 CET
Commit: none (ticket only)
Implemented: nothing
Validation: data read and pictures
Next action: confirm the apron is the square (a capture with the apron off), then one rule for house_floor()
Blockers / unverified: see above

## Work 2026-11-30 (Cities Icons session, branch fix/bree-pads-terraces-1130)

One rule (MapRoof.build_turf_model()): a turf apron is a hole's only (`dug_in`, Settlements.is_smial()); a building model, on world
land or in a miniature, stands on its own ground with none. tests/smial_roofs_smoke.gd: every non-hole building model is checked
for no TurfApron (`building_checks()`). To check live after the landing: 118170, 118088, 9904 play view.
