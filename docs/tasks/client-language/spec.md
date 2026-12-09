# Client language: everything is a binding to a command (the user, 2026-11-27)

Extended on 2026-12-09 by [design-1209.md](design-1209.md) (ADR 0302): the language's additions, the line engine, the config
layers on disk, setup, slots, the manual. Where the two differ on layers and files, that page holds.

The user, 2026-11-27: "I was quite unhappy with our built-in client diverging from what I thought we originally
planned. ... I would like simple client, but with basic features covered well: aliases, actions / gags, bindings.
This has to be linked to internal engines available state and features." And: "route all UI communication over the
built in language and expose interface in the language ... Point being - everything may be a binding and a command."

This effort restores and finishes the design of 9.7 (the user, 2026-10-15: "`#` client commands for everything").
9.7's implementation kept the key table (`KeyMap`) as the store and dispatcher and laid the bindings into it as
layers; `#do ACTION` and ids like `door.open.west` came from that. The user did not want them ("Why do we need
this? I assumed we will have a variable door, which we can then use in things like `#bind play F5 open $door`").
Two systems side by side break principle 1 (AGENTS.md).

References read for this design: powwow 1.2.23's manual and the user's own powwow files (`~/mume/powwow/pow/`:
`binds.pow` binds `F5={open ${door}}`; `doors.pow` sets variables from actions), and WebCockpit
(github.com/Khazdul/webcockpit, `spec.md` §3: tt++ profile language, keys are "macros" that run a command, no
named-action layer; GMCP feeds panes, Lua sees `gmcp.Char.Vitals.hp`).

## The rules

1. **Every input is a binding to a command.** Keys, mouse clicks (`Left on mob`, `Double Left on item`), menu
   entries, action-bar cells, quick-panel entries and `#button`s all run a command line. The bindings live only in
   the bind files (shipped defaults, Core, Character). There is no named-action table, no `#do`, no presets as
   code; a preset is a shipped bind file.
2. **A word without `#` only sends to MUME. A `#` command is the client's** and may send and also drive the
   interface. `examine $mob` sends; `#examine $mob` sends the same and opens the popup with the reply.
3. **Built-in `#` commands exist only where client code is needed.** Grouped, each group one help page.
   Everything else is a plain game command, an alias or an action.
4. **Continuous and text-editing input stays native:** camera drag, orbit, pan, wheel zoom, Space held with a click
   (escape that way; it suppresses the tap's `flee`), Tab completing in the command line, Alt released ending a
   ghost step, editing keys inside text fields. They are listed read-only in the keys window.
5. **A menu entry or a cell shows the key whose binding is exactly its command** (compared after trimming and
   whitespace normalising, before alias expansion; a key bound to an alias shows on no menu entry, by design).
6. **The rules the key table enforced survive as `#bind` refusals or resolver rules:** one chord per context per
   file, a later file wins and `#bind` says whom it took the chord from; no Camera or Windows command on an F key;
   no key that types a character while typing (`TAKEN_WHILE_TYPING`); a `global:` context read ahead of text
   fields; keypad bindings read ahead of the GUI by physical position (they work while typing and with a menu
   open); no key repeat; developer commands refuse while the developer switch is off; bindings re-read when MMapper
   names another character.
7. **The action guard moves to the outgoing line.** Today flee, escape, attack and bash keys ask the action model
   first (`InputController.may()` → `ActionModel.press()`, rules in `data/ui/action_rules.json`). After: a command
   from a binding, a cell or a button is classed by its first word into those rule ids and asked the same way;
   typed lines stay unguarded, as today.

## Where things live (decided by Fable, 2026-11-27)

- One registry of built-in commands: `CommandRunner.add(name, about, handler)` gains group and label; menus, help
  and key hints are written from it plus the bindings. `KeyMap` is deleted; chord parsing moves to `InputBindings`.
- Shipped bind files: `data/profiles/default/bindings.txt` and `data/profiles/presets/<name>.txt` (exported),
  replacing `InputBindings.DEFAULTS`, `KeyMap.DEFAULTS` and `KeyMap.PRESETS`. Layers, lowest first: shipped default
  < chosen preset < Core < Character.
- Migration: one pass at load rewrites `#do X`, `#close`, `#keys` and `#examine_dialog` in the user's files, keeps a
  `.bak`, and marks itself done. `KeyMigration` (old JSON) is deleted.

## Built-in commands (target set)

| Group | Commands |
|---|---|
| Things | `#select X` (what cards and dialogs show), `#target X\|next\|prev\|ally\|clear` (whom fight commands hit), `#examine X` (a figure opens the details dialog, a thing is examined as typed; replaces `#examine_dialog`), `#take X`, `#card [X]` |
| Moving | `#walk forward\|back\|left\|right` (letters follow the camera in first and third person), `#ghost DIR`, `#goto ROOM` (view only, was `mgoto`) |
| Doors | No command (FEAT.400, ADR 0164): plain lines over `$map.door.<dir>`, bare `$map.door` and `$door` (`cast quick 'break door' ${map.door.$1} $1`) |
| Camera | `#view next\|prev\|first\|third\|high`, `#turn left\|right`, `#zoom in\|out` |
| Windows | `#window map\|inventory\|sheet\|skills\|keys\|settings\|transcript` (toggle; `#keys` becomes `#window keys`), `#dismiss` (was `#close`), `#leave`, `#back`, `#menu` |
| Slots | `#slot N` with no arguments presses cell N (shipped F1–F12 and 1–4 bind it, so a key follows what is on the cell); `#slot N SKILL` or `#slot N NAME=COMMAND` puts something on it (decided by Fable, 2026-11-27; the user may overturn) |
| Text | `#print`, `#show ZONE TEXT`, `#prompt`, `#send` |
| Rules | `#alias`, `#action`, `#gag`, `#bind`, `#var`, `#button`, `#slot`, `#quick`, their `#un…`, `#import`, `#export`, `#reload`, `#rules`, `#help` |
| Project | `#createticket TEXT` (was `mrequest`: a bug or a request for the selected or viewed rooms, triaged later) |

Dropped as built-ins (plain bindings, aliases or actions instead): move by compass (`#bind Keypad 8=north`),
`flee`, `escape DIR`, mood (the game's own command), followers' orders (`order $follower assist`), group calls (an
alias to say one, an `#action` to show a heard one in the banner zone), `#do`, the table's `slot.N` rows.

A bare direction from a binding and `#walk` both go through `Navigator.move_key()` (free travel, ghost, offline),
as a typed one does; `#walk` only adds the camera-relative turn. The bare words `offline-step` and `offline-door`
stay as they are.

The geometry editor is retired as a typed and pointer tool only: `src/runtime/editor/` also holds the prop editor
(`OverlayEditor`), and `src/runtime/features/edit/` (`GeometryOps`, `OverlayRelayout`) is the shell
route for map edits (`tools/geo_tool.gd`) and is used by play code (`GeometryEditor.place_of`) and contract tests.
Only the typed entry, its pointer editing, panel and help go (FEAT.364). The prop editor (`OverlayEditor`) is
kept and split out of the geometry editor first (the user, 2026-11-27: "Split it out and keep for now"), in FEAT.371.

## Selection and target

Today they are one field (`TargetState.selected`; `Left on mob` is `#var target=$mob`, which picks the card and the
aim together), so the split needs new state, not only a rebind. Two things. Selection is what the interface shows (card, Details, highlight). Target is whom fight commands hit
(`$target`, Tab cycles). Shipped bindings: `Left on mob=#select $mob`, `Double Left on mob=#target $mob`,
`Right on mob=#examine $mob`, `Left on item=#select $item`, `Double Left on item=#take $item`, `Tab=#target next`.
Double click means "act on it".

## Variables

- The player's own: `#var`. `$door` and `$target` become the player's (set by bindings and commands); today both
  are game variables filled by the client (`CommandRunner.game_var()`).
- Click variables: `$mob`, `$player`, `$item`, `$room`, `$door` (a click on a door sets it; today never set).
  Precedence: the click's value, then the player's `#var`.
- A door line is never refused (FEAT.400, ADR 0164): an unset `$door` reads as bare `$map.door`, else `exit`.
- Read-only game data, never written by the player:
  - `$gmcp.<Package>.<field>`: anything MUME's GMCP or MMapper's packages carry (`$gmcp.Char.Vitals.hp`,
    `$gmcp.MMapper.Map.Position.area`). Scalars only at first. What the game sends lives under `$gmcp.`, the local
    map under `$map.`; no read-only value takes a free name (the user, 2026-11-28; ADR 0162).
  - The map's doors: `$map.door.<dir>` → the door's name, secret doors included, else `exit`. Gated by Discovery
    mode with a setting: Discovery off → the map's name; on with hints → the name only for doors found; on without
    hints → `exit` always. (The user, 2026-11-27: "read only access to the database of the game ... depending of the
    discovery mode ... configurable, with hints or not, with command working or not".) This replaces the earlier
    rule in `door_state.gd` that a hidden door's name comes only from MUME or the player's typing.
  - No short names (`$hp`, `$room`, ...): dropped by the user, 2026-11-28. `$follower` and `$me` stay as they are.

## Actions, gags and output zones

`#action [>label] PATTERN={COMMANDS}` in powwow syntax (`$1`..`$9` captures, `&1` words, `^` anchor), with labels to
switch on and off. `#gag PATTERN` is shorthand for an action that keeps the line out of the Log; the Transcript
always keeps every line. An action can route a line with `#show ZONE`: `log`, `comms`, `combat`, `group`, `info`,
`notice` (beside the player frame), `banner` (over the fight band), `status`, later `bubble` (over the speaker;
not built yet).

## Slots and the quick panel

Slots stay as they are (`#slot N ...`, a cell shows its key when a binding runs the same command); low priority
("might be easier for some than aliases and bindings ... but it quickly loses meaning"). The quick panel becomes
situational actions tied to a room, a mob or an item (`#quick -room ID Pull lever=pull lever`,
`#quick -mob guard Citizenship=say citizenship`), shown while they apply. It replaces the ranked fight offers of
`SmartPanel`/`QuickStrip`.

## Stages (one ticket each; order FEAT.371, 1c, 1a, 1b, then 2-5)

- FEAT.364 (1c): typed geometry-editor commands removed; `#goto`, `#createticket`; bare client words get `#`.
- FEAT.365 (1a): the resolver on the bind files, shipped default and preset files, the built-in registry, `#do` and
  `KeyMap` removed, every `keys.*` consumer moved, the action guard on the outgoing line, migration, and the keys
  window's list rewritten so it writes no `#do` rows.
- FEAT.366 (1b): selection apart from target; `$target` and `$door` the player's; door clicks; one `#examine`.
- FEAT.367 (2): keys and settings windows laid out on the one list (what is left of FIX.458, FIX.469).
- FEAT.368 (3): `#action`, `#gag` as its shorthand, routing to zones.
- FEAT.369 (4): read-only data: `$gmcp.*`, `$map.door.<dir>` with the Discovery setting, `#door` (no short names).
- FEAT.370 (5): place actions in the quick panel.
- FEAT.371: the prop editor split out of the geometry editor and kept (BEFORE FEAT.364; not part of the language).

Review: Fable checked this spec and the ticket drafts against the code on 2026-11-27 (main 398c9f104); its
corrections are folded in above and its calls are marked "decided by Fable, 2026-11-27".
