# 0213 — One line engine: every MUME line is recognised, ruled and routed once, in indemma-libs
Status: proposed
Date: 2026-12-02   Decided by: the user (the home, 2026-12-02); the rest proposed by the Release build session, for the user to accept
Tags: log, ui, input, architecture, audio   Tickets: FEAT.456, PERF.49

## The user's words
> Ahh, we have a ticket and topic about gag, this log library, highlights library - like 3 different solutions, mostly with the
> same goal - removing, categorizing, routing and highlighting input of the mume. right?
>
> So this needs one and the same engine - actually a client engine.
> It's #action, #highlight, #gag, may be #print -> show in log, transcript, combat, low notification panel, affects notification
> panel etc.
> All the different built-in messages, like spells.
> All the cool notifications, like "You gain a level!" -> notification (and sound effect)
>
> All this needs to be processed by one central library.
> We need to unite the data we collected as well.
> With modern UI we are building in mind

Asked where the engine lives (2026-12-02), the user chose: "Study; engine in indemma-libs (Recommended)": one C++ engine in the
text library, shared by the built-in core and a separate MMapper; the client language's rule files feed it.

## Context
The study (FEAT.456; <storage>/line-engine-1202/study.md) found five pattern forms reading the same lines: mumetext's C++ readers,
mumeproto's 1740 Log rules (templates, regexes, tags, `when`), the client's #action/#gag (powwow patterns, ADR 0156), the
Highlights (GagRule regexes on ADR 0001's native index) and ActionModel's outcome rows; four vocabularies for what a line is (line
tags, Log priorities, MessagePlaces classes, Highlight levels); three routers (the Log's log/screen route, #show zones,
MessagePlaces, ADR 0184); two homes for the player's rules (MMapper's user Log rules, the client's rules folder); and the
collected data in five places. Nothing plays a sound.

## Decision
1. **One engine, in indemma-libs.** A `LineEngine` (mumeproto, C++, its matcher the index of ADR 0001 moved from Indemma's
   native/gags) takes every line of MUME's once, after mumetext's readers have tagged it, and does three things in order:
   - **recognise**: what the line is: the readers' tags and typed event (Combat.Event, Char.Affects, Char.Level, ...), and
     a message of the shipped catalogue (item 3) with its class (spell, boon, trouble, level, comm, ...) and phase;
   - **the player's rules**: the layers in the order the client language lays them (shipped < presets < Core's includes <
     Core < Character's includes < Character): `#gag`, `#highlight`, `#show`/`#print`, `#route`, `#sound`, `#action`;
   - **destinations**: the one answer per line: kept out or not; its style; the places it goes (log, transcript, combat,
     comms, group, info, notice, banner, change, alert, frame, status) and its sound; and, for an `#action`, the rule that
     fired with its captures.
   The built-in core runs it in-process; a separate MMapper runs the same library: one behaviour.
2. **One rule syntax, the client language's.** Every rule is a client-language line (powwow patterns, ADR 0148, 0156),
   compiled by the engine to its stored form. MMapper's 1740 Log rules become a shipped rule file in that syntax by a
   one-time conversion (the template words <N> <O> <Q> <#> `*` map to powwow's), and the Highlights' highlights.txt becomes
   `#highlight` lines in the player's own files, once (as gags.txt was, ADR 0156). New: `#highlight`, `#route`, `#sound`;
   `#print` is `#show`.
3. **One catalogue of MUME's messages.** The data collected so far (affects.json, effect_timings.json, message_places.json,
   action_rules.json's outcome lines, data/combat, rules.json's notes, the game-messages census) becomes one catalogue in
   indemma-libs: each message's words, class, phase and its default destinations and sound. The readers keep code only where
   a line is parsed into fields (a fight's blow, a shop's list); plain recognition is catalogue data.
4. **The client only runs and shows.** The client language sends its rule layers to the engine (over the frontend
   protocol, in-process or over the WebSocket alike) and receives, per line, the engine's answer; it runs an action's
   commands (aliases, variables and MUME sends stay the client's, ADR 0156's bounds), and its views subscribe to
   destinations. No view and no client script matches MUME's words.
5. **Sound is a destination.** `#sound NAME` and the catalogue's defaults name sounds of data/audio/sound_catalogue.json; a
   level gained, a spell landing or failing may sound. This supersedes ADR 0184's "no sound"; the rest of 0184 (one place
   table, nothing shown twice, a continuing message updates in place) becomes the catalogue's default destinations.
6. **One writer each** (ADR 0212): rows in docs/contracts/facts.json for "what a MUME line is" (the engine's recognise),
   "whether and how a line is shown, where and with what sound" (the engine's destinations) and "the player's line rules"
   (the client language's files), with every copy it replaces named and deleted by its step.

## Why
The user's words: one central library for removing, categorizing, routing and highlighting, the data united, with the
modern UI in mind; the home in indemma-libs so the built-in core and MMapper behave alike.

## Consequences
- Steps, each landing on its own, each deleting what it replaces (AGENTS.md principle 1, ADR 0212):
  1. The engine and the rule syntax in mumeproto, with MMapper's Log rules converted; ImportantLog ranks through it.
     Deleted: LogRules' own matcher and template form.
  2. The Highlights into the engine (`#highlight`). Deleted: HighlightList, LineRuleList, Indemma's native/gags and its
     GDScript twin, highlights.txt after migration.
  3. `#gag` and `#action` matching into the engine; the client runs what fired. Deleted: CommandEngine's per-line matching
     (hear(), gag_of(); PERF.49 goes with it).
  4. Destinations: `#route`, the catalogue's defaults; MessagePlaces folded in. Deleted: message_places.json as a separate
     router, the console's own tab copies.
  5. The catalogue: the collected data united; readers' plain recognition moves to data. Deleted: the duplicate tables.
  6. Sound: the audio bus and the sounds of the catalogue (the sounds are assets: their own request rows).
- Supersedes: ADR 0001's "MMapper's Log ranking stays for now" and its client-side Highlight engine; ADR 0184's "no sound".
  ADR 0156 (an action may send; #gag is an action) stands.
- Open for the user: (a) the shipped defaults for sound (on or off at first start); (b) whether MMapper's own GUI keeps its
  Log window on the same engine (it would, being the same library) or drops it.
- Price (rough, one session, no worker unless a step is plain): step 1 1.5 days, 2 0.5, 3 1, 4 1, 5 1-2, 6 0.5 plus the sound
  assets; about 5-7 session days.

## Alternatives considered
- The engine in the client (MMapper sends raw lines and typed events only): simpler for UI work, but a separate MMapper
  would lose its ranking; the user chose indemma-libs.

## Sources
FEAT.456; <storage>/line-engine-1202/study.md; ADR 0001, 0148, 0156, 0184, 0212; indemma-libs mumeproto/resources/log/rules.json,
mumeproto/src/mumeproto/LogRules.h, mumetext/src/mumetext/LineTags.h; src/runtime/hud/command_engine.gd, output_zones.gd,
src/runtime/session/gags/, src/runtime/session/important_log.gd; data/ui (affects, effect_timings, message_places,
action_rules), data/audio/sound_catalogue.json.
