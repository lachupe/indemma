---
id: "FEAT.369"
kind: "feature"
status: "open"
priority: "P2"
area: "gameplay/input"
renamed_from: []
owner: "unassigned"
stage: "shots"
stage_note: "landed on main: ba9b806fa (2026-11-28) names it; nothing reopened it (ticket cleanup 2026-12-01)"
---

# FEAT.369 — Client language 4: read-only game data ($gmcp.*, $map.door.* by Discovery setting) and #door

Area: gameplay/input
Depends on: FEAT.366
Owner: unassigned

## Goal and scope

Spec: [docs/tasks/client-language/spec.md](../../client-language/spec.md), "Variables" and the Doors row.

- `$gmcp.<Package>.<field>`: read-only scalars from MUME GMCP and MMapper packages as the client holds them
  (`char_vitals.gd`, `group_state.gd`, `Map.Position`, ...).
- No short names: what the game sends lives under `$gmcp.`, the client's local map under `$map.`, and no read-only
  value takes a free name (the user, 2026-11-28). Examples: `$gmcp.Char.Vitals.hp`, `$gmcp.Room.Info.name`.
- `$map.door.<dir>`: the door's name in that direction from the map, secret doors included, else `exit`, by
  Discovery mode and a new setting (off: the map's name; on with hints: found doors only; on without: `exit`). The
  user, 2026-11-27: "read only access to the database of the game ... depending of the discovery mode ...
  configurable, with hints or not, with command working or not". Replaces the hidden-door rule
  (`door_state.gd:32-34`, `docs/current/session-and-protocol.md` "Place actions and doors"), changed in this ticket.
- `#door [DIR] COMMAND`: COMMAND with the door word and the direction appended (`#door west cast quick 'break door'`
  sends `cast quick 'break door' thornyshrubs west`, else `... exit west`); no DIR: `$door`. Shipped door keys and
  the door row's buttons use it.

## Acceptance

- A player `#var` cannot overwrite a read-only name; an unknown one reads empty with a notice.
- Each of the three Discovery settings gives its word for a named, a secret and a doorless direction.
- `#door west ...` sends the right line in a room with a named, a secret and no door west.

## Validation

Command engine smoke with fixed GMCP and map facts; a door smoke; `tools/quick_gate.sh`.

## Decisions and evidence

The Discovery setting replaces the old MUME-naming rule: the user, 2026-11-27.

The user, 2026-11-28: "The read only values should all be under the $gmcp. Dont take "free" names". So there are no
`$hp`/`$mana`/`$room`... short names. Corrected the same day (the user via the coordinator): the map's door lookup is
`$map.door.<dir>`, not `$gmcp.Map.door.<dir>`: values that come from GMCP (hp, mana, room info...) live under
`$gmcp.`; the map is the client's local knowledge and has its own `$map.` root. The names that exist today (`$door`,
`$target`, `$follower`, `$me`, the click variables) stay as they are. Recorded in ADR 0162.

## Handoff / resume

Updated: 2026-11-28 (built on feat/gmcp-door)
Commit: see the branch head (feat/gmcp-door)
Implemented:
- `$gmcp.<Package>.<field>`: `GmcpValues` (src/runtime/session/gmcp_values.gd) keeps every package's last payload,
  Char.Vitals and Char.StatusVars read from CharVitals' merged dictionaries; scalars only, lists by index, dashed
  fields in braces. Forgotten with the session's readers.
- `$map.door.<dir>`: `MapDoorWord` (src/runtime/app/map_door_word.gd) by Discovery mode and the new Discovery option
  "Door names in commands" (`door_names`: found, never; in Settings › Discovery and the create-profile dialog).
  `SessionController.door_word()` puts a name typed or printed this session over it.
- `CommandEngine`: read-only roots `gmcp` and `map` (dotted names parsed, `#var`/`set_var` refuse them, unknown ones
  read empty with a notice and do not stop the line).
- `#door [DIR] COMMAND` (`CommandRunner.door()`, pure `door_line()`); no DIR: the door clicked, else `$door`, else the
  door row's current door, else "There is no door here.".
- Moved onto #door: the shipped Ctrl+keypad and Ctrl+Shift+keypad keys (keypad 5 `#door open`/`#door close`), the
  door aliases `oe ce le ue pe` (`#door $1 open`), the doors pack's keys and `pd`/`bb`, the door row's buttons
  (`#door DIR VERB`, run through the command runner; Call and Say open stay plain).
- The old hidden-door rule removed: `InputController.nameable_doors()` gone; the door row's facts, the order row's
  door word and Tab completion read `MapDoorWord`.
- ADR 0162; docs/current/hud-and-input.md, session-and-protocol.md ("Place actions and doors"), player-guide.md, the
  spec's Variables.
Validation: tests/map_doors_smoke.gd (new), tests/command_engine_smoke.gd (read-only data), client_bindings_smoke,
scripts_compile_smoke, door_row, place_actions, refused_events, discovery_options smokes; quick_gate and
handover_check (see the hand-over report).
Next action: coordinator lands (client only, no bake).
Blockers / unverified: not tried live against MUME.
