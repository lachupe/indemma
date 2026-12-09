# The built-in client: language, line engine, config on disk, setup, slots (design, 2026-12-09)

Type: design. Decision record: ADR 0302. Designed by Fable on the user's word ("There i leave the design to you",
2026-12-09); the user's own decisions are marked "the user", the rest may be overturned. This page extends
[spec.md](spec.md) (every input is a binding to a command), which stands.

## 1. The language

Powwow's form stays (the user). One client command a line, `#` first; a word without `#` is sent to MUME.

| Have today | Form |
|---|---|
| alias | `#alias NAME=COMMANDS` (`$0`, `$1`..`$9`) |
| key or click | `#bind KEY=COMMAND`, contexts as today |
| variable | `#var NAME=VALUE`, read as `$NAME` or `${NAME}` |
| action | `#action >label PATTERN=COMMANDS` (`$1`..`$9`, `&1`..`&9`, `^`), `>-label` off, `>+label` on |
| gag | `#gag PATTERN`: the same as `#level PATTERN=0` (ADR 0304) |
| the rest | `#slot`, `#button`, `#quick`, `#list`, `#include`, `#import`, `#export`, `#print`, `#show ZONE`, `#audio`, the window and target verbs of spec.md |

| Added | Form | Ticket |
|---|---|---|
| condition | `#if (EXPR) COMMAND` and, on the next command, `#else COMMAND`; `{}` groups several | FEAT.545 |
| arithmetic | `(EXPR)` as a value: `#var n=($n + 1)`; numbers, strings, comparisons, `&&`, `\|\|`, `!` over `$var`, `$gmcp.*`, `$event.*` | FEAT.545 |
| timer | `#in LABEL (MILLISECONDS) COMMAND` once, `#at LABEL (HH:MM:SS) COMMAND`; `#in LABEL=` removes it | FEAT.545 |
| Log level | `#level PATTERN=N` or `#level ID=N`, 0 to 10; 0 keeps the line out of the Log | FEAT.456 |
| highlight | `#mark PATTERN=COLOUR` (the Highlights of today, as a line of the layer files) | FEAT.456 |
| event rule | `#event >label NAME=COMMANDS`, fields as `$event.FIELD` | FEAT.541 |
| shipped reaction | `#reaction ID level=N zone=ZONE colour=C sound=ID\|off`, any subset; `#reaction ID off` | FEAT.547 |

Not built (the user: "a bit more minimalistic client for now"): `#substitute`, `#math`, `#ticker`, `#class` (labels
do it), speedwalk (FEAT.549 parked), a command for every Settings entry (FEAT.548 keeps the windows only).
Bounds for automation are those of Fable's review item 7 and ADR 0213 item 8: rules and timers run only while
playing, are cleared when the link drops, one cap on rule sends a second, a rule's send echoed with its source.

## 2. What a rule can read and drive

- **Read**: `$gmcp.<Package>.<field>` (MUME's GMCP and the MMapper packages), `$map.*` (doors, by the Discovery
  setting), the click variables, the player's `#var`s, and inside a rule `$1`..`$9` or `$event.*`. Read-only values
  never take a free name (ADR 0162).
- **React to**: a line by its text (`#action`), a message by its kind id (`#event comm.tell=...`), a package by its
  name as written (`#event Char.Vitals=...`), and the client's own events `connected`, `disconnected`, `playing`,
  `left`, `room`, `target`. One written list of names, shown by `#help events`.
- **Drive**: send to MUME; `#print` and `#show ZONE`; `#audio`; `#var`; switch a label; `#slot N ...`; `#window`,
  `#target`, `#select` and the other verbs of spec.md.
- Shipped behaviour stays code and data (ADR 0272 item 1). No shipped file holds an `#action` or `#event` that the
  game's own UI depends on.

## 3. One component for the Log, the gags and the highlights

In plain words: today four places each decide part of what happens to a line of MUME's: the library's shipped Log rules
(level 0 to 10), the client's `#action` and `#gag` in GDScript, the Highlights with their own file and matcher, and the
places hard-coded per window. After: one matcher takes each line once and answers its Log level, colour, zone, sound and
which actions fire, from the shipped rules and the player's in one form. It sits in the library because the shipped rules
and the fast matcher are there already; it has nothing to do with threads or input.

The line engine of ADR 0213, in indemma-libs (mumeproto, beside the Log rules it replaces; mumetext keeps the
readers). Three stages for each line, in this order:

1. **Recognise** (library code and its catalogue): the readers' tags and typed event, and the message's kind id
   (`comm.tell`, `combat.bash.hit`, `spell.armour.up`, `char.hungry`). The typed event carries the same id. Never
   edited by a player; a wrong reading is fixed in the library and ships with an update.
2. **The shipped reaction**, one table keyed by kind id: Log level 0-10, zone, colour, sound. This is the "text
   config": `config/system/reactions.txt`, one `#reaction` line an id. MMapper's 1740 Log rules become catalogue rows
   plus this table; `message_places.json`, the sound catalogue's `on` column and each owner's hard-coded "which event
   shows where" read it.
3. **The player's rules**: `#reaction` lines of their own (override one id), `#gag`, `#mark`, `#action`, `#event`.

Rules of the pass:
- A player's rule sees MUME's line as it came, whatever stage 2 did to its display.
- Every matching `#action` and `#event` runs, in layer order then file order. Powwow stops at the first match; here
  a loose player rule must not silently silence a shipped or template one (ADR 0213).
- The line's fate (kept out of the Log, colour, zone, level, sound) has one answer: the later layer wins, within a
  layer the later line. `#lines explain` names the winner for the last line.
- **A gag is Log level 0** (the user, ADR 0304): there is no gag flag and no gag store. `#gag` writes a level 0 rule;
  the Gags editor is the Log levels editor (a line or a kind id, its level, sorted; 0 reads "hidden"). The player sets
  any line's level themselves: a right click on a Log line offers "Set level", which writes a `#level` line into
  their file. Collecting players' levels to weigh the shipped ones is for later.
- The Transcript keeps every line; level 0 keeps a line out of the Log only; a mark colours the line in the Log and the
  Transcript by a setting (ADR 0277 item 5).
- The client parses the layer files (one parser, GDScript, as today) and hands the engine each rule's kind, pattern
  and fields; the library compiles the powwow pattern (literal prefilter plus verifier, ADR 0213's matcher) and returns
  the answer with the captures. An action's commands are opaque to the library and run in the client.

Deleted by it: `HighlightList`, `LineRuleList`, the HighlightRule and GagRule syntax, `native/gags`, `highlights.txt`
and `log-rules.json` (moved once into the layers), `CommandEngine.hear()` and `gag_of()` with `ActionPattern`,
`LogRules` in the library, the tt++ reader (`TtScript`, `TtPattern`'s tt++ surface, `TtKeys`, `tt_language.*`).
mumecore's integration does not change (the user): the engine runs in-process on the main thread.

Do mumetext and mumecore need text configs? Recognition: no (code and a catalogue with tests, as MMapper does).
Presentation: yes, stage 2's table, because unlike MMapper the client presents every line.

## 4. Config: files and where they lie

Amended 2026-12-09 by ADR 0304 and ADR 0305 (the user): three levels, joined by includes; the templates are copied.

Later wins: **system < core < character**. What the player wrote always beats what was shipped.

| Level | Whose | Holds | In the user's own powwow setup |
|---|---|---|---|
| system | shipped, always there, replaced by each update | native key list, the keys every setup shares, window placement and UI defaults, the shipped Log levels and reactions | powwow's built-ins |
| core | the player's | what holds for all their characters: targeting, containers, doors, comms, the Log levels, marks and actions | the general config file and its packs (`binds.pow`, `doors.pow`, `keys.pow` ...) |
| character | the player's | one character's own lines: its class's keys and aliases, its habits | the class and character files (`cleric`, `azazello`, `tauriel`) |

There is no level for the player as a person: one account on the machine plays one MUME account (the user, ADR 0305),
so the person's own config is the core. A way of playing that several characters share is an ordinary include file,
not a level.

Everything is an include. A character's file is the root of what is read when that character logs in:

```
# characters/woland.txt
#include core
#bind F3=bash $target
#bind F4=cast $spellcasting 'shocking grasp' $target
```

System is read first, always, with no line naming it. An included file is laid where its `#include` stands, so the
lines after it win.

In the release the shipped files are in the pack (`res://data/config/`), so the signed update replaces them. On the
player's disk, under the user folder:

```
config/
  system/            read-only mirror of the release's, rewritten at each update
  templates/         read-only mirror: core.txt, characters/warrior.txt, characters/mage.txt, characters/troll.txt ...
  core.txt           the player's
  characters/NAME.txt
  include/NAME.txt   pieces the player shares between files, if any
  MANUAL.md  CONVERT.md
```

- **A template is copied, then it is the player's** (the user: "once they are take over by the player - they become
  player templates. They should still be there, but then it's players decision"). Setup copies `templates/core.txt` to
  `core.txt` and the chosen `templates/characters/X.txt` to `characters/NAME.txt`. The shipped originals stay in `templates/` to
  read, compare and copy again. The price: an update to a template does not reach a copy; the Keys window can show what
  differs.
- A file may hold every kind of line (aliases, bindings, variables, levels, marks, actions, slots, buttons), in
  sections with a comment heading; the client keeps comments, blank lines and order when it writes one line back.
- One move at first start: the flat files of today into this tree, each with a `.bak`. No reader of the old places stays.

## 5. Templates

The user's own setup, and exactly theirs (the user: "when I say MY. I mean exactly my configs"): the powwow folder on
the test machine (its main config file, the `pow/` packs and the character files), converted, with what the client
already does natively left out and said so.

- `templates/core.txt`: the general config and the packs. Short, clear sections, each opened by two or three comment
  lines saying what it is for and how it works: targeting, containers, doors, group, comms, Log levels and marks,
  reactions to lines, slots.
- `templates/characters/warrior.txt`, `mage.txt`, `cleric.txt`, `thief.txt`, `troll.txt` ...: the F keys and class aliases,
  from the user's class and character files.
- No template chosen: system alone.

## 6. Setup and the editors

**First setup** (once, and again from the Keys window): one page explaining the proposed setup in a few lines per
section (the template's own headings), then three ways on:
1. "Use Azazello's": copies core and one character template, preselected from class and race.
2. "Bring my own": shows `CONVERT.md` and the manual with a copy button and the folder to put the AI's `core.txt` and
   character files in; "Import" reads them, lists every line it could not read, and makes them this player's core and
   character files.
3. "Start empty".
Creating a later character asks only which character template it starts from (or another character's file, or none).

**The editors** (bindings, aliases, variables, slots, Log levels and marks, actions) keep editing one line, and it is
always plain which file the line is in:
- A tab a kind, as today. Each tab is the whole effective list for this character, every file merged, sortable by
  name or key, by file, or in file order with the files' section headings as group rows.
- A "From" column on every row: system, core, woland (or an include's name). A row that another file overrides is shown
  struck through under the winner when "show overridden" is on.
- A file filter above the list: All, or one file. With one file chosen the list is that file alone, in its own order.
- Editing a row of the player's own file changes that line in place. Editing a system row writes an override into the
  file chosen in "Save to" (the character's by default); the system row stays. A new row goes to "Save to", into the
  section chosen or a last section "Added in the editor".
- "Open file" opens the text itself; a hand edit is picked up as today.

## 7. Slots and the quick panel

The user's design, and close to what runs (`#bind F5=#slot 3`; a bare `#slot N` presses the cell):
- A cell holds one thing: a command line, an alias, a skill or spell, or an action's switch (a press turns the label
  on or off; the cell shows which).
- The system layer binds no key to a slot. A template does (`#bind F1=#slot 1`), and a player may.
- A key bound to a slot runs whatever stands there, so a rule may exchange the content
  (`#action ^You wield a bow=#slot 1 =shoot $target`) and the key follows.
- A cell shows the key of what it holds when that has its own binding (spec.md rule 5), else the slot's key.
- The quick panel's cells (FEAT.370) are the same cells, filled by `#quick` rules for a room, a mob or an item
  instead of by hand.

## 8. Manual and the conversion prompt

- `MANUAL.md`: the player's manual of the language, the layers, the folders and the editors; every example in it is
  run by a test. `#help TOPIC` shows its sections; the verbs' own lines come from the registry.
- `CONVERT.md`: one self-contained prompt a player gives an AI together with their powwow, TinTin++, Mudlet, JMC or
  zMUD config. It carries the language reference, the list of events and kind ids, the template's content, and the
  rule for the output: what every character shares goes to `core.txt`, one character's to `characters/NAME.txt`, what
  the client does natively is left out, what cannot be expressed is listed. Tested on the
  user's own powwow files and one config of each other client.

## 9. Scripting (later)

`#gd EXPRESSION` and `#script NAME ARGS` over files in `config/scripts/`, with a small API (send, print, variables,
`gmcp`, events). Off by default, switched on by the player, never run from an include or an imported file: a script
has the machine's whole access. FEAT.580, after everything above.

## Order

1. ADR 0302's deletion: the tt++ reader out (closes FEAT.457).
2. FEAT.575 config tree and includes, with FEAT.577 templates and FEAT.576 setup and editors.
3. FEAT.545 `#if`, `(EXPR)`, timers; FIX.961 hygiene.
4. FEAT.456 the line engine with the kind ids, `#mark`, the reactions table (FEAT.547) and FEAT.541 `#event`.
5. FEAT.578 slots; FEAT.370 quick panel.
6. FEAT.579 manual and conversion prompt.
7. Later: FEAT.580 scripting, FEAT.549 speedwalk, FEAT.548's settings as commands.

About 10 to 12 session days, one track, one worker at a time; step 4 is half of it and needs indemma-libs.
