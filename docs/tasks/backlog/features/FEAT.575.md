---
id: "FEAT.575"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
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
Commit: none
Implemented: nothing
Validation: none
Next action: read InputProfile, InputBindings' shipped layers and ConfigIncludes; write the one layer resolver
Blockers / unverified: none

### 2026-12-09 (ADR 0304)

Changed by ADR 0304 (the user): the levels are system < core < player < character, joined by includes; a character's file is the root (`#include core`, `#include player/warrior`, then its own lines); system is always read. On disk: `config/core.txt`, `config/player/NAME.txt`, `config/characters/NAME.txt`, with `config/system/` and `config/templates/` as read-only mirrors. No `#template` line and no template layer: a template is copied (FEAT.576). A file holds every kind of line in commented sections; writing one line back keeps comments, blank lines and order. Design section 4 as rewritten.

### 2026-12-09 (ADR 0305)

Three levels, system < core < character (the user); no `player/` folder; on disk `config/core.txt`, `config/characters/NAME.txt`, `config/include/NAME.txt`. Design section 4.
