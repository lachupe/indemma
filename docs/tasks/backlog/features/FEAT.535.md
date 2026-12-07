---
id: "FEAT.535"
kind: "feature"
status: "needs-verification"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
landed: "1ae320bef47e 2026-12-06"
stage: "shots"
prove_by: "audio_command_smoke,test_audio_no_game_text.py"
branch: "feat/audio-commands-535"
stage_note: "landed 2026-12-06; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FEAT.535 — Sound commands: #audio to play, loop, stop and list sounds and set each bus's volume and mute; sounds start from typed events only
## Goal and scope

Parent: [FEAT.454](FEAT.454.md). The user, 2026-12-06, to the Sound and the Spells and skills sessions (verbatim): "Also, both
sessions need to remember that sounds and casts work over the text incoming, parsing and built in client. We need proper
command support for starting and controlling sounds".

1. **Driven by parsed input, never by a line in sound code.** Every sound starts from an event the readers or the one line
   engine already give (ADR 0213 decision 6): typed packages (Combat.Event, affects, Char), FxPlayer's `sounded` cues
   (FEAT.532), a catalogue message's class, or a player's rule. No MUME words in src/runtime/audio/; a new line goes to
   the readers or the line catalogue. A ratchet holds it (no regex or MUME text in the audio folder).
2. **Rules**: `#sound {PATTERN} {ID}` (ADR 0213) is built inside FEAT.456 step 6 with the line engine, not here: building it
   into CommandEngine.hear() would add to the path ADR 0213 deletes. Event rules: FEAT.541.
3. **Commands** (the console and `#action` bodies): play a sound once or looped, stop one or all, list and preview the
   catalogue, set a bus's volume, mute and unmute (the same SoundSettings the strip and Settings > Sound use), all in
   the one command registry (ADR 0148) with help pages, brace form per ADR 0214.
4. A player's own sound files later (FEAT.454 step 6: "Not at the beginning at least").

Fact and owner: sound.mix (volume and mute through SoundSettings, owner SoundMix.levels) and what plays (SoundEngine); new: sound.command (what `#audio` does), owner the `#audio` handler on the command registry (CommandRunner.add)

## Acceptance

- `#audio {play} {note.hungry}` plays the catalogue's sound; `#audio {volume} {music} {60}` and `#audio {mute} {all}` change the
  values the strip and the Sound tab show; `#action {...} {#audio {play} {ID}}` plays on a line today.
- No MUME text or pattern in src/runtime/audio/ (ratchet at 0); every command in the registry with help.

## Validation

Rule tests on made lines and commands; quick_gate.

## Decisions and evidence

ADR 0213 decision 6 (the line engine names, the sound engine plays), ADR 0214 (tt++ form; an Indemma verb only where tt++ and Mudlet have none: Mudlet has playSoundFile/stopSounds/playMusicFile/stopMusic as functions, tt++ no sound verb).

## Decisions

- The verb is `#audio` (Fable's sound review 3, D: `#sounds` beside the rule `#sound` is a trap); subcommands play, loop,
  stop, list, volume, mute, unmute; looped sounds from commands at most 4, catalogue ids only (review 3, open questions,
  recommended; Fable decides while the user is away).
- The "no MUME text in src/runtime/audio/" ratchet moves to FEAT.528's engine (added with FEAT.529's branch).

## Handoff / resume

Updated: 2026-12-06 CET
Commit: none
Implemented: nothing
Validation: none
Next action: build `#audio` after FEAT.529 (the music gives it something to play)
Blockers / unverified: none for `#audio`; the `#sound` rule waits for FEAT.456

Slice 1 (2026-12-06, branch feat/audio-commands-535, on FEAT.530's branch): `#audio` built. Fact sound.command, owner
src/runtime/app/audio_command.gd:run (AudioCommand, registered as `audio` in CommandRunner, group Sound: `#help sound`
lists each subcommand). Playing goes through CommandVoices (src/runtime/audio/command_voices.gd, a child of
SoundEngine; its voices from stream_voice(), the catalogue's bus via SoundCatalogue.bus_of, 2d; loops at most
CommandVoices.LOOPS = 4; all stopped at the link's end through SoundEngine.forget()). Volume and mute through
SoundSettings.set_value, so the strip and Settings > Sound follow at once. Arguments in brace or bare form
(CommandEngine.arguments). Guard: tests/audio_command_smoke.gd. Unverified: the user's try in a live game; the
acceptance example `note.hungry` has no file yet (status wanted), so it answers "no sound file yet" until one is chosen.
