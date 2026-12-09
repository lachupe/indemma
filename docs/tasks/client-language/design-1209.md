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
| gag | `#gag PATTERN` |
| the rest | `#slot`, `#button`, `#quick`, `#list`, `#include`, `#import`, `#export`, `#print`, `#show ZONE`, `#audio`, the window and target verbs of spec.md |

| Added | Form | Ticket |
|---|---|---|
| condition | `#if (EXPR) COMMAND` and, on the next command, `#else COMMAND`; `{}` groups several | FEAT.545 |
| arithmetic | `(EXPR)` as a value: `#var n=($n + 1)`; numbers, strings, comparisons, `&&`, `\|\|`, `!` over `$var`, `$gmcp.*`, `$event.*` | FEAT.545 |
| timer | `#in LABEL (MILLISECONDS) COMMAND` once, `#at LABEL (HH:MM:SS) COMMAND`; `#in LABEL=` removes it | FEAT.545 |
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
- The Transcript keeps every line; a gag keeps a line out of the Log only; a mark colours the line in the Log and the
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

## 4. Config: layers and where they lie

Later wins: **system < template < core < character**. What the player wrote always beats what was shipped.

| Layer | Whose | Holds |
|---|---|---|
| system | shipped, replaced by each update | native key list, default keys that every template shares, window placement and UI defaults, `reactions.txt`, the shipped include files (doors, gear) |
| template | shipped, replaced by each update | a complete proposal for play: aliases, bindings (the slot keys among them), buttons, actions, marks, slot contents |
| core | the player's | what holds for all their characters |
| character | the player's | what holds for one; its first line names its template: `#template warrior` |

In the release the shipped layers are in the pack (`res://data/config/system/`, `res://data/config/templates/<name>/`),
so the signed update replaces them and no player edit can break an install. On the player's disk, under the user
folder:

```
config/
  system/                 a read-only mirror of the release's, rewritten at each update (for reading and for the AI prompt)
  templates/<name>/       the same, one folder a template
  core/                   aliases.txt bindings.txt vars.txt actions.txt reactions.txt buttons.txt slots.txt ui.txt
  characters/<name>/      the same kinds, plus the `#template` line
  include/                the player's shared pieces (`#include NAME`)
  MANUAL.md  CONVERT.md   the manual and the conversion prompt (section 7), mirrored too
```

- The game reads the shipped layers from the pack and never from the mirror; the mirror is written, never read back,
  and its header says an edit there is lost.
- `actions.txt` holds `#action`, `#gag`, `#mark`, `#event`. `ui.txt` holds window placement and the settings a player
  may want per character; the rest of Settings stays where it is.
- A template is layered, not copied (today's class starters are copied once): an update improves every character on
  it. "Copy into my character" in the Keys window makes a rule the player's own.
- The key presets (`indemma`, `f3-target`, `classic`) become include files a template names.
- One move at first start: the flat files of today (`aliases.txt`, `aliases-<name>.txt`, `highlights.txt`,
  `log-rules.json`, `include/`) into the tree, each with a `.bak`; a character created from a class starter keeps its
  copied files and gets the `empty` template. No reader of the old places stays.

## 5. Templates

- `azazello`: the recommended one ("proposed by mr.Azazello"), from today's shipped default, the `aza` include and the
  user's own powwow files.
- `warrior`, `ranger`, `scout`, `healer`, `mage`: each `#include`s azazello's base and adds its class's aliases,
  slots, buttons and actions (today's `data/profiles/classes/`).
- `troll`: the warrior's with a troll's needs (sun, no horses, its skills).
- `empty`: the system layer alone.

## 6. Setup in the interface

- **Creating a character** (ProfileScreen): one more field, "Setup", listing the templates with a line of description
  each; preselected from the class and race (a troll gets `troll`, a mage `mage`, else `azazello`). The existing
  "start from Defaults / Mine / another character" choice stays and copies player rules as today.
- **Keys and aliases window**: a header row `System · Template [warrior v] · Core · Character`; the template is changed
  there; each rule row shows the layer it comes from; an edit writes to Character or Core (a choice, Character first);
  a shipped row is overridden, never edited; "Copy into my character", "Open the config folder", "Manual".
- The Gags and Highlights editors write `#gag` and `#mark` lines of the same files; a "Reactions" list (kind id, level,
  zone, colour, sound, on/off) edits `#reaction` lines.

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
  rule for the output: what every character shares goes to `core/`, what one character needs to
  `characters/<name>/`, what the template already does is left out, what cannot be expressed is listed. Tested on the
  user's own powwow files and one config of each other client.

## 9. Scripting (later)

`#gd EXPRESSION` and `#script NAME ARGS` over files in `config/scripts/`, with a small API (send, print, variables,
`gmcp`, events). Off by default, switched on by the player, never run from an include or an imported file: a script
has the machine's whole access. FEAT.580, after everything above.

## Order

1. ADR 0302's deletion: the tt++ reader out (closes FEAT.457).
2. FEAT.575 config tree and layers, with FEAT.577 templates and FEAT.576 setup UI.
3. FEAT.545 `#if`, `(EXPR)`, timers; FIX.961 hygiene.
4. FEAT.456 the line engine with the kind ids, `#mark`, the reactions table (FEAT.547) and FEAT.541 `#event`.
5. FEAT.578 slots; FEAT.370 quick panel.
6. FEAT.579 manual and conversion prompt.
7. Later: FEAT.580 scripting, FEAT.549 speedwalk, FEAT.548's settings as commands.

About 10 to 12 session days, one track, one worker at a time; step 4 is half of it and needs indemma-libs.
