# 0481 — Every input runs a command line in powwow's form, and one line engine decides what a MUME line does
Status: accepted
Date: 2026-12-21 (merge; the decisions date from 2026-11-27 to 2026-12-21)   Decided by: the user; the line engine's design by an adviser on the user's word, and the user may overturn any item of it
Tags: input, ui, log, client, architecture, doors, discovery   Tickets: FEAT.365, FEAT.368, FEAT.369, FEAT.400, FEAT.456, FEAT.541, FEAT.545, FEAT.547, FEAT.580
Replaces: 0148, 0156, 0162, 0164, 0277, 0302, and items 1 and 2 of 0304

## Evidence
- 2026-11-27: "everything may be a binding and a command."
- 2026-11-28: "an #action may also send to MUME". "Dont take "free" names". On a refused door line: "This should never happen."
- 2026-12-09: "i prefer powwow's". A gag is "literally log level 0". "Scripting support? Later i guess."

## Decision
**The language**
1. Powwow's form: `#alias NAME=COMMANDS`, `#bind KEY=COMMAND`, `#action >label PATTERN=COMMANDS` with `$1` and `&1`. A rule is its line in a config file, which the editors write. No tt++ form, Mudlet records or rule tree. (from 0302)
2. It grows only by powwow's own forms: `#if (EXPR) COMMAND` with `#else`, `#in` and `#at` timers, `#mark` for a highlight, labels for switching; and `#event NAME=COMMANDS`, which powwow lacks. Not built: `#substitute`, `#math`, `#ticker`, `#class`, speedwalk. (from 0302)
3. Every key, mouse click, menu entry, action bar cell and `#button` runs a command line. A word without `#` goes to MUME; a `#command` is the client's and may drive the interface. No key table, named actions, `#do`, or preset in code. (from 0148)
4. Built-in `#` commands exist only where client code is needed, in one registry with groups and one help page per group. (from 0148)
5. A cell holds a command, an alias, a skill or an action's switch. A key bound to a slot runs whatever stands there; the cell shows the key of what it holds when that has its own, else the slot's. (from 0302) A menu entry or cell shows only a key bound exactly to its command; a key bound to an alias shows on none. (from 0148)
6. The action guard is on the outgoing line: a bound `flee`, `escape`, `kill`, `bash` or `order` asks the action model as its cell does. Typed lines are not guarded. (from 0148)

**Read-only values and doors**

7. Read-only values have two roots: `$gmcp.<Package>.<field>` for what the game sends and `$map.` for the local map. No free short names; the names that existed (`$door`, `$target`, `$follower`, `$me`, the click variables) stay. `#var` writes neither root; an unknown name reads empty with a notice. (from 0162)
8. A door's word (`$map.door.<dir>`, the door row, the keys) follows Discovery. Off: the map's name, secret doors included. On, by the setting "Door names in commands" (Settings, Discovery): the name only for doors found (hints), or always `exit` (no hints). No door or no known name is `exit`. A name the player typed or MUME printed this session wins. One function, `MapDoorWord`, decides. (from 0162)
9. There is no `#door` command: door lines are plain lines over the variables. A name in braces may hold variables, filled first (`${map.door.$1}`). Bare `$map.door` is the word alone of the room's first secret door the setting offers, else `exit`. Until the player sets one, `$door` reads as bare `$map.door`. The client never refuses a door line. (from 0164)

**Actions**

10. The player's own actions may send to MUME; keeping within MUME's rules is the player's call. A shipped action only shows. Everything else waits for the player's press, and refusals come from MUME, not from client prediction. (from 0156)
11. An action's run is bounded as an alias's. It never hears the player's echoed command nor a line produced while a command runs. One that fires more than FIRE_LIMIT times in FIRE_WINDOW_S is switched off for the session. (from 0156)

**The line engine**

12. One engine, in indemma-libs (mumeproto), holds the shipped Log rules, the catalogue of MUME's messages with a kind id each, and the player's rules, and gives one answer per line. The client parses the files and hands over kind, pattern and fields; the library compiles and matches. (from 0302) No MUME words are matched outside this store, the library and the ActionModel. (from 0277)
13. Order for every line: recognise (never the player's to change), the shipped reaction by kind id (level, zone, colour, sound; the player overrides one id at a time), the player's rules. A player's rule sees MUME's line as it came. Every matching `#action` and `#event` runs, in layer order; the line's fate has one answer and the later layer wins. (from 0302)
14. A gag is Log level 0: `#gag PATTERN` writes `#level PATTERN=0`; no gag flag or store, and the Gags editor is the Log levels editor. The player sets Log levels for a line's text or a message's kind id, from the editor or a Log line. (from 0304) The Transcript keeps every line. (from 0156)
15. A highlight colours its line in the Log and the Transcript by default, the text untouched; a setting chooses Log, Transcript or both. Gags stay Log-only. (from 0277)

**Scripts**

16. GDScript from the player's own folder, off by default, never from a shared file. `#script NAME ARGS` and `#gd EXPRESSION`, one owner (`ClientScripts`). Only a line typed by hand or the setting switches scripts on; an include, import or AI reply holding either verb loses that rule when read, and a variable cannot bring one into a `#quick` button. Scripts stop with the link and send at most 20 lines a second together. (from 0302, item 10 as amended 2026-12-21)

## Why
Two systems side by side break AGENTS.md principle 1. (0148) A key may be pressed before MUME has processed the step before it, so a local refusal judges a room the player is leaving. (0164)

## Consequences
- 0213 keeps its engine, catalogue, fan-out and bounds; its Mudlet record, tt++ patterns and step order are replaced here. 0272 stands. The files: ADR 0480. The keys: ADR 0483.
- Open on 2026-12-21: `#if` and timers (FEAT.545), `#event` (FEAT.541), reactions by id (FEAT.547), scripts (FEAT.580, on a branch).

## Replaces
| ADR | Carried | Dropped, and why |
|---|---|---|
| 0148 | 3, 4, 5 (hint), 6 | Bind files and presets: 0302, 0304, 0305 (ADR 0480). Refusals and native inputs: 0236, 0359 (ADR 0483). The named group list: grown since, the registry holds it. Migration: done. |
| 0156 | 10, 11, 14 | Matching in GDScript and the C++ Highlight index: 0302 item 5. gags.txt migration and its `re:` note: done. |
| 0162 | 7, 8 | `#door`: 0164. Dropped short names: covered by 7. Code names: docs/current. |
| 0164 | 9; the pick keys' value is in ADR 0483 | Pick keys on Ctrl+Alt+keypad and the doors pack's keys: 0430 (Shift+keypad sets `$door`), 0338 (no shipped packs). |
| 0277 | 12 (last sentence), 15 | The client-side pass and step order: 0302 item 5. Substitutions: not built (2). The `#sound {PATTERN} {ID}` rule of 0213 (item 4): 13 gives a line's sound; whether the pattern form still stands is unsure. |
| 0302 | 1, 2, 5, 12, 13, 16 | Item 3 (no link thread): 0313 item 5. Item 7 and 9: 0304, 0305, 0359. Item 8's "a template may (`#bind F1=#slot 1`)": 0452, no shipped binding presses a slot. |
| 0304 | 14 | Items 3 to 7: ADR 0480. |
