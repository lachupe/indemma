# 0148 — Every input is a binding to a command; there is no key table
Status: superseded by 0481
Date: 2026-11-28   Decided by: the user (2026-11-27; built in FEAT.365)
Tags: ui, input   Tickets: FEAT.365, FEAT.364, FEAT.366, FEAT.367, FEAT.368, FEAT.369, FEAT.370, 9.7

## The user's words
> I was quite unhappy with our built-in client diverging from what I thought we originally planned. ... I would like
> simple client, but with basic features covered well: aliases, actions / gags, bindings. This has to be linked to
> internal engines available state and features.

> route all UI communication over the built in language and expose interface in the language ... Point being -
> everything may be a binding and a command.

> Why do we need this? I assumed we will have a variable door, which we can then use in things like
> `#bind play F5 open $door`

(the last of `#do ACTION` and ids like `door.open.west`; all 2026-11-27, docs/tasks/client-language/spec.md)

## Context
9.7 (the user, 2026-10-15: "`#` client commands for everything") was built with the key table (`KeyMap`) as the store
and dispatcher and the player's bindings laid into it as layers; `#do ACTION` and named actions came from that. Two
systems stood side by side.

## Decision
- Every key, mouse click, menu entry, action-bar cell and `#button` runs a command line. A word without `#` goes to
  MUME; a `#command` is the client's and may drive the interface.
- The bindings live only in bind files: `data/profiles/default/bindings.txt`, a preset
  (`data/profiles/presets/<name>.txt`), the Core and the Character profile, each over the one before. One resolver
  (`InputBindings`) answers every key and click; there is no named-action table, no `#do`, no preset in code.
- Built-in `#` commands exist only where client code is needed, in one registry with groups (Things, Moving, Camera,
  Windows, Text, Rules, Slots, Project, Developer), one help page per group.
- A menu entry or a cell shows the key bound exactly to its command; a key bound to an alias shows on none.
- The key table's rules survive as refusals: no Camera or Windows command on an F key, no key a text field keeps, no
  printing key while typing, developer commands only with the developer switch on, a later file takes a key and says
  from whom.
- The action guard is on the outgoing line: a bound `flee`, `escape`, `kill`, `bash` or `order` asks the action model
  as its cell does; typed lines are not guarded.
- Continuous and text-editing input stays native (camera drag, wheel, Space held with a click, Tab completion, Alt
  released ending a ghost step).

## Why
The user wants a simple client whose basic features (aliases, actions and gags, bindings) are covered well and tied to
the engine's state; two systems side by side break AGENTS.md principle 1.

## Consequences
`KeyMap`, `KeyMigration`, `OrderKeys` and `#do` are deleted (`tests/test_no_key_table.py`, ratchet 0). A player's old
`#do`, `#close` and `#keys` lines are rewritten once with a `.bak`. Refines 0117 (letter keys are for play): the rule now
lives as a binding refusal rather than in a table. Open: selection apart from target (FEAT.366), the keys and settings
windows' layout (FEAT.367), `#action`/`#gag` zones (FEAT.368), `$gmcp.*` and `#door` (FEAT.369), place actions in the
quick panel (FEAT.370).

## Sources
docs/tasks/client-language/spec.md; docs/tasks/client-language/feat-365-plan.md; FEAT.365; docs/current/hud-and-input.md.
