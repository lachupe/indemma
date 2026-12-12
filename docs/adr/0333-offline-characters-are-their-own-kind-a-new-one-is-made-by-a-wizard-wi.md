# 0333 — Offline characters are their own kind; a new one is made by a wizard with an import or templates step
Status: accepted (its keys layout step amended by 0338)
Date: 2026-12-11   Decided by: the user (the kind, nameless, the config step); the FEAT.595 worker (the points marked "worker's call")
Tags: ui, profile, start-up, client   Tickets: FEAT.595

## The user's words
> "Or NEW idea: new start - wizard - start off line without chars - create NEW default nameless or default player name char, which is only used for offline - still, get all params and get config import - land in offline UI"

> "Two important ideas: * pure offline chars, which do not cross with the real ones, may be nameless. * importing or selecting which templates to pick for the new chars new config is important"

> "Can we actually get my proposal done?"

## Context
Play offline listed the same profiles as online play, the profile store refused an empty name, and the creation view
offered "Start from" (Defaults / My profile / Another profile) while the shipped templates (core.txt, the warrior and
mage class files, the keys-classic and keys-f3-target layouts) were applied silently. The UI atlas's PROPOSAL flow
(storage, ui-atlas round 2) drew the wizard.

## Decision
- An offline character is a kind of its own. `ProfileStore.offline_only()` is the one answer to "is this character
  offline-only" (fact `profile.offline_kind`): its key starts `offline-` and is numbered (`offline-1`, `offline-2`),
  never made from a name, so it can never share a folder, a config file (`config/characters/offline-N.txt`) or an
  action-bar record with a MUME character of any name.
- It never appears where MUME characters are listed or looked up: `ProfileStore.list()` and `find_character()` hold
  MUME profiles only, `list_offline()` the offline ones; a MUME login never takes or corrects an offline character
  (ADR 0309 is about MUME profiles only).
- It may be nameless. Its label is then "Nameless" (`ProfileStore.label_of()`, the one place the label is made). A
  name, when given, is letters only like MUME's, and two offline characters may not share one.
- Play offline with no offline character opens the wizard at once; with some, it lists them, with "New offline
  character…" for another. The wizard asks what profile creation asks (name, optional here; sex, side, race,
  subrace, class, body, picture, Discovery), then the config step, then plays the character in the offline UI.
- The config step is one of two, per part: Templates (a class file: none, warrior or mage; a keys layout: the
  shipped keys, keys-classic or keys-f3-target; ticks for which parts of the class file: aliases, bindings,
  variables, action bar cells) or Import from (any MUME profile or offline character; ticks for the seven parts and
  map knowledge, as profile creation copies them). The chosen layout becomes an `#include` line in the character's
  file, after `#include core`.
- Worker's call: playing a MUME character offline (today's ability) stays, behind "MUME characters…" in the offline
  window, as a separate list with its own heading; the two are never one list.
- Worker's call: the palette and the window layout are client-wide settings (Settings' HUD section), not a
  character's, so the wizard does not set them; core.txt stays shared by every character (ADR 0305).

## Why
The user's words above: offline characters "do not cross with the real ones", "may be nameless", and the new
character's config is chosen by importing or by templates.

## Consequences
- Profiles made before this from Play offline are MUME profiles and stay where they are (listed under "MUME
  characters…").
- Templates are also offered in the MUME profile creation's "Start from", the same step.

## Sources
FEAT.595; src/runtime/profile/profile_store.gd; src/runtime/hud/profile_screen.gd; src/runtime/hud/offline_screen.gd.
