---
id: "FEAT.553"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.553 — Ambience stingers: a quiet steady bed per biome plus random single sounds by biome, time of day and season, placed in 3D
## Goal and scope

Parent: [FEAT.454](FEAT.454.md); follows FEAT.530 (beds) and FEAT.532 (the voice pool and spot placement).

The user, 2026-12-06 (verbatim): "bed.forest-dark is way too loud, i think too packed with strange noise. How do we do it? Do we have one 30seconds tracks cycled for each ambient bed? Or do we compose this of random ambient sounds fitting for the zone, time, time of the year? Like with some probability in caves the water drop is heard. With some other probability loud noise of rocks falling in the distance." Then: "Add the background bed and stingers idea as a ticket for next steps".

Today a bed is one looped file per kind of place (FEAT.530); a loop packed with distinct noises repeats audibly. Two layers instead:
1. **Bed:** a quiet, steady, near-featureless loop per biome (wind, room tone, distant leaves). The distinct sounds (creaks, rustles, a bird, a water drop, rocks falling far off) leave the loop.
2. **Stingers:** a data table per bed or biome of single sounds, each with a chance per minute, a minimum gap, a time-of-day filter (day, night), a season where the client knows one, weather filter, a level, and a placement (random bearing and distance, a spot voice from FEAT.532's pool, so it is directional). A cave drips often and drops rocks far away rarely. Stingers follow the bed that plays (room > subzone > biome, FEAT.530); the timing draws from one seeded clock passed in (testable), never from a MUME line.

Whether the client knows the time of year is unchecked: the season column stays unused until a reader gives it (a ticket, not a guess).

Fact and owner: new: sound.stinger (which stingers a bed has and when one fires), one owner in src/runtime/audio/ beside BedChoice; drawn check in the branch.



## Acceptance

- A bed's loop holds no single identifiable event; a stinger is a separate catalogue id with its own file and level.
- Over a long run in a made bed the stingers fire at their stated rate (a rule test with the clock and chance injected), never two within the gap, never more than the voice budget.
- A stinger comes from its bearing and distance in third and first person; night and weather filters hold.
- Every stinger and the layer have a switch in Settings > Sound (ambience channel) and `#audio`.

## Validation

Rule tests on made beds with an injected clock and chance; placement test; quick_gate; the user listens (FEAT.454).

## Decisions and evidence

The user's design question of 2026-12-06 answered by the Sound track lead: one loop per bed is what exists; the composed layering is the recommendation. Needs sound files (CC0 stingers) the user picks on the demo page. Depends on FEAT.532a (the pool). Level fitting of the beds themselves is FIX.965.

## Handoff / resume

Updated: 2026-12-08 CET
Commit: branch feat/bed-stingers-553 (slice 1; the hand-over names the SHA)
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: slice 1. A `stingers` field on a bed's catalogue entry (sound, every_s, gap_s, near, far, span_s, when,
gain_db); one owner, BedStingers.of() (src/runtime/audio/bed_stingers.gd), gives the rows of the bed that plays for the
daylight, and Stinger.wait() draws the next wait (gap plus an exponential share of every_s minus gap, so the mean is
every_s and no two come within the gap). BedPlayer.mix() puts them on its Mix; PointSounds plays them through its
existing call round and two call voices (one due table, one placement, one pool): a stinger is a call placed at a
random bearing near..far from the listener, faded in and out over its span for a looped file. No call starts while
ambience or all sound is off (SoundMix.ambience_off(), shared with BedPlayer). Content: bed.cave drips every ~30 s
(gap 12, 3-10 m, 5 s) and rockfall every ~180 s (gap 75, 14-24 m); bed.forest_dark creaking every ~70 s (gap 30,
5-10 m, 4 s). bed.mine plays bed.cave's file by its catalogue fallback and so its stingers; bed.tomb has its own file
and none. The forest_dark bed re-cut by measurement (windy_ambiance 54-148 s, lowpass 400; the commit message has the
numbers). Fact row sound.stinger.
Validation: tests/bed_stingers_smoke.gd (rate, gap, voices, mute, placement and left/right in third and first person,
none while the bed fades out, none in a bed with no rows), tests/test_bed_stingers.py (every row can sound),
point_sounds_smoke and bed_player_smoke still green; quick_gate on the branch.
Next action: the user listens (cave, a dark forest). Slice 2: rustles and a few birds for the dark forest, bats or a
far moan for tombs, night rows (owls) for forests, a weather column (WeatherState already says the sky; slice 1 has none);
short trimmed one-shot files for the drips and creaks instead of spans cut from the loops.
Blockers / unverified: not heard by anyone (no ear here); the season column stays unused (WorldClock.season exists from
MMapper.Time.State, but no row uses it yet).

### Slice 2: one-shots for the other lands (2026-12-10)

The user, on the candidates of the listening page (forest birds, field birds, a sheep, a crow, gulls, dog barks,
town bells, crickets, a cicada, a marsh bug, a far wolf): "town bell is so-so, not real wolf far also. The rest is good"

Built (branch feat/land-stingers-553): fields have small birds and a rare sheep by day, crickets at night; forest its
birds by day, crickets at night; hills birds, sheep, a crow, crickets at night; marsh a cicada and insects; mountains,
dead forest, ruins and wasteland a rare crow; shores gulls; towns a far dog and small birds. A bed with rows of its own
keeps them over its fallback's (BedStingers.owner): a shore plays the hills' file with its own gulls. The birds and the
sheep are also what a room's words now sound where they state them (pt.birds, pt.sheep had no file). Not built: the
town bell and the far wolf (dropped by the user), an owl, frogs (no free recording). Left of the ticket: the weather
filter, the season, a switch per sound in Settings.

## Current work 2026-12-15

Sound confirmed the bed and land stingers in `2908d7a25b` and `5d26c1af02`. Weather, season, individual switches, owl and frog recordings and listening remain. The bell and wolf stay excluded.

## Slice 2026-12-17 (branch feat/sound-content-1217)

The user, 2026-12-17 (verbatim): "Partly done, work left: ... * Five sound-content features: FEAT.550, 551, 553, 564 and
584. ... COntinue work on thise".

- Wired: the weather filter, the season and the switches. A stinger row may carry `weather` (any; dry: not under rain,
  storm or snow; wet) and `seasons` (WorldClock.season from MMapper.Time.State; an unknown season keeps every row).
  BedStingers.of filters by a Moment (daylight, sky, season, switches) and re-reads the rows only when one of them
  changes. Settings > Sound > Ambience has "Occasional sounds" for the layer and one switch per stinger sound (the sounds
  any bed stings with); `#audio mute occasional` and `#audio mute pt.crow` do the same (SoundSettings STINGERS_ON,
  STINGERS_OFF).
- Content: birds (forest and field), crickets, the cicada and the marsh insects are quiet under rain, storm and snow;
  crickets and marsh insects sing spring to autumn, the cicada in summer. Gulls, crows, sheep, the far dog, drips,
  rockfall and creaking keep any weather and season.
- Takes: the installed stinger takes; no new files.
- Remaining: owl and frogs (no CC0 recording: only CC-BY/SA owls were seen; `opengameart/frogs` holds pictures only),
  the town bell and far wolf (dropped by the user), the user's listen. See
  [Recordings still needed (2026-12-17)](../../../plan/sound.md#recordings-still-needed-2026-12-17).
- Tests: tests/bed_stingers_smoke.gd (weather, season, each switch, the layer switch, re-reading), tests/test_bed_stingers.py
  (the new columns are valid), tests/audio_command_smoke.gd (`#audio mute` of the layer and of one sound, shown on the page).

## State 2026-12-24

Owl (night, dry; forest, hills and dark forest beds) and frogs have recordings the user kept, on main with d651911cf1. The user's drops of 2026-12-09 stand: no town bell and no far wolf as stingers (pt.wolves is only for rooms whose words name wolves). Weather, season and the switches were built 2026-12-17. Left: the user hears the owl and the beds in the game; then this can close. The wanted night beds (forest, hills, marsh) fall back to the field's night and are only an extra.

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
