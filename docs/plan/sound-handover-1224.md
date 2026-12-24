# Where the sound track stands (2026-12-24, late evening): read this first

**Everything the user had to choose is chosen.** All verdicts, word for word: `storage/sounds-1222/special/verdicts-1224.md`.

1. **Handed over, waiting to land** (board message 8f884dec8324): the game `feat/special-attack-sounds-1224` @ 5a766bb330 and
   the library `feat/special-attacks-1224` @ 239259ceb3 (lands first; the game core is rebuilt from it, MMapper's
   `external/indemma-libs` pin follows). Pack pushed. Never amend either. After landing FEAT.550, FEAT.551 and FEAT.584 go back
   to open. Library tests to be rerun once arch is free.
2. **Built, not handed over: spell sounds** `feat/spell-sounds-1224` @ 7739b8e7dd in the worktree `mume3d-sound`, on top of 1.
   A spell plays one sound when it lands; lost armour, shield and sanctuary sound too. Sounds come from
   `tools/sound_spells.py` (bit-identical to the takes the user chose). Brief: `special/spells-brief.md`; worker's log:
   `special/spells-build.md`. Done: Python tests. **Still to do, in this order:**
   - a fresh Sonnet review (no Opus or Fable: the user's token order of 12-24), above all of the timing in
     `spell_sounds.gd` and `combat_blows.gd`, a missed blow and a refreshed blessing being silent;
   - once no bake holds arch: the Godot smokes `spell_sounds_smoke`, `spell_shots_smoke` (edited without a run),
     `fight_sounds`, `reactions`; the carrier checks in `spell_sounds_smoke` probably need the new rule;
   - push the `sounds` pack and record it in `data/store.json`; `tools/quick_gate.sh --landing`; hand over after 1 landed.
3. **Tell the user when the spells can be heard in the game.** Nobody has heard the new sounds there yet.
4. Decided: the player names in the public library stay ("keep them"); do not ask again. The healing spells play both chosen
   lines in turn unless the user names one.
5. The user's speakers play little below 150 Hz: check low sounds through a 200 Hz high-pass.
6. Later: heavy-hurt cries, other players' voices, affect tones, own door locking (MMapper), a better mount recording, one false
   splash at login into deep water; FEAT.553 and FEAT.564 close once heard in the game.

Listening page: private artifact bd178404-ddef-4200-a5d3-3ac3677158e1, built by `storage/sounds-1222/page14.py`.

---

---
status: current
checked: 2026-12-24
---
# Sound: handover of the main session, 2026-12-24

For the session that takes the Sound track next. The user, 2026-12-24: "Make sure to update all tickets and the track, write
handover". Plan and gaps: [sound.md](sound.md). `<storage>` and `<keep>` lie on the test machine.

## Where it stands

Nothing is in work, no branch is waiting, no question waits for the user. The user's order of 2026-12-24 is to spend less and
start no new tickets: **begin nothing below without the user's word.**

On main since 2026-12-23, not yet heard by anyone in the running game:

| Landed | What the player hears |
|---|---|
| `9753d43f8f` | items, coins, doors by kind, eating and drinking, level gained, thunder, snow, indoor tone, places (barracks, guild, graveyard, docks) |
| `2a4e1e1af6` | creatures cry when they notice you and now and then when idle; an arrow in flight |
| `d651911cf1` | iron gate shutting, portcullis, stable, frogs, owl, scratching, wolf; troll and wolf notice; troll, bear and undead idle; an arrow striking; the scream in a deathtrap |
| `900254082d` | nothing heard: the audio code holds no game text again (FIX.1593) |
| `80d5387e17` | three more arrow strikes and a longer stable, made with a sound model |

The user judged every take on a listening page in five rounds; the words are verbatim in [FEAT.550](../tasks/backlog/features/FEAT.550.md).

## What is open, in the order proposed to the user

1. **Special attacks** ([FEAT.551](../tasks/backlog/features/FEAT.551.md) creatures: breath, sting, web, roar, trample, howl, drain;
   [FEAT.584](../tasks/backlog/features/FEAT.584.md) skills). The biggest piece. The creatures' attacks have no typed events: they come
   first, in mumetext (indemma-libs), then the sounds. Asked of the user 2026-12-24, not answered.
2. **Your own locking of a door** ([FEAT.550](../tasks/backlog/features/FEAT.550.md)) is silent; the user accepted that for now. `MMapper.Room.Door`
   sends the same state for a door only found locked. MMapper's RoomDoors must mark the player's own *click* first. FEAT.735 (what
   happens to doors) touches the same package.
3. **Smaller gaps.** FEAT.584: an arrow on mail, a missed arrow in earth or wood, sneak's start, a kick's own thud. FEAT.550: mounting,
   climbing, a splash into deep water, affects taking hold and wearing off. FEAT.551: heavy-hurt cries, other players' voices.
4. **Hear it in the game.** [FEAT.553](../tasks/backlog/features/FEAT.553.md) and [FEAT.564](../tasks/backlog/features/FEAT.564.md) have all their
   recordings and can close once the user has heard them. Listen for the arrow's thud meeting the hit and for the hoof knocks in the
   last 20 s of the stable, which are the loudest part of it.

**Unproven.** The deathtrap scream plays only if MUME has confirmed the room and our map marks it a deathtrap when the death arrives.
41 of the 70 marked rooms have no MUME id and will probably stay silent. No recorded deathtrap death exists to check the order.

## How the user wants it

- The user works from the web, not at the test machine: sounds to judge go on the listening page, never as a path.
  Page: https://claude.ai/artifact/QMHxbnpnBazSXj2R7SKth6 (private to the user; update the same page).
- "keep, 1, 2" keeps those takes and drops the rest. Unmarked is keep.
- What fell: synthetic or plastic sounds, creatures "like a cat", loud or "creepy" loops, single noises that recur in a loop, and
  sound pressure in the snow. Play takes on the page as loud as in the game.
- "The whole mix was fine": leave the levels between channels alone. "dwarf halls are city". The scream is "ONLY deathtrap death".
- Freesound previews are allowed ("Yes whatever you need"), CC0 only. Workers yes, Sonnet where it fits.

## Making a sound

1. Source into `<keep>/audio-libraries`, a line in its `SOURCES.md` (page, author, licence read on the page). Found and not used yet:
   `<storage>/sounds-1222/recordings-found.md`; parked takes: `<storage>/sounds-1222/candidates-1224/`.
2. A recipe in `tools/sound_loops.py`, then `--only=NAME,...`. Without `--only` it makes every file anew: do not.
3. Row in `data/audio/sound_catalogue.json` (`variants` is the number of files), event in `data/config/system/reactions.txt`, its line in
   `tests/fixtures/reactions_census.json`, a row in `assets/sounds/LICENSE.md`.
4. The page: `<storage>/sounds-1222/page6.py` is the newest builder. Give each page a new `KEY`, or old marks come back.
5. After the verdicts: `tools/store.sh push --only=sounds`, commit `data/store.json`, then review, gate and hand over.

**Traps, each met once.**

- `tools/worktree_setup.sh` and `run_all.sh` (which calls it) put the stored pack back over new takes and over `LICENSE.md`. Push the pack
  first, and after the push compare the stored files with yours. One upload held the old stable for this reason.
- The rented machine refuses a branch whose `data/store.json` names a pack it lacks: gate sound branches on the test machine.
- The gate does not pick `tests/test_audio_no_game_text.py` for `src/runtime/audio`: run it by hand.
- A place or bed plays only its first file; several files work for one-shots. Blend a second loop into the first.
- An arrow strike must have its thud 0.3 s in (`FightSounds.LAND_FLIGHT`).

## The sound model

Stable Audio Open 1.0, at `<storage>/sound-gen/stable-audio-open-1.0` and on the rented machine under `/workspace/models`. Run it with
`rented.sh shots shots/sound-model-1223 /workspace/sound/bin/python sao_trial.py '$OUT'` (that branch never lands). The kept takes, prompts,
seeds and script are in `<keep>/audio-libraries/made/stable-audio-open`.

Of 18 takes the user kept 4 and called 2 okayish. Arrows on mail had "too little impact". Several takes were distorted: part of it was the
script writing samples above full scale, so lower the level before writing; one distorted take was not clipped at all. It cannot
do realistic voices. Use it only where no free recording is found.

Its outputs are the user's own but not CC0: a free game may use them, selling needs a registration with Stability AI first.
`assets/sounds/LICENSE.md` and `data/asset-provenance.json` name them.

## Left on the machine

Checkout `mume3d-sound`, clean, on `feat/sound-model-takes-1224` (landed): free to reuse or remove. Reviews, logs and pages:
`<storage>/sounds-1222`.
