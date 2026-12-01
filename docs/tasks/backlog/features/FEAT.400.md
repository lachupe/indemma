---
id: "FEAT.400"
kind: "feature"
status: "open"
priority: "P2"
area: "gameplay/input"
renamed_from: []
owner: "unassigned"
stage: "shots"
stage_note: "landed on main: f3aa5c61f (2026-11-28) names it; nothing reopened it (ticket cleanup 2026-12-01)"
---

# FEAT.400 — Doors by variable: retire #door; pick a door into $door from $map.door.<dir>
## Goal and scope

Follow-up of FEAT.369 (landed 826bf99d1, ADR 0162), from the user, 2026-11-28: "We do have $map.door.west or so
variable, right? So we could just bind key to cast 'break door' $map.door.$dir or something?" and "maction which is
the same as #door command is probably used for only one thing - setting door variable via action or so?"

The user's powwow config confirms it. MMapper's `maction local DIR --[door:` (binds.pow, Shift+keypad) and later
`_local --[door: $$DOOR_W$$` (pow/mmapper) only printed the map's door word. The action `--[door:&1 &2` then put it
into the current door (`setcurrentdoor`, secrets.pow), and every door alias used `$door` (doors.pow: bb, pd, td, dir, do).

So `#door` is a second way to do what `$map.door.<dir>` plus `$door` already do (principle 1: never two systems side by side).

- Delete `#door`, its help entry and its tests.
- Pick a door by direction into `$door` (the user, 2026-11-28: "This one IS needed. To set door to the secret from the
  database. And then have keys like F5 work on the set exit."): a key per direction runs `#var door=$map.door.DIR DIR`
  (the powwow keys were Shift+keypad). Shift+keypad is the shipped core's `escape DIR`, so the pick keys are
  Ctrl+Alt+keypad DIR (Alt alone is the ghost, Ctrl and Ctrl+Shift open and close).
- Nested names inside braces: `${map.door.$1}` and `${map.door.$dir}` expand the inner variable first, so an alias or
  key with a direction argument works.
- Bare `$map.door`, with no direction, is the word alone of the room's first secret door (as the Discovery setting
  offers it), else `exit`; it adds no direction. `$map.door.<dir>` stays as FEAT.369 made it.
- Everything that used `#door` goes back to plain lines over the variables: the shipped door keys (`open
  $map.door.north north`, keypad 5 `open $door`), the door aliases `oe ce le ue pe` (`open ${map.door.$1} $1`), the
  doors pack (pd, bb, keypad +/-, Alt+F5-F8, Alt+F11, Ctrl+F5/F6 over `$door`), and the door row buttons (`open $door
  $dir` filled by the row itself: its current door). The doors pack's actions may still set `$door` from MUME's lines.
- The client never refuses a door line (the user, 2026-11-28: "This should never happen. The bind might be prespammed
  before the direction in game is processed and position changes."). Every local "There is no door here." goes; an
  unset `$door` reads as bare `$map.door`, so the lines over it never stop.

## Acceptance

- No `#door` command remains; no shipped rule runs it (tests/map_doors_smoke.gd).
- Ctrl+Alt+keypad west sets `$door` to `thornyshrubs west` in a room with that door, and `bb` then sends `bash thornyshrubs west`.
- `cast quick 'break door' ${map.door.$1} $1` with `$1=w` sends the word of each of the three Discovery settings
  that FEAT.369's table gives.
- Before a pick, keypad 5 sends `open <secret door's word>`, else `open exit`; no door line is refused.
- The door row buttons send the same lines as before FEAT.369 for a named, a secret and no door.

## Validation

command_engine_smoke (nested braces), the door smokes, client_bindings_smoke, scripts_compile_smoke, quick_gate. No bake.

## Decisions and evidence

- The user, 2026-11-28: "We do have $map.door.west or so variable, right? So we could just bind key to cast 'break
  door' $map.door.$dir or something?"; "I actually implemented something that is already in $map.door. Just out of
  habit. So #door may be removed. I do not see any use for it."; the pick key "IS needed"; and on refusals, "This
  should never happen." ADR 0164 supersedes ADR 0162's `#door` part (and FEAT.366's empty-`$door` refusal); the
  `$gmcp.`/`$map.` roots and the Discovery setting stay.
- Worker's calls: the pick keys are Ctrl+Alt+keypad, not Shift+keypad (taken by escape); `$door` falls back to
  `$map.door` inside CommandEngine.value_of() (the simplest of the coordinator's options: no shipped line changes for it);
  `${map.door.$1}` with no `$1` reads as bare `$map.door`, so `oe` alone opens the secret door or `exit`.

## Handoff / resume

Updated: 2026-11-28 (Europe/Berlin)
Commit: the branch head of feat/door-by-variable (the commit holding this note)
Implemented: #door, CommandRunner.door()/door_line()/door_target(), CommandEngine.send_text() and every "There is no door
here." gone; nested names in braces; bare `$map.door`; `$door` falls back to it; Ctrl+Alt+keypad picks; shipped keys,
aliases, the doors pack and the door row on plain lines; ADR 0164 (0162's #door marked superseded).
Validation: command_engine, map_doors, door_row, place_actions, refused_events, client_bindings, scripts_compile smokes
pass. quick_gate fails only on selection_target_smoke's rules-migration check ("a profile migrated before gets only the
new pass"), which fails the same on the code before this branch (checked); its door checks pass. doors_smoke's lid
checks fail the same before this branch too (not in the gate's set).
Next action: the coordinator lands it (with a fix or removal of the stale migration check, a separate ticket).
Blockers / unverified: the pick keys are Ctrl+Alt+keypad, not the user's Shift+keypad (escape there); not tried live.
