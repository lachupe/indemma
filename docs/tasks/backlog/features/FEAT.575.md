---
id: "FEAT.575"
kind: "feature"
status: "needs-verification"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
landed: "7a89f295ddd8 2026-12-10"
asked_user: "2026-12-16 7a89f295ddd8 98dc0a5789a26072 the user decided 2026-12-16: \"Yes, do as you said, close and put stuff on acceptance tab.\" (features and the board fixes to the acceptance page)"
stage: "user"
branch: "feat/config-tree-575"
---

# FEAT.575 — Config on disk: system, templates, core and characters as one folder tree, in the release and in the player's folder
## Goal and scope

The user, 2026-12-09: "we need configs for all of this - gags, log levels, highlights, editable, i think. a folder on the
disk, where we put some basic and main configurations - possibly default built in system stuff (default key binds, may be
some UI settings and placements), where we put the core profile and default aliases and bindings." and "we need place where
users profiles and char configs land".

Design section "Config: layers and where they lie". Four layers, later wins: system < template < core < character. Shipped
layers in the pack (`res://data/config/system/`, `res://data/config/templates/<name>/`), read from there; under the user
folder `config/system/` and `config/templates/` as a read-only mirror rewritten at each update, `config/core/`,
`config/characters/<name>/`, `config/include/`. A character's `#template NAME` line names its template, layered and never
copied. The Highlights and the Log rules become lines of these layers when FEAT.456 lands; this ticket moves the files that
exist. One move at first start from the flat files of today, each with a `.bak`.

Deletes: `data/profiles/` (default, presets, classes, include) as places, `InputProfile.seed_class` and CLASS_STARTERS, the
preset layer of InputBindings (a preset becomes an include file a template names), every reader of the flat user files.

Fact and owner: the player's bindings and the player's line rules (the client language's layer files, ADR 0159); new: client.config_layers (which layers a character reads and in what order), one owner; the building branch adds the row

## Acceptance

- A new install shows the tree under the user folder; system and templates are there to read and say an edit is lost.
- A rule in core beats the template's, a character's beats core's; an update changes system and templates and no player file.
- A player with flat files of today starts with them moved, nothing lost, and no flat file is read again.

## Validation

Rule tests on made layer folders (order, override, the mirror never read back, the move); config_include_smoke; quick_gate.

## Decisions and evidence

ADR 0302 (the user, 2026-12-09; the design by Fable on the user's "There i leave the design to you"). Design: docs/tasks/client-language/design-1209.md.

## Handoff / resume

Updated: 2026-12-09 CET
Commit: branch feat/config-tree-575 (the hand-over names the SHA)
Implemented: the tree as design section 4 and ADR 0305 say. One resolver, `ConfigTree` (src/runtime/hud/config_tree.gd):
which files a character reads and in what order (`laid()`), the shipped system level (`system()`), reading and writing
core.txt and a character's file (`save()`, through `InputProfile.written_over()`, which keeps comments, blank lines and
order), the read-only mirror (`mirror()`), a new character's files (`start_character()`). `ConfigMove` moves the flat
files once. Shipped: data/config/system/ (keys.txt, aliases.txt, include/keys-classic.txt, include/keys-f3-target.txt)
and data/config/templates/ (core.txt from aza, doors and gear; characters/ mage, healer, warrior, scout, ranger from
the class starters). Deleted: data/profiles/, ConfigIncludes, InputProfile.seed_class/CLASS_STARTERS/path_of/load_from/
save_to, InputBindings' preset layer and PRESETS, ProfileScreen.copy_rules/seed_class_files, the `key_preset` setting.
Fact row client.config_layers added; input.binding's, input.cycle's and hud.peek's record path updated.
Validation: tests/config_include_smoke.gd (the levels' order and override, an include where it stands, a line written
back, the mirror never read, the one move with its .bak files and nothing old read afterwards, a new character's files,
the shipped files reading clean); the existing rules tests moved onto the tree (command_engine, client_bindings,
client_actions, alias_buttons, input_layer, profile_creation, selection_target, script_run_guard, fight_keys, keys_capture);
tools/quick_gate.sh, whose line is in the hand-over message (nothing may change after the gate)
Next action: the coordinator lands; then FEAT.576 (setup page, "From" column, file filter, "Save to") and FEAT.577 (the
templates' real content) build on ConfigTree; FEAT.456 moves highlights.txt and log-rules.json into the tree.
Blockers / unverified: not looked at in the running game by a person: the first start of the user's own folder (the
move of their flat files, `#include aza` becoming config/include/azazello.txt) is proven only on made-up folders in
tests/config_include_smoke.gd. The export filters name the new folders (tests/test_export_filters.py) but no release
was exported, so "the pack holds data/config and DirAccess lists it there" is unverified. ADR 0159's layer order is
overridden by ADR 0304/0305; its status line was not touched.

Design calls, each decided by Fable, 2026-12-09:
- Shipped include files lie in data/config/system/include/ and are found by `#include NAME` after the player's own
  config/include/NAME.txt: the design's tree names only system/ and templates/ in the pack, and this way the mirror shows
  them. The presets are `keys-classic` and `keys-f3-target`; "indemma" was the default and is system itself.
- System is every .txt directly in data/config/system/, read in name order as one level named `system` (was `default`):
  one name in the Keys window's source column and in `#include`'s list.
- A character with no file yet reads as a file holding `#include core` alone, and its file is written on the first
  change; with no character played, core.txt is the root: a profile need not have a config file (the coordinator's note,
  ADR 0307/0309), and nothing is copied when MUME later names it.
- "Laid where its #include stands" is exact both ways: lines after the include win, lines before it lose to it (a
  character's line above `#include core` loses to core): the user's "an included file is laid where its #include stands".
- A file is read once, where it is first named (kept from ADR 0159): a piece named by core and by the character does
  not undo the character's lines.
- Writing back: a changed line is changed where its last occurrence stands; a new line goes to a last section
  `# Added in the editor`; a new `#include` goes with the file's other includes (else under the head comment), because
  `#include NAME` typed promises that the file's own lines win; moved buttons keep their places in the file and take
  the new order. Only core.txt and a character's file are written.
- Verbs without `-char` still write core (as before); "Save to" is FEAT.576's.
- The move writes one section per old file (`# --- Aliases` ...) with its comments, includes first; an original goes
  to NAME.bak, or NAME.moved.bak where an older .bak of an earlier rewrite stands (never deleted, never overwritten).
- The shipped include files that are gone (aza, doors, gear): a moved file that names one, where the player has no file
  of that name, gets `#include azazello`, and config/include/azazello.txt is a copy of templates/core.txt: what the
  release gave such a player stays theirs, as a file they own, by ADR 0304's "copied and then the player's".
- A `key_preset` of classic or f3-target in the settings becomes `#include keys-NAME` in core.txt, once; the setting
  is no longer written.
- The older one-time passes on the flat files (FEAT.365, 366, 368, 394, 478, 479) run only before the move; after its
  marker nothing opens a flat file. FIX.698's pass stays (highlights.txt is FEAT.456's).
- A new character through the profile screen: Defaults and My profile start from the class's template (its lines of
  the ticked groups), Another profile from that character's file (its lines of the ticked groups; actions and gags are
  not copied, as before). My profile no longer copies core's lines into the character: it includes core.
- `#import`, `#export` and `#rules` use the config folder (import.txt and export.txt lie beside core.txt).
- The mirror is rewritten when a file differs from the release's (not by a version number), and a file the release no
  longer ships leaves it.
- Class templates only for the classes that had starters (mage, healer, warrior, scout, ranger); troll, cleric and
  thief are FEAT.577's.

### 2026-12-09 (ADR 0304)

Changed by ADR 0304 (the user): the levels are system < core < player < character, joined by includes; a character's file is the root (`#include core`, `#include player/warrior`, then its own lines); system is always read. On disk: `config/core.txt`, `config/player/NAME.txt`, `config/characters/NAME.txt`, with `config/system/` and `config/templates/` as read-only mirrors. No `#template` line and no template layer: a template is copied (FEAT.576). A file holds every kind of line in commented sections; writing one line back keeps comments, blank lines and order. Design section 4 as rewritten.

### 2026-12-09 (ADR 0305)

Three levels, system < core < character (the user); no `player/` folder; on disk `config/core.txt`, `config/characters/NAME.txt`, `config/include/NAME.txt`. Design section 4.
