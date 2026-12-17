# FEAT.365 build plan (UI fixes session, 2026-11-28)

Spec: [spec.md](spec.md). Branch `feat/client-bindings`, worktree `indemma-bindings`. Calls marked "decided while
building" are this session's; the user may overturn them.

## Shape

- `InputBindings` is the one resolver. It keeps the chord parser (`InputBindings.Chord`, moved from `KeyMap`) and
  holds the layers `default` (`data/profiles/default/bindings.txt`) < `preset:<name>`
  (`data/profiles/presets/<name>.txt`) < `core` < `character:<Name>`, each `context|Input -> command`.
  `hud.bindings` replaces `hud.keys`; `KeyMap`, `KeyMigration`, `InputBindings.DEFAULTS` go.
- Answers: `command_for(context, event)`, `pad_command(event)` (play keys by physical position, read ahead of the
  GUI), `global_command(event)`, `hint(command)` / `chords_of(command)` (exact command after trim and whitespace
  normalising, before alias expansion), `entries()` (the keys window's list), `taken()` / `refused()`.
- Refusals at lay-out and at `#bind`: two chords in one file; a Camera or Windows command on an F key;
  `TAKEN_WHILE_TYPING`; a chord taken from another binding is reported (who held it).
- The registry: `CommandRunner.add(name, about, handler, group, label)`; groups Things, Moving, Camera, Windows,
  Text, Rules, Slots, Developer. Help pages and menu hints are written from it plus the bindings. Developer
  commands refuse while the developer switch is off.
- A key, a click and a menu entry run their command through `CommandRunner.run_bound()`: the action guard (rule 7)
  classes each outgoing line by its first word (`flee`, `escape`, `kill`/`hit`, `bash`) and asks
  `ActionModel.press()`, with the target's facts where the line names `$target` (nothing while
  `TargetState.aim_held()`). A bare direction from a binding goes to `Navigator.move_key()`. Typed lines are not
  guarded.
- Space: shipped `Space=flee`, run on release; a left click while Space is held escapes that way (native) and
  suppresses it.

## The table's rows and what they become

| Row(s) | Shipped binding |
|---|---|
| move.* (keypad) | `Keypad 8=north` ... (compass) |
| move.* (letters, with Shift) | `W=#walk forward`, `A=#walk left`, `S=#walk back`, `D=#walk right`, `E=#walk up`, `Q=#walk down` |
| ghost.* | `Alt+Keypad 8=#ghost north` ...; `Alt+W=#ghost forward` ... |
| escape.*, escape, flee | `Shift+Keypad 8=escape north` ...; `Keypad 5=escape`; `Keypad 0=flee` (with Shift, Alt) |
| flee.hold | `Space=flee` (on release) |
| look, score | `Keypad 9=look`, `Keypad Period=score` |
| door.open/close.* | `Ctrl+Keypad 8=open exit north` ..., `Ctrl+Keypad 5=open exit`; `Ctrl+Shift+...=close exit ...` |
| target.next/previous/ally | `Tab=#target next`, `Shift+Tab=#target prev`, `Ctrl+Tab=#target ally` |
| command_line, back | `Enter=#window line`, `Escape=#back` |
| view.*, high/third/first | `V=#view next`, `Shift+V=#view prev`; `#view high|third|first` unbound |
| view.turn_* | `Comma=#turn left`, `Left=#turn left`, `Period=#turn right`, `Right=#turn right` |
| large_map, large_transcript | `M=#window map`, `Ctrl+T=#window transcript` |
| inventory, character_sheet, skills | `I=#window inventory`, `P=#window sheet`; `#window skills` unbound |
| room_grid, loading_details | `#window grid` (unbound); loading_details had no key and no use: gone |
| overlay_editor, mob_panel, collector | Developer: `Ctrl+Shift+E=#window editor`, `Ctrl+Shift+B=#window mobs`; `#window collector` |
| slot.1-12 | `1..4=#slot 1..4`, `F1..F12=#slot 1..12` |
| save | `Shift+F9=#rescue worst` |
| assist, rescue | `#assist`, `#rescue` (unbound; the classic preset binds F4, F9) |
| attack, bash, bash.target | unbound; classic: `F1=kill $target`, `F2=bash`, `F3=bash $target` |
| order.assist/hit/kill/bash/rescue/stand | `Ctrl+F1=order $follower assist`, `Ctrl+F2=order $follower hit $target`, `Ctrl+F3=order $follower kill $target`, `Ctrl+F4=order $follower bash $target`, `Ctrl+F9=order $follower rescue $me`, `Ctrl+F12=order $follower stand` |
| order.rest/sleep/wake/flee, charmie.next | no shipped key; the order bar's buttons stay |
| mood.*, target.friend/kind/label.*, label.target | no shipped key; `#target friend|kind|a|b|c|label` exist |
| smart.*, door.* (door row) | unbound until FEAT.370 / FEAT.369; their cells stay clickable |
| call.*, follow/protect.target | no shipped key; the calls list stays clickable |
| the table's `fixed` rows | native, listed read-only in the keys window |
| InputBindings.DEFAULTS | the same lines in `bindings.txt` (`dialog:Escape=#dismiss` for `#close`) |

`$follower` is the order bar's addressee (decided while building: it is what the bar's own buttons send to).
`$me` is the player's own name.

## Migration

One pass at `load_rules` rewrites the player's files: `#do ID` by the table above, `#close` to `#dismiss`,
`#keys` to `#window keys`; it keeps a `.bak` and writes a marker so it runs once. `#examine_dialog` waits for
FEAT.366.

## Steps (each a commit)

1. Resolver, bind files, registry, built-ins, dispatch in InputController and CommandRunner, migration.
2. Consumers: menus, hints, windows' own keys, fight/order/call/smart/door/target bars, third-person letters.
3. Keys window list. 4. Tests: the contract test (ratchet 0), the acceptance smoke; old key-table smokes deleted
   or moved to the new path. 5. Docs (`docs/current/hud-and-input.md`), quick_gate, hand-over.
