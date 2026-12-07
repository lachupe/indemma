# 0213 — One line engine: every MUME line is recognised, ruled and routed once, in indemma-libs
Status: accepted (the user, 2026-12-02: "Otherwise - agree", with the answers below); the order of its steps amended by ADR 0277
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

The user's answers to the proposal (2026-12-02):
> How do we handle system stuff? Built-ins? Allow multiple actions triggering? How to avoid cycles or loops?
> Is it a smart idea to link sound notifications to this system? What was the plan of the actual sounds system proposal?
> We shall also use exactly the same keys names, at least the base.
> We should be careful and consistent with our additions to the commands.
> Otherwise - agree

> I guess it makes sense to first create the language handler (all in C++?) And then migrate all of the line engines and
> highlights to it. Though with careful consideration which lines go in and which dont. There was a lot of spam and
> duplications and stuff like "Bashes you" vs "Bashed someone". as two separate lines, which is not always necessary

## Context
The study (FEAT.456; <storage>/line-engine-1202/study.md) found five pattern forms reading the same lines: mumetext's C++ readers,
mumeproto's 1740 Log rules (templates, regexes, tags, `when`), the client's #action/#gag (powwow patterns, ADR 0156), the
Highlights (GagRule regexes on ADR 0001's native index) and ActionModel's outcome rows; four vocabularies for what a line is (line
tags, Log priorities, MessagePlaces classes, Highlight levels); three routers (the Log's log/screen route, #show zones,
MessagePlaces, ADR 0184); two homes for the player's rules (MMapper's user Log rules, the client's rules folder); and the
collected data in five places. Nothing plays a sound.

## Decision
1. **One engine, in indemma-libs.** A `LineEngine` (mumeproto, C++, Qt Core only; the matcher core plain C++17) takes every
   chunk of MUME's once, at the go-ahead (per chunk, not at the prompt window's close), after mumetext's readers have tagged
   it, with each line's colour and bold runs and the prompt split (LineStart's job moves here), and does three things in order.
   Its matcher: an Aho-Corasick automaton over each rule's longest literal (one for the shipped rules, one for the player's)
   as prefilter, then a segment verifier that returns capture offsets; a regex only for `re:` rules, on QRegularExpression;
   step budgets so no rule can stall the core. Measured (FEAT.456, the Fable study): 0.5 us a line over 1999 real rules and
   3345 lines, the same at 9563 rules, 0 wrong against PCRE2; RE2::Set 327 lines/s and 231 MB, no captures; a word trie
   and today's rarest-word index 8-10 us. ADR 0001's index is not moved (Godot's RegEx; its first-word bucket cannot hold
   the 873 templates that start with a hole), and Indemma's native/gags goes with the Highlights' step:
   - **recognise**: what the line is: the readers' tags and typed event (Combat.Event, Char.Affects, Char.Level, ...), and
     a message of the shipped catalogue (item 3) with its class (spell, boon, trouble, level, comm, ...) and phase;
   - **the player's rules**: the layers in the order the client language lays them (shipped < presets < Core's includes <
     Core < Character's includes < Character): `#gag`, `#highlight`, `#substitute`, `#route`, `#sound`, `#action`;
   - **destinations**: the one answer per line: kept out or not; its style; the places it goes (log, transcript, combat,
     comms, group, info, notice, banner, change, alert, frame, status) and its sound; and, for an `#action`, the rule that
     fired with its captures.
   The built-in core runs it in-process; a separate MMapper runs the same library: one behaviour.
2. **One rule record, Mudlet's shape; tt++ patterns, not powwow's** (the user, 2026-12-02: "There is no need to repeat
   powwow patterns, take a look at mumecockpit or mudlet too"). A rule is a record: name, group path, enabled, order,
   one or more patterns each of a kind (text, begin of line, exact, `re:` regex with named groups, colour, prompt), and
   fields: gag, highlight style, substitute, routes, sound, commands. Text patterns are tt++'s, as MUME Cockpit and
   webcockpit write them: `%1`-`%99`, `%*` `%+` `%?`, `%d` `%w` `%s` `%S`, ranges `%+1..d`, `%!X` not stored, `%i`, `^` `$`,
   `{regex}`. The console form is tt++'s (ADR 0214 owns the language) (`#action {pattern} {commands} {priority}`, `#gag`, `#highlight`, `#substitute`,
   plus `#route` and `#sound`); the UI edits the same record, groups as a tree (Mudlet). The engine parses the layer text
   itself (one path for the console, the UI and a text editor), and an action's commands are opaque to it. Every matching
   action fires (fan-out, as Mudlet and webcockpit; MUME Cockpit's ADR 0115 shows single-fire letting a loose player rule
   silently beat a shipped one); the line's fields (gag, style, substitute, routes, sound) are decided by layer, then
   order, and `Lines.Explain` names the winner. Gag, substitute and highlight change the displayed copy only: the
   Transcript and every typed event see MUME's line. Shipped data are catalogue rows in the same pattern language
   (plus rank, route, sound, class columns): MMapper's 1740 Log rules convert into rows. The client's powwow rule files
   (ADR 0156) and the Highlights' highlights.txt convert once into the new form; no powwow parser stays. Later steps,
   not the first: multi-line AND rules and chains (Mudlet), import of tt++ and Mudlet profiles.
3. **One catalogue of MUME's messages.** The data collected so far (affects.json, effect_timings.json, message_places.json,
   action_rules.json's outcome lines, data/combat, rules.json's notes, the game-messages census) becomes one catalogue in
   indemma-libs: each message's words, class, phase and its default destinations and sound. The readers keep code only where
   a line is parsed into fields (a fight's blow, a shop's list); plain recognition is catalogue data.
4. **The client only runs and shows.** The client language writes the rule file first, then sends the whole layer to the
   engine (`Lines.SetLayer`, over the frontend protocol, in-process or over the WebSocket alike; switching a rule or a group
   on or off is a bit, no rebuild; the player's automaton is rebuilt per edit, the shipped one once), and receives, per
   line, the engine's answer; `Lines.Explain` says every rule that matched a line and which won each field. The client runs
   an action's commands (aliases, variables and MUME sends stay the client's, ADR 0156's bounds), and its views subscribe
   to destinations. No view and no client script matches MUME's words. The web export only talks to a core over a
   WebSocket: no wasm build of the engine, and the GDScript twin is deleted with no replacement.
5. **The destinations are a data table.** Sinks of four behaviours (stream: log, comms, combat, group, info; toast: notice,
   banner, change, alert; state: frame, status; audio), with exclusivity groups, so the engine itself keeps "nothing shown
   twice" (ADR 0184). The Transcript is not a sink: it always has every line. `#gag` is `#route =-log`; a declarative
   `#route PATTERN=SINK TEXT` replaces the shipped `#action ...=#show ...` lines.
6. **Sound: the line engine names, the sound engine plays** (the user asked whether linking sound here is wise). FEAT.454
   owns sound: its SoundEngine, buses, priorities and data/audio/sound_catalogue.json, and its NotifySounds plays most
   notices from typed events (Combat.Event, Char.Level, affects), never from text. The line engine adds only two things:
   a catalogue message's class (level, spell up, spell down, ...) as an event NotifySounds may map to a sound id in
   sound_catalogue.json (the one table of which sound plays), and a player's own `#sound {pattern} {id}` rule. No
   sound defaults in the line catalogue. Sound at first start is FEAT.454's setting. This supersedes ADR 0184's "no
   sound"; the rest of 0184 becomes the catalogue's default destinations.
7. **One writer each** (ADR 0212): rows in docs/contracts/facts.json for "what a MUME line is" (the engine's recognise),
   "whether and how a line is shown, where and with what sound" (the engine's destinations) and "the player's line rules"
   (the client language's files), with every copy it replaces named and deleted by its step.

8. **Built-ins, many actions, no loops.**
   - Built-ins: the readers (combat, affects, prompt, room) are C++ recognisers, not rules, and no player rule can
     switch them off; a gag hides the shown copy only. Shipped rules (catalogue rows, routes, highlights) are a
     read-only layer, never written into a player's file (webcockpit's system store); a player switches a shipped
     class off or routes it elsewhere with their own rule, and `Lines.Explain` says which won.
   - Every matching action fires, in layer then file order (Mudlet, webcockpit); the line's fields (gag, style,
     substitute, routes, sound) take the first winner by layer, then priority, then order.
   - Loops cannot form: (1) only MUME's lines are matched; the client's own output (`#showme`, echoes, an action's
     printed text) never re-enters the matcher; (2) an alias expands at most 16 deep and an action's commands are run
     once per line; (3) a rule that fires more than 20 times in one second is switched off and named in the Info tab;
     (4) an action's sends to MUME are capped per second (a spam guard that also keeps within MUME's rules); (5) step
     budgets on the matcher (item 1).
9. **The order of work** (the user): the language handler first, in C++ (ADR 0214), then the Log rules, the highlights
   and the client's actions and gags move onto it. Each step decides which lines go in: the catalogue holds one message
   per meaning with its roles (who did it, to whom: "X bashes you" and "You bashed X" are one message `bash` with actor
   and target), not one row per wording; spam and duplicates are merged or dropped in the catalogue audit (step 5).

## Why
The user's words: one central library for removing, categorizing, routing and highlighting, the data united, with the
modern UI in mind; the home in indemma-libs so the built-in core and MMapper behave alike.

## Consequences
- Steps, each landing on its own, each deleting what it replaces (AGENTS.md principle 1, ADR 0212):
  1. The engine and the pattern language in mumeproto, with MMapper's Log rules converted to catalogue rows; ImportantLog
     ranks through it. Before LogRules' matcher is deleted, a parity test: the old classify() and the new engine give the
     same rule per line over LogLinesData.h and the 1740 rules. The engine's input (LineFacts) gains the colour runs and the
     prompt split. Deleted: LogRules' own matcher and template form.
  2. The Highlights into the engine (`#highlight`). Deleted: HighlightList, LineRuleList, Indemma's native/gags and its
     GDScript twin, highlights.txt after migration.
  3. `#gag`, `#action` and `#substitute` matching into the engine; the client runs what fired; the client's rule files
     convert once from powwow to the tt++ form. Deleted: CommandEngine's per-line matching (hear(), gag_of(); PERF.49 goes
     with it) and the powwow pattern parser.
  4. Destinations: `#route`, the catalogue's defaults; MessagePlaces folded in. Deleted: message_places.json as a separate
     router, the console's own tab copies.
  5. The catalogue: the collected data united; readers' plain recognition moves to data. Deleted: the duplicate tables.
  6. Sound: NotifySounds (FEAT.454) maps the catalogue's classes to sound ids; `#sound` rules.
- Supersedes: ADR 0001's "MMapper's Log ranking stays for now" and its client-side Highlight engine; ADR 0184's "no sound".
  ADR 0156's powwow patterns (its rule that an action may send stands). ADR 0156's "#gag is an action" gives way to item 5.
- Sound at first start: FEAT.454's question. MMapper's own GUI keeps its Log window on the same engine (it is the same
  library); dropping it is a later call.
- Price (rough, one session, no worker unless a step is plain): step 1 1.5 days, 2 0.5, 3 1.5, 4 1, 5 1-2, 6 0.5 plus the sound
  assets; about 5.5-7.5 session days.

## Alternatives considered
- Matchers, measured: RE2::Set (does not compile at its default memory budget; 327 lines/s at 256 MB, ids only), a word trie
  with wildcard nodes and a rarest-word index (8-10 us a line: substring patterns and regexes fall to the every-line list),
  PCRE2 JIT on every rule (152 us a line). Hyperscan/Vectorscan: not measured (no captures, no incremental add, a heavy
  build on Windows).
- Keeping powwow patterns (`$1`, `&1`, ADR 0156): the user, 2026-12-02, no; the two modern clients MUME players use
  (Mudlet, MUME Cockpit) are the model. Mudlet's Lua bodies in the engine: no; commands stay the client's.
- The engine in the client (MMapper sends raw lines and typed events only): simpler for UI work, but a separate MMapper
  would lose its ranking; the user chose indemma-libs.

## Sources
FEAT.456; <storage>/line-engine-1202/study.md; the Fable study and its benchmark, <storage>/line-engine-1202/fable-matcher.md and
<storage>/line-engine-1202/fable/ (Hyperscan/Vectorscan not measured: judged unneeded, no captures, no incremental add); ADR 0001, 0148, 0156, 0184, 0212; indemma-libs mumeproto/resources/log/rules.json,
mumeproto/src/mumeproto/LogRules.h, mumetext/src/mumetext/LineTags.h; src/runtime/hud/command_engine.gd, output_zones.gd,
src/runtime/session/gags/, src/runtime/session/important_log.gd; data/ui (affects, effect_timings, message_places,
action_rules), data/audio/sound_catalogue.json; Mudlet and MUME Cockpit/webcockpit, read from source:
<storage>/line-engine-1202/modern-clients.md.
