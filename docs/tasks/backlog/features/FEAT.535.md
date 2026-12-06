---
id: "FEAT.535"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Sound"
---

# FEAT.535 — Sound commands: #sound rules on the one line engine and the player's commands to play, stop, loop, list sounds and set each bus's volume and mute
## Goal and scope

Parent: [FEAT.454](FEAT.454.md). The user, 2026-12-06, to the Sound and the Spells and skills sessions (verbatim): "Also, both
sessions need to remember that sounds and casts work over the text incoming, parsing and built in client. We need proper
command support for starting and controlling sounds".

1. **Driven by parsed input, never by a line in sound code.** Every sound starts from an event the readers or the one line
   engine already give (ADR 0213 decision 6): typed packages (Combat.Event, affects, Char), FxPlayer's `sounded` cues
   (FEAT.532), a catalogue message's class, or a player's rule. No MUME words in src/runtime/audio/; a new line goes to
   the readers or the line catalogue. A ratchet holds it (no regex or MUME text in the audio folder).
2. **Rules**: `#sound {PATTERN} {ID}` as ADR 0213 names it: a line rule field on the one engine, in the player's layer files,
   with its `#unsound` form, edited in the rules editor like the other fields.
3. **Commands** (the console and `#action` bodies): play a sound once or looped, stop one or all, list and preview the
   catalogue, set a bus's volume, mute and unmute (the same SoundSettings the strip and Settings > Sound use), all in
   the one command registry (ADR 0148) with help pages, brace form per ADR 0214.
4. A player's own sound files later (FEAT.454 step 6: "Not at the beginning at least").

Fact and owner: sound.mix (SoundSettings, for volume and mute commands) and sound.world_source (what plays); new: sound.rule (a line's sound from a player's rule), owner the line engine's destinations (ADR 0213), read by NotifySounds" adds the row>

## Acceptance

- A player's `#action {You feel very hungry.} {#sound play note.hunger}` or `#sound {You feel very hungry.} {note.hunger}` plays
  the sound; the commands change the same values the strip and the Sound tab show.
- No MUME text or pattern in src/runtime/audio/ (ratchet at 0); every command in the registry with help.

## Validation

Rule tests on made lines and commands; quick_gate.

## Decisions and evidence

ADR 0213 decision 6 (the line engine names, the sound engine plays), ADR 0214 (tt++ form; an Indemma verb only where tt++ and Mudlet have none: Mudlet has playSoundFile/stopSounds/playMusicFile/stopMusic as functions, tt++ no sound verb).

## Question for the user

How the control commands are spelled (ADR 0214: "careful and consistent"). `#sound {PATTERN} {ID}` is the rule (ADR 0213), so
the commands need their own words. Recommended: one verb `#sounds` with subcommands, read like tt++'s `#class {NAME} {open}`:
`#sounds {play} {ID}`, `#sounds {loop} {ID}`, `#sounds {stop} {ID|all}`, `#sounds {list} {PREFIX}`, `#sounds {volume} {BUS} {0-100}`,
`#sounds {mute|unmute} {BUS|all}`. Other: Mudlet's names as verbs (`#playsound`, `#stopsounds`, `#playmusic`, `#stopmusic`).

## Handoff / resume

Updated: 2026-12-06 CET
Commit: none
Implemented: nothing
Validation: none
Next action: after FEAT.532's first sounds; ask the question when it starts
Blockers / unverified: the line engine's rule fields (FEAT.456)
