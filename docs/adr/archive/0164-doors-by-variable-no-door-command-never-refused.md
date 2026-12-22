# 0164 — Door lines are plain lines over `$map.door` and `$door`; no `#door` command, and a door line is never refused
Status: superseded by 0481
Date: 2026-11-28   Decided by: the user (via the coordinator)
Tags: input, doors, discovery   Tickets: FEAT.400

## The user's words
> We do have $map.door.west or so variable, right? So we could just bind key to cast 'break door' $map.door.$dir or something?

> maction which is the same as #door command is probably used for only one thing - setting door variable via action or so?

> I actually implemented something that is already in $map.door. Just out of habit. So #door may be removed. I do not see any use for it.

> This one IS needed. To set door to the secret from the database. And then have keys like F5 work on the set exit.

(2026-11-28, the pick key: a key per direction that sets `$door` from the map, as his powwow Shift+keypad did.)

> This should never happen. The bind might be prespammed before the direction in game is processed and position changes.

(2026-11-28, on the client refusing a door line with "There is no door here.")

## Context
ADR 0162 (FEAT.369) added `#door [DIR] COMMAND`, which appended the door's word and the direction, and moved the
shipped door keys, aliases, the doors pack and the door row's buttons onto it. In the user's powwow files MMapper's
`maction`/`_local` only printed the map's door word, an action put it into `$door`, and every door alias used `$door`.
`$map.door.<dir>` already gives that word, so `#door` was a second way to do the same thing. FEAT.366 had a bound line
naming an empty `$door` say "There is no door here." and send nothing.

## Decision
1. There is no `#door` command. Door keys, aliases, pack lines and the door row's buttons are plain lines over the
   variables: `open $map.door.north north`, `cast quick 'break door' ${map.door.$1} $1`, `bash $door`.
2. A name in braces may hold variables, filled first: `${map.door.$1}`, `${map.door.${way}}`.
3. Bare `$map.door` (no direction) is the word alone of the body's room's first secret door the Discovery setting
   offers, else `exit`; it adds no direction. `$map.door.<dir>` stays as ADR 0162 has it.
4. A pick key per direction sets `$door` to `$map.door.DIR DIR` (the map's word, secret doors included as the Discovery
   setting allows, else `exit`). Keys and aliases that act on the set door use `$door` (the doors pack's Alt+F5-F8,
   Ctrl+F5/F6, Alt+F11, keypad +/-, `bb`, `pd`); the pack's actions may still set it from MUME's lines.
5. Until the player sets one, `$door` reads as bare `$map.door`. The client never refuses a door line: it goes to
   MUME, with `exit` where no door is known.

## Why
One system, not two (principle 1): the variables already carry the door's word. A key may be pressed before MUME has
processed the step before it, so a local refusal judges a room the player is leaving.

## Consequences
- Supersedes ADR 0162's decision 4 (`#door`); its roots, `MapDoorWord` and the Discovery setting stay. Drops
  FEAT.366's "There is no door here." for a bound line naming an empty `$door`.
- The pick keys are Ctrl+Alt+keypad DIR: the shipped core has Shift+keypad for `escape DIR`, Alt+keypad for the ghost,
  Ctrl and Ctrl+Shift for open and close.
- Code: `CommandEngine.substitute()`/`variable_at()` (nested names, `$door`'s fallback), `CommandRunner.read_only_value()`,
  `SessionController.secret_door_word()`, `MapDoorWord.first_secret_way()`; `CommandRunner.door()` removed.

## Sources
FEAT.400; ADR 0162; data/profiles/default/{bindings,aliases}.txt, data/profiles/include/doors.txt; tests/map_doors_smoke.gd,
tests/command_engine_smoke.gd.
