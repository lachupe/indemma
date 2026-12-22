---
id: "FIX.187"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.187"
owner: "unassigned"
closed: "2026-10-25"
---

# FIX.187 — A killed mob's corpse vanishes about 2.4 s after death until the room is re-entered (badger, Road to Fornost 116640)
## Goal and scope

The user (TODO list, 2026-10-14): "corpse disappeared, when badger died, need to be fixed, leaving the room
reentering fixed the issue."

On Road to Fornost 116640 (server 7571137, grid 218,-30) the player killed a badger at 23:27:22
(`captures/live/all-2026-10-14-230826.log` lines ~4340-4420). The badger's figure lay down and was gone shortly
after; no corpse was drawn until the player went west and came back (23:27:45), when MUME's room display listed
"The corpse of a badger is lying here." The later "In the corpse of a badger (here): Nothing." was the collector's
`examine corpse` (play.log 23:27:46), not the user.

Sequence: `Room.Chars.Update` position stunned (23:27:18), `Room.Chars.Set []` (23:27:22.526), then the death
text and `MMapper.Combat.Event {kind:"death"}` (.539/.542). No `MMapper.Room.Contents` came after the kill.

## Cause

The Set-before-death order is handled. The empty Set is a restatement (`src/runtime/session/room_chars.gd:216-228`,
`apply_restated()` :272-306 -> `apply_remove` :390-397), the stunned badger becomes an unrouted "out" walker
(`src/runtime/world/room_occupants_departure.gd:9-46`, `:186-203`, `LATE_HINT_SECONDS` 0.4 s), and `die_leaving()`
(`room_occupants_departure.gd:93-119`, via `CombatStates.on_death` `src/runtime/world/combat_states.gd:330-375` and
`dying_departure()` `src/runtime/world/room_occupants.gd:1564`) pins the death on it, calls `note_corpse` and starts the
linger.

The gap is the corpse's lifetime between the death and the next room listing:

1. The fallen figure stays `DEAD_LINGER_SECONDS = 1.8` (`room_occupants.gd:301`) and then fades over
   `UNSEEN_FADE_SECONDS = 0.6` (`room_occupants.gd:151`; `room_occupants_departure.gd:50-87`).
2. A corpse is drawn only from `MMapper.Room.Contents` (`src/runtime/features/container_view.gd:194-196`, `refresh()` :239+,
   `corpse_spot()` :341-357); `note_corpse()` (`room_occupants.gd:871-885`) only records a place.
3. MUME prints no room listing after a kill, so no Contents arrives: the body is gone about 2.4 s after death and
   comes back only with the next room display. Same in other captures (rooster 01:14:32 -> Contents 01:14:42; tiny
   spider 01:30:38 -> 01:30:57), so this is systematic.
4. Side effect: leaving the room calls `forget_corpses()` (`src/runtime/app/navigator.gd:310`, `room_occupants.gd:900-905`),
   so on return the corpse is drawn at a loot place, not where it fell.

## Proposed fix

Keep the fallen figure (or a corpse stand-in at the recorded `_corpses` place) until the next Room.Contents for this
room replaces it or the body leaves the room, instead of the fixed 1.8 s timer; or let ContainerView draw `_corpses`
entries itself until a listing takes over. Consider keeping the fall place per room across a short absence.

## Acceptance

- After a kill the corpse stays drawn where the figure fell with no further MUME output, and is not drawn twice when
  the next Contents lists it.
- Re-entering the room shows the corpse once.
- A figure that died and whose corpse is taken (got/decayed, next listing without it) disappears.

## Validation

- Extend `tests/containers_smoke.gd` `fallen_checks()` (FIX.138's): a death with no Contents afterwards keeps a
  corpse drawn past 3 s; then a Contents listing it gives one corpse at the same place. Red on main, green with the
  fix. `tools/quick_gate.sh containers_smoke --map=/home/db/mume/adra.xml`.
- Live (user): kill a mob and stay in the room.

## Decisions and evidence

- Investigation 2026-10-14 (records/user-todo-1014), from the capture and code; no Godot run.
- Related: FIX.138 (corpse lies where the figure fell; needs-verification; this is its uncovered case: no listing
  after the kill), FIX.28 (death on a figure just removed).

Closed 2026-10-25 by test: containers_smoke kill_unlisted_checks()/fallen_checks() and combat_smoke (a killed figure lies where it fell until MUME lists the room; the listing draws its corpse once at that place; re-entry keeps the place), map tier passed on 6daf329da.

## Handoff / resume

Updated: 2026-10-15 (night-occupants, branch night/occupants)
Implemented: a dead figure out of Room.Chars lies where it fell until MUME next lists the room's objects, instead of
the fixed 1.8 s. `RoomOccupantsDeparture.lie_fallen()` / `linger_over()` / `listing_came()`
(`src/runtime/world/room_occupants_departure.gd`): the DEAD_LINGER_SECONDS timer only ends the figure if a listing came since
the fall; `RoomOccupants.contents_listed()` (called by `ContainerView._on_contents()` for a listing of the body's
room, `src/runtime/features/container_view.gd`) ends those whose moment is over, so the listing's corpse takes the place.
`RoomOccupants.rebuild()` (a whole Set: a new room or a `look`) now fades the fallen itself, since no timer does.
Re-entry: `forget_corpses()` keeps the fall places of the last `CORPSE_ROOMS_KEPT` = 8 rooms, so a corpse listed on
return lies where it fell, not at a loot place.
Validation: `tests/containers_smoke.gd` new `kill_unlisted_checks()` (the capture's badger sequence: stunned Update,
`Set []`, death, no Contents): red on main ("with no listing after the kill, the badger still lies where it fell"),
green now; the listing then draws one corpse at the fall place and the figure gives way; a round trip keeps the place.
`tests/combat_smoke.gd` and `tests/rooster_death_smoke.gd` asserted the old 1.8 s disappearance; they now send the
listing (`contents_listed()`) before expecting the figure to go (combat_smoke also checks it lies on without one).
All three green.
Status then: needs-verification. Look live: kill a mob and stay in the room (e.g. Road to Fornost 116640); its body
should lie until a `look`, then the corpse lies in the same place; step out and back.
Unverified: the dead figure's nameplate stays over it while it lies (as during the old 1.8 s).
Proposed changelog: FIX.187 a killed mob's corpse stays where it fell until MUME lists it, and again after re-entry.
