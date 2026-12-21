# 0302 — The client language stays powwow form; one line engine in the libraries; config in four layers on disk
Status: accepted (the direction: the user; the design: Fable, the user may overturn any item)
Date: 2026-12-09   Decided by: the user (items 1-3, 8); Fable, on the user's "There i leave the design to you" (items 4-7, 9-10)
Tags: input, ui, log, architecture, client   Tickets: FEAT.456, FEAT.457, FEAT.541, FEAT.545, FEAT.546, FEAT.547, FEAT.548, FEAT.549, FEAT.575, FEAT.576, FEAT.577, FEAT.578, FEAT.579, FEAT.580

## The user's words
2026-12-09, first message:
> probably stick to a bit more minimalistic client for now

> I am not sure I like tintin syntax, i prefer powwow's

> we need configs for all of this - gags, log levels, highlights, editable, i think. a folder on the disk, where we put
> some basic and main configurations - possibly default built in system stuff (default key binds, may be some UI settings
> and placements), where we put the core profile and default aliases and bindings.

> we need place where users profiles and char configs land

> we need the initial "proposed by mr.Azazello" config, and a few additional variations for mage, warrior, troll etc

> As a cheat card, we offer gdscript support, somehow wired through command

2026-12-09, the answer to Fable's review of the tickets:
> Yes, I think we should drop transition to tt++, drop the mudlet rule idea. we have editors for players actions.

> I guess adjusting how mumecore is integrated also does not make much sense right now.

> Lets focus on the actual usability and setup then.

> Scripting support? Later i guess.

> move mume log, gag and highlight all into one and the same component - possibly in mumetext?
> There i leave the design to you.

> user can put anything on the slots - command, action, binding. THe slots themself have no bindings, bindings come with
> the element assigned. You can add a binding to the slot, though.
> Btw this provides mechanic - usually bindings have exact command.
> We can bind a slot and the exchange what the slot has and executes.

> Then, in the end, we need a proper manual and AI prompts for people to convert their configs into core + player config.

## Context
ADR 0214 (2026-12-02) moved the language to tt++ form with Mudlet's rule records. One week later the running language
is still powwow form in GDScript; the tt++ reader in indemma-libs and its binding landed and no game code calls them;
the conversion (FEAT.457 slice 3) never landed. Line rules live in four places (ADR 0277's context). The player's files
lie flat in Godot's user folder, the shipped ones inside the pack, the Highlights and the Log rules outside the layers.
The design in full: docs/tasks/client-language/design-1209.md.

## Decision
1. **The language keeps powwow's form** (`#alias NAME=COMMANDS`, `#bind KEY=COMMAND`, `#action >label PATTERN=COMMANDS`
   with `$1` and `&1`). The move to tt++ is dropped; the tt++ reader, its binding and its tests are deleted.
2. **No Mudlet rule records and no rule tree.** A rule is its line in a layer file; the editors the client has (Keys and
   aliases, Gags, Highlights) write those lines.
3. **mumecore's integration stays as it is**: in-process, polled on the main thread, packages in and lines out. No link
   thread and no native input now (ADR 0251 item 4 stands).
4. **The language grows only by powwow's own forms**: `#if (EXPR) COMMAND` with `#else`, `#in`/`#at` timers, `#mark`
   for a highlight, labels for switching. Added where powwow has nothing: `#event NAME=COMMANDS`. Not built:
   `#substitute`, `#math`, `#ticker`, `#class`, speedwalk.
5. **One line engine, in indemma-libs** (ADR 0213 item 1 stands, its home mumeproto beside the Log rules it replaces;
   mumetext keeps reading). It holds the shipped Log rules, the catalogue of MUME's messages with a kind id each, and
   the player's `#action`, `#gag` and `#mark` rules, and gives one answer per line. The client parses the layer files
   and hands the engine each rule's kind, pattern and fields; the library compiles powwow patterns and matches. This
   takes FEAT.456's line-engine steps off hold; the client-side pass of ADR 0277 item 1 is not built.
6. **Three stages, in this order, for every line**: recognise (the library: tags, typed event, kind id; never the
   player's), the shipped reaction by kind id (Log level, zone, colour, sound; a table the player overrides one id at a
   time), the player's rules. A player's rule always sees MUME's line as it came. Every matching `#action` and `#event`
   runs, in layer order; the line's fate (kept out, colour, zone, level, sound) has one answer and the later layer wins.
7. **Config is four layers, later wins: system < template < core < character.** System and the templates are shipped
   and replaced by every update; core and character are the player's and an update never writes them. A character names
   its template and is layered over it, not copied from it. On disk under the user folder: `config/system/` and
   `config/templates/<name>/` (a read-only mirror of what the release holds, rewritten at each update), `config/core/`,
   `config/characters/<name>/`, `config/include/`. The Highlights and the Log rules move into these layers.
8. **Slots.** A cell holds a command, an alias, a skill or an action's switch. The system layer binds no key to a slot;
   a template may (`#bind F1=#slot 1`). A key bound to a slot runs whatever stands there; a cell shows the key of what
   it holds when that has its own, else the slot's.
9. **Templates shipped**: Mr. Azazello's as the recommended one, variations per class and one for a troll; the key
   presets become templates or include files.
10. **Scripting is later** (FEAT.580): GDScript from the player's own folder, off by default, never from a shared file.
    This overturns item 9 of Fable's client review ("never script files") on the user's word.
    Built 2026-12-21 when the user asked ("Implement builtin command to run godot script"): `#script NAME ARGS` and
    `#gd EXPRESSION`, `ClientScripts` the one owner. Only a line typed by hand or the setting switches scripts on; an
    include, an import or an AI reply that holds either verb loses that rule when it is read; a variable cannot bring
    one into a `#quick` button. Scripts stop with the link and send at most 20 lines a second together.

## Why
The user's words above. Powwow's form is what runs, what the user's own files are written in and what the shipped
files use, so keeping it costs a deletion; the line engine's matcher was measured at 0.5 us a line (ADR 0213), so it
holds no frame and needs no thread.

## Consequences
- Supersedes ADR 0214 whole. Amends ADR 0213: item 2's Mudlet record and tt++ patterns are replaced by items 1-2 here;
  its engine, catalogue, fan-out and bounds stand. Amends ADR 0277: its one store and one answer stand, the pass is
  built in the library at once (item 1 and 3 of 0277 fall together), its item 5 (a highlight colours the Log and the
  Transcript, a setting chooses) stands. ADR 0272 stands.
- FEAT.457 closes as superseded by this record; its remaining work is the deletion of item 1.
- FEAT.546 closes as superseded by FEAT.456.
- The order of work: design-1209.md, "Order".

## Sources
docs/tasks/client-language/design-1209.md; docs/tasks/client-language/spec.md; ADR 0148, 0156, 0159, 0213, 0214, 0251,
0272, 0277; <storage>/ui/client-review-fable.md.
