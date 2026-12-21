# 0159 — Config layers: a shipped core, include files (the user's `aza`, packs), the character's file last
Status: superseded by 0480
Date: 2026-11-28   Decided by: the user (2026-11-28); the review's placings by the session that built FEAT.394
Tags: ui, input   Tickets: FEAT.394

## The user's words
> "core" config shipped and always loaded; "aza" config with my own configuration; a config can import or include
> another; core loads, then aza, then the character's small file.

Review all aliases: some are useful to everyone as opinionated defaults, the rest is confusing and gains little. Keep
mechanics like swapping cloaks and furs and using rings, offered as a separate config. Keep the main default bindings
and the communication bindings in core; the rest of the user's aliases go to their own config. "Use your judgement; I
adjust later."

## Context
The rules (aliases, bindings, variables, buttons, actions; ADR 0148, 0156) came from the shipped default bind file, a
preset, the Core profile (the user folder's `aliases.txt` and so on, shared by every character) and the Character profile
(`*-<name>.txt`). The user's powwow habits had been copied partly into the shipped files and the class starters, so
every player got one player's aliases.

## Decision
- **Layers, lowest first; a later file wins:**
  `default` (the shipped core) < `preset:NAME` < the Core's include files < Core < the Character's include files < Character.
- **The shipped core** is `data/profiles/default/`: `bindings.txt` (every main default key, the communication keys) and
  `aliases.txt` (a few opinionated aliases: `oe`/`ce`/`le`/`ue`/`pe` for doors by direction, `gt` to tell the group, `x`
  to examine the target). It is always laid. Its origin in the keys window is `default`.
- **`#include NAME`** may stand in any rules file: a profile's file, an include file, a shipped file. The include file is
  one mixed file of `#alias`, `#bind`, `#var`, `#button`, `#action`, `#gag` and `#include` lines, laid as its own layer
  (`include:NAME`) just under the layer that names it, its own includes under it in turn. A file is laid once, where
  it is first named. A cycle, a missing file or a bad name is a notice in the Info tab (and in the shipped warnings for
  a shipped file); the rest is still laid. Includes nest at most 8 deep. Typed: `#include [-char] NAME`,
  `#uninclude [-char] NAME`, and `#include` alone lists the files laid, as `#help` does.
- **Where NAME is found:** the player's rules folder first (`include/NAME.txt`), then the shipped
  `data/profiles/include/NAME.txt`. The user's `aza` ships there, beside the packs `gear` (cloaks and furs, rings, the
  head) and `doors` (the `$door` system). Reason for shipping `aza` rather than writing it only into the user folder: it
  is versioned with the client and reaches every machine the user plays on (desktop, laptop) with no copy step, the
  review that made it is in the repository beside it, and other players can read it as a worked example; a file of the
  same name in the player's own folder stands in for it, so a local change never waits for a release.
- **Include files are read only.** What is typed or edited in the keys window goes to the Core or the Character profile,
  which then wins over the include. Switching an included action off copies it into the profile that includes it.
- **Buttons** keep FEAT.46's rule at the profile level: the Character's buttons (its include files' and its own) show
  alone when there are any, else the Core's (with its includes), else the shipped ones.
- **The one-time move** (`RulesMigration.migrate_includes()`, marker `rules-migrated-feat394`): a rules folder in use
  before (any rules file or profile) gets `#include aza` at the head of the Core's `aliases.txt`, with a `.bak`, once; the
  old shipped defaults that were the user's own habits now live in `aza`, so such a player keeps them. A new player's
  folder starts with the shipped core alone.
- **Class starters** keep only class mechanics (the class's spells, skills and its own buttons); the door aliases moved
  to the core, `pd` to the doors pack, the one-letter follower orders to `aza`.

## Why
The user asked for the three kinds of file and the include line. One stack for every kind of rule (the same `layers()`
answers aliases, bindings, variables, actions and buttons) keeps a single answer to "where does this come from", which
the keys window's origin column shows.

## Consequences
- "Core" in the user's words is the shipped core, the `default` layer; the user-folder Core profile keeps its name in
  code and in the keys window (`core`) and is where a player's `#include` lines usually stand.
- The review of every alias, bind and button, with where each went and why, is in FEAT.394.
- export_presets.cfg exports `data/profiles/include/*.txt`.

## Sources
FEAT.394; src/runtime/hud/config_includes.gd; src/runtime/hud/command_engine.gd (layers(), restack());
src/runtime/hud/input_bindings.gd (shipped()); src/runtime/hud/rules_migration.gd; data/profiles/default/,
data/profiles/include/; keep/powwow (the review's source).
