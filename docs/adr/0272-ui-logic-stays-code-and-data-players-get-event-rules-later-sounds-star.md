# 0272 — UI logic stays code and data; players get event rules later; sounds start from typed events and the #audio command
Status: accepted
Date: 2026-12-06   Decided by: the user, on Fable's review (sound review 3, section E)
Tags: architecture, audio, client, input   Tickets: FEAT.454, FEAT.532, FEAT.535, FEAT.456, FEAT.457

## The user's words
> Also, both sessions need to remember that sounds and casts work over the text incoming, parsing and built in client. We need proper command support for starting and controlling sounds

> Possibly we need scripts written in built in language that say what happens when gmcp commands or events arrive?
> i.e. the whole UI logic should actually not be gdscripts, but internal engine scripts in our commands language

> Let fable review this. probably a bad idea right now?

Asked whether to record Fable's verdict, the user chose "Record as reviewed".

## Context
MUME's GMCP carries state (vitals, room, occupants, group, sun and moon, channel speech) and reaches the client under
MUME's names. Everything a sound or a cast effect needs (blows, casts, spells, affects, hunger, doors, thunder) is text,
read once by mumetext in indemma-libs and sent on as typed MMapper.* events. A GMCP-only fact never becomes a line, so
no `#action` can react to it. The review: <storage>/ui/sound-review-fable-3.md.

## Decision
1. **Shipped behaviour stays typed code plus data tables.** Routing, notices, highlights and sounds are decided by
   GDScript owners reading data (the line catalogue of ADR 0213, the sound catalogue), never by shipped scripts in the
   command language. The whole UI in the command language: never.
2. **Players get event rules later.** A rule that wakes on a typed event or a GMCP package (tt++'s `#event`) is a later
   step of the client language (FEAT.457), after the line engine (FEAT.456), with the language's conditionals. `#event`
   is reserved for it now.
3. **Sounds start from typed events, never from text.** Each built-in sound names the one source event it plays on (an
   `on` column in data/audio/sound_catalogue.json, read by one mapper); no MUME words or patterns in src/runtime/audio/
   (a ratchet at 0). A sound with no typed source yet gets a message class in the line catalogue in indemma-libs.
4. **Players control sounds with `#audio`** (play, loop, stop, list, volume, mute, unmute) on the command registry,
   now; the `#sound {PATTERN} {ID}` rule of ADR 0213 comes with the line engine.

## Consequences
- FEAT.535 splits: `#audio` now; the `#sound` rule inside FEAT.456; `#event` rules a later ticket under FEAT.457.
- Spell and cast sounds hang off one cue signal from FxPlayer's cue record, emitted whether or not anything is drawn;
  blows stay on the blow signals (FEAT.532).
