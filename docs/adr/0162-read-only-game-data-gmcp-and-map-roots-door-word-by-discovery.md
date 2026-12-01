# 0162 — Read-only game data lives under `$gmcp.` (what the game sends) and `$map.` (the local map); a door's word follows a Discovery setting
Status: accepted; for `#door` (decision 4) superseded by 0164 (the `$gmcp.`/`$map.` roots and the Discovery setting stay)
Date: 2026-11-28   Decided by: the user (via the coordinator)
Tags: input, ui, doors, discovery, protocol   Tickets: FEAT.369

## The user's words
> read only access to the database of the game ... depending of the discovery mode ... configurable, with hints or not, with command working or not

(2026-11-27, on the map's doors in commands.)

> The read only values should all be under the $gmcp. Dont take "free" names

(2026-11-28.) The same day, through the coordinator: the map's door lookup is `$map.door.<dir>`, not
`$gmcp.Map.door.<dir>`: values that come from GMCP (hp, mana, room info...) live under `$gmcp.`; the map is the
client's local knowledge and has its own `$map.` root. Still no free short names such as `$hp` or `$room`.

## Context
The client language (docs/tasks/client-language/spec.md) planned `$gmcp.*`, `$map.door.<dir>` and a few short names
(`$hp`, `$mana`, `$room`, ...). Until FEAT.369 a hidden door's name was never taken from the map (`door_state.gd`, the
July 2006 MUME news read strictly): the door row, the keys and Tab completion named a door only where the map did not
mark it hidden, the player typed it, or MUME printed it.

## Decision
1. Read-only values have two roots and nothing else: `$gmcp.<Package>.<field>` for what the game sends (MUME's GMCP and
   MMapper's packages, as the client holds them: `$gmcp.Char.Vitals.hp`, `$gmcp.Room.Info.name`,
   `$gmcp.MMapper.Map.Position.area`), and `$map.` for the client's local map (`$map.door.<dir>`). No free short names.
   The names that exist today (`$door`, `$target`, `$follower`, `$me`, the click variables) stay as they are.
2. Neither root is written by `#var`; an unknown name under them reads empty with a notice.
3. A door's word in a command (`$map.door.<dir>`, `#door`, the door row, the keys) follows Discovery mode and a new
   setting, Settings › Discovery › "Door names in commands": Discovery off, the map's name, secret doors included;
   on with *Found doors (hints)*, the name only for doors found; on with *Never: exit (no hints)*, `exit` always. A
   way with no door, or no name known, is `exit`. A name the player typed or MUME printed this session wins.
4. `#door [DIR] COMMAND` sends COMMAND with that word and DIR appended; the shipped door keys, door aliases, the doors
   pack and the door row's buttons run it.

## Why
The user wants the map's knowledge usable in commands, with the player choosing how much the client tells (hints or
not), and the read-only names kept apart from the player's own variables so none is taken from him.

## Consequences
- Replaces the rule "a hidden door's name is never taken from the map" (`door_state.gd`, `InputController.nameable_doors()`,
  removed; docs/current/session-and-protocol.md, "Place actions and doors"). One function, `MapDoorWord`, decides.
- The spec's short names (`$hp`, `$mana`, `$moves`, `$room`, `$area`, `$position`, `$leader`) are dropped.
- Code: `GmcpValues` (src/runtime/session/gmcp_values.gd), `MapDoorWord` (src/runtime/app/map_door_word.gd),
  `CommandEngine.read_only()`, `CommandRunner.door()`; `DiscoveryOptions.DOOR_NAMES`.

## Sources
FEAT.369; docs/tasks/client-language/spec.md ("Variables", the Doors row); tests/map_doors_smoke.gd,
tests/command_engine_smoke.gd.
