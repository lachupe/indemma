---
id: "FIX.185"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
legacy_id: "FIX.185"
owner: "unassigned"
closed: "2026-10-25"
---

# FIX.185 — A ridden mount that arrives under its rider is drawn as a man (trained horse, dales-pony, pack horse)
## Goal and scope

The user (2026-10-14): saw "some man riding another man, written 'trained horse'". The log had "Grekko picks up a
trained horse's reins and starts riding him." and "A trained horse is in an excellent condition."

The mob database is right: `data/mobs/mobs.json` "trained horse" has `race: horse` and no hand `model`, and the
creature catalogue resolves the name "trained horse" to the `horse` archetype (`data/creature_catalogue.json`
"horse", models Horse / Horse_White, installed and used in Fornost that night per the user's zone_models.json).
The name is never what is read: the figure is built **before MUME has said its name**.

Owned paths for the fix: `src/runtime/world/room_occupants_bodies.gd`, possibly `src/runtime/session/room_chars.gd`; a new smoke.

## Cause

MUME/MMapper announce a mount that comes in under its rider with a **bare-id `Room.Chars.Add`** first, the rider's Add
(with `driving: <mount id>`) next, and the mount's full record only as a `Room.Chars.Update`. From the user's live
capture `captures/live/all-2026-10-14-230826.log` (lines 1903-1905):

    23:19:05.012 Room.Chars.Add {"id":9.0}
    23:19:05.251 Room.Chars.Add {"desc":"Grekko the Dúnadan, ... is here riding a trained horse.","driving":9.0,"id":10.0,"name":"Grekko",...}
    23:19:05.334 Room.Chars.Update {"desc":"A trained horse is standing here, ridden by Grekko.","id":9.0,"name":"trained horse","type":"npc",...}

The same bare Add came for every mount ridden in that session: the dales-pony (line 2224), the pack horse and the
citizen mercenary's horse (5690, 5693).

1. `RoomChars.apply_add()` (`src/runtime/session/room_chars.gd:336-349`) emits `occupant_added` for the nameless record.
2. `RoomOccupants.add_occupant()` -> `RoomOccupantsBodies.build_view()` (`src/runtime/world/room_occupants_bodies.gd:11-19`)
   dresses it at once: `dressed()` -> `appearance_for()` -> `catalogue.resolve("")` matches no archetype and returns
   `townsfolk("")` (`src/runtime/data/creature_catalogue.gd:190-197`): a humanoid townsfolk body. (Where the model is new and
   the body waits, `entry["model"]` is still the townsfolk model chosen from the empty record.)
3. The Update then brings `name` and the code deliberately keeps the body on a rename
   (`src/runtime/world/room_occupants_bodies.gd:189-193`: "The body is left alone on a rename. MUME relabels the same creature
   as its state changes -- a magpie becomes an angry magpie"), so only the plate changes to "Trained horse".
4. The rider (Grekko, `driving: 9`) is paired by `RoomChars.mount_pairs()` and seated with `BodySaddle.set_mounted()`
   (`src/runtime/bodies/body_saddle.gd:13`); `find_saddle()` (`body_saddle.gd:85`) looks for Torso/Back/Body/Chest/Spine/Hips
   and finds the townsfolk's spine, so the rider sits on a standing man: "a man riding another man".

The 23:20:53 "picks up a trained horse's reins" moment itself had a properly named Add for the horse (id 8, line
2503); the man-on-man figure is the 23:19:05 arrival (Grekko riding in from the south) or another bare-id arrival.

## Proposed fix

- Do not choose a body from a record without a name: in `build_view()` / `give_bodies()`, an occupant whose `name`
  (and `desc`) is empty is kept unbodied (plate empty, waiting in `_unbodied` with no `model`), and its body is
  chosen when the Update brings the name. Alternatively `apply_add()` may hold back `occupant_added` for an id-only
  record until an Update fills it (treating that Update as the arrival, as the "never saw arrive" branch at
  `room_chars.gd:356-363` already does).
- Belt and braces: in `update_occupant()`, re-dress on a rename when the old name was empty (a first name is not a
  relabel), keeping the "magpie -> angry magpie" rule for real renames.
- Optionally, a figure that is someone's mount (`rider_of(id) >= 0`) and resolves to the townsfolk is suspect; log it
  to the unresolved list rather than drawing a person under a rider.

## Acceptance

- Replaying the three packages above: the occupant 9 ends with the horse archetype's model, Grekko seated on it.
- Same for the dales-pony (pony archetype) and the pack horse sequences of the same capture.
- A real rename (magpie -> angry magpie) still keeps the body.

## Validation

- A mapless smoke feeding RoomChars the bare Add, rider Add and mount Update; assert the mount view's model path is
  the horse's and the rider is mounted on it. Red on main, green with the fix.
- `tools/quick_gate.sh <new_smoke> rider_combat_smoke` (and the existing occupants smoke(s)).
- Live: a rider arriving on a horse (user).

## Decisions and evidence

- Closed 2026-10-25 by test: occupant_bodies_smoke (the capture's mounts replayed: the trained horse and dales-pony are built as their own kind, plate and rider seat right, a real rename keeps the body), fast tier passed on 9bbb62649.

- Investigation 2026-10-14 (branch records/lamps-horse-info), from the user's live capture and play.log; no Godot run.

## Handoff / resume

Updated: 2026-10-15 (night-occupants, branch night/occupants)
Implemented: a figure whose record has no name gets no body until a name comes (`src/runtime/world/room_occupants_bodies.gd`
`build_view()`: `nameless` skips the dressing; `give_bodies()` keeps such an entry waiting up to
`NAMELESS_WAIT_SECONDS` = 3 s). One still nameless after that is given the catalogue's body and marked
`bodied_nameless`; `update_occupant()` dresses it again on its first name (a first name is not a rename). Real
renames (magpie -> angry magpie) still keep the body.
Validation: new `tests/occupant_bodies_smoke.gd` replays the capture's 23:19:05 (trained horse under Grekko) and
23:19:52 (dales-pony under Twopies) sequences with the capture's timing. Red on main (both mounts built as
Townsfolk_Innkeeper_Male_Meshy), green with the fix (Horse_White, Donkey; riders seated), rename check green.
Status then: needs-verification. Look live: a rider arriving on a horse or pony (Fornost, the Road to Fornost); the mount
should be a horse/pony from its first frame, the rider in its saddle.
Unverified: the 3 s fallback path (a record never named) is covered by code only.
Proposed changelog: FIX.185 a mount that comes in under its rider is drawn as its own kind, not a man.
