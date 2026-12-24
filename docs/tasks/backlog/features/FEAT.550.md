---
id: "FEAT.550"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "mume-d5"
landed: "80d5387e1789 2026-12-24"
implementers: ["fdac586b-80ce-54e8-b504-721b8751231e", "mume-d5"]
review: {"reviewer": "claude-reviewer", "day": "2026-12-24", "sha": "5a766bb330", "verdict": "land", "check": ["fight_sounds_smoke"], "source": "storage/sounds-1222/special/review-final.md (independent, fresh context; LAND on the second look)", "topic": {}, "recorded_by": "fdac586b-80ce-54e8-b504-721b8751231e"}
stage: "baking"
branch: "feat/special-attack-sounds-1224"
worktree: "mume3d-sound"
stage_note: "package wide1224e"
assignment: {"session": "fdac586b-80ce-54e8-b504-721b8751231e", "name": "mume-d5", "machine": "archalpha", "worktree": "mume3d-sound", "branch": "feat/special-attack-sounds-1224", "started": "2026-12-24T10:51:04Z"}
---

# FEAT.550 — Action sounds: footsteps by ground, water and riding, items and shop, doors, character moments and UI, each group with its own switch
## Goal and scope

Parent: [FEAT.454](FEAT.454.md). The user, 2026-12-06 (verbatim): "What about actions happening in the client, like picking
items from the ground, buying stuff, mending stuff, opening some dialogs - i dont know! Shall we have some of those as
covered with sounds? Walking sounds, swimming sounds? What else? Think of classic rpg"

Groups, in build order, each with its own player switch (one table of named reactions, FEAT.547) and its own catalogue ids:
1. **Moving.** Footsteps on the figure's walk cadence (the walk animation's foot contacts, not a timer) by ground (grass,
   stone/road, wood, sand, snow, mud, leaves, cave rock); wading, swimming strokes, a splash entering deep water; hooves by
   ground, mount/dismount; climbing creak/scrape; a fall. Other figures' steps faintly from where they walk; a step or two
   on arrival and departure. Sneaking silences your own steps.
2. **Items and the shop.** Pick up and drop by item kind (light, metal, cloth, coins); wear/wield/remove (blade drawn,
   cloth, mail); containers open/close; buy and sell; mend/repair taps; eat, drink; light a torch or lantern; lock/unlock.
3. **Doors** by kind (wood, iron gate, portcullis, secret door grinding).
4. **Character and world moments.** Level up, practise/learn, hunger and thirst once (not each tick), sleep/wake, rest,
   sit/stand; town bells at the hour; renting at the inn; ferry oars; a horse at the stable; hide, search, pick lock,
   track, recall/pray; group join/leave; a corpse falling nearby.
5. **UI** (very subtle; off by default unless the user says otherwise): windows open/close, page turn, button
   hover/click, refused command, shop window.
Rules: short and quiet for items and UI; a repeated action plays at most once in a short window ("get all" is one sound);
every group on the catalogue's bus with its own switch; placement from the source (the figure, the door, the item's room).

Sources of the events (ADR 0272: sounds start from typed events; no MUME text in src/runtime/audio):
- moving and figures: the client's own walk animation, terrain and water (no new reader);
- items, shop, doors, character moments: MUME's lines read into typed events in mumetext (indemma-libs) first, where no
  typed event exists yet ("You get ...", "You buy ...", "You wear ..."); each new kind wired end to end (AGENTS.md).

Fact and owner: new: sound.action (which action sound plays for an event and where), one owner in src/runtime/audio/; drawn check in the branch.

### 2026-12-06: your own scream falling into a deathtrap
The user (verbatim): "Your own scream when falling into a death trap (use that famiust movie scream!)". Id
`you.fall_scream`: a long falling scream on the deathtrap's fall, from the body, with the room's echo (FEAT.552),
fading as you drop, then a thud and silence. The shipped file is a CC0 Wilhelm-style scream, not the Wilhelm scream
itself: that recording is Warner Bros' (Distant Drums, 1951), never released under a free licence, and copies online
are of unclear status. A player who wants the real one puts `you.fall_scream.ogg` in their own sounds folder
(FEAT.544); nothing a player adds is shipped.

## Acceptance

- Walking plays steps in time with the figure's feet, by the ground under it; swimming and wading sound in water; sneaking is silent.
- Picking up, dropping, buying and selling sound once per action burst; doors sound by kind; each group can be switched off alone.
- Rule tests on made events and made grounds; no test reads map state.

## Validation

Rule tests under the dummy audio driver; quick_gate; the user listens. Files by candidate pages (the user picks), as FEAT.530/531.

## Decisions and evidence

After FEAT.532 (fight and spell sounds: its one-shot voice pool, ShotVoices, Fable review 4 section F, is what these play
on). Order above proposed by the Sound session 2026-12-06 in answer to the user.

## Built, slice 1: moving (feat/step-sounds-550, 2026-12-09)

The user, 2026-12-09 (verbatim): "We need sounds for skills, for riding, for walking (on different terrain), echo for
that etc."

- `StepSounds` (fact `sound.action`): steps on the gait clip's own cycle (`EntityView.stride()`), by the room's
  terrain through `data/audio/step_grounds.json` (grass, leaves, gravel, stone, wood, wade; anything else the plain
  step), swimming strokes, four hoof beats a cycle for a ridden mount, others' steps quieter from where they walk,
  sneaking silent, a jog harder. Settings > Sound > Footsteps switches them off.
- Files: 28 CC0 takes in `assets/sounds/step`, at most 0.5 s (strokes 0.8 s), chosen by Fable by description.
- Not built in this slice: snow, sand and mud grounds (no terrain names them yet), a splash entering deep water,
  mount and dismount, climbing, a fall and the deathtrap scream, a step or two on arrival and departure; and groups
  2-5 (items and the shop, doors, moments, UI), which need typed events from mumetext first. Echo is FEAT.552.
- Not checked in a live game: that the cadence sits on the feet in third person and that it sounds in first person.

## Built, slice 2: the interface (feat/ui-sounds-550, 2026-12-09)

The user, 2026-12-09 (verbatim): "Also, what about the UI sounds? Clicks, pages opening, notifications, alerts". This
turns group 5 on by default (the ticket had it off "unless the user says otherwise").

- `UiSounds` watches the HUD's tree once: every button clicks, a toggle or tick box switches, a tab turned is a page,
  a window of the HUD's window group opens and closes, a critical effect notice is an alert
  (`EffectNotices.alerted`). Quiet (peak -18 dB), on the Notifications bus, Settings > Sound > Interface sounds.
- Files: 8 Kenney Interface Sounds takes (CC0), chosen by Fable by description.
- Not built: hover, a refused command, the shop window's own sound; notifications are the tell and group tell
  sounds of FEAT.532.

## Handoff / resume

Updated: 2026-12-06 CET
Commit: none
Implemented: nothing
Validation: none
Next action: after FEAT.532
Blockers / unverified: FEAT.532's ShotVoices pool; typed events for items/shop/doors in mumetext

- The user's listen, 2026-12-09 (verbatim, the same message as on FEAT.584): "page - too long, unclear why this sound",
  "open close - what? doors - does not fit", "swim - strange". Done: a tab turn is a tick, a window opening and closing
  a soft rise and fall (Kenney maximize, minimize), swim strokes are small splashes from another pack.

## Current work 2026-12-15

Sound confirmed the steps and interface changes in `ab0fc5b8ec`, `c3d53b5e57` and `4dfaaa4ecd`. Remaining work includes item, shop, door, character and interface cues, group switches and listening checks.

## Slice 2026-12-17 (branch feat/sound-content-1217)

The user, 2026-12-17 (verbatim): "Partly done, work left: ... * Five sound-content features: FEAT.550, 551, 553, 564 and
584. ... COntinue work on thise". This slice wires only what the installed sounds pack holds.

- Wired: nothing new can sound here. The installed pack holds no take for item handling, buying and selling, doors or a
  falling scream; no audio was made for this slice. Settings > Sound no longer promises door and level sounds (Effects:
  "Fights, spells and skills"; Notifications: "Tells and alerts").
- Remaining: items by kind, worn and wielded, buy and sell, doors by kind, the deathtrap scream (`you.fall_scream`), a
  body falling, mount and dismount, climbing, group switches. Each is listed with its trigger, place and kind of recording
  in [docs/plan/sound.md, Recordings still needed (2026-12-17)](../../../plan/sound.md#recordings-still-needed-2026-12-17),
  with the CC0 candidates already in keep (Kenney RPG Audio doors, coins, cloth). The routes from CharItems' typed item
  events and the door state are built when their takes are chosen.

## Slice 2026-12-22 (branch feat/sound-takes-1222, WIP b389f59400)

- Wired, not run in Godot: ThingSounds (fact `sound.thing`) plays items moved, worn and wielded by matter, coins for a
  purchase or sale, a door's swing by its baked leaf and material at its side of the room, a level gained and your death;
  FightSounds adds a body falling. New switches Items and Doors in Settings > Sound.
- Takes: 61 new files from the CC0 recordings already in keep, chosen by name and measurement, heard by nobody. The same
  branch holds takes for FEAT.564 (quay, barracks, guild, graveyard, stable without a snort, the indoor tone), for the
  room words (fire, rustling, voices, tavern, marching, rumble, wind, lava, hiss, bats, rats, screech, scratching) and
  for storm and snow. A camp's own bed is silent now: its fire sounds from the fire.
- Green: test_sound_catalogue, test_fact_owners, test_sound_levels (one blade take was swapped after it, measured alone),
  test_readings_sound, test_bed_stingers, test_audio_no_game_text.
- Next: the user listens at `<storage>/sounds-1222/page/index.html` and marks what is wrong; apply the verdicts; import;
  run thing_sounds, door_state, point_sounds, place_bed, audio_command, sound_mix and fight_sounds smokes; commit the two `.uid` files; fresh
  review; push the sounds pack to the store; hand over. Do not land before that.
- Still without a trigger: eating and drinking, locks, mobs noticing you and idling, arrows in flight, thunder. Takes are
  on the same page. Still without a recording: the deathtrap scream, a horse's snort, an owl, frogs.
- Before review: merge main and follow `docs/current/gdscript-style.md` (signals and calls by reference, never by name).
  `thing_sounds.gd` still connects `item_event` and `swung` and calls `local_of` by name; make them typed references.
  The page is built by `<storage>/sounds-1222/page.py`, the extra takes by `candidates.py` beside it.

## The user's verdicts, 2026-12-22 (verbatim, not applied yet)

The user listened to every take on the page. A number is the take's place on the page: for a wired sound the order of `files`
in the sound catalogue at b389f59400, for the ones without a trigger the order of `<storage>/sounds-1222/rows.json`.

    note.coins: change, Keep only 3, but makeit a bit less loud
    item.light: keep, 1 and 2 for pick up, 3 for dropping. Keep all?
    item.metal: keep, 2 for pick, 3 for drop
    item.cloth: keep, 2, 3 a bit loud though
    item.wield: keep, 1 wield, 2 sheath
    item.mail: keep, 1, 3 are good
    item.dress: keep, 1, 3
    door.wood.open: keep, 1
    door.wood.close: keep, 3
    door.gate.open: change, A bit plastic, has sort of 2 sounds, second is unnecessary
    door.gate.close: drop, does not sound like iron gate
    door.portcullis: drop, too plastic
    door.stone: change, too loud, sounds like wind
    door.growth: keep, 1
    door.cloth: keep, 1
    fight.death_you: drop, Dont like it. Sounds synthetic
    fight.fall: change, either fall or bashed down - do not mix them. 1 fits for bash event
    note.level_up: drop, dont like it
    bed.indoors: change, This is too loud and creepy. Sounds like we are in a stalker 2 zone
    place.stable: drop, The same sounds of outside, creepy, loud.
    place.barracks: keep, A bit loud though, should only be used to LIVE barracks in the cities, not just any room of ruined barracks.
    place.guild: keep, A bit loud
    place.docks: keep
    place.graveyard: change, Again a bit creepy, too much noise
    pt.bats: keep
    pt.fire: change, very loud
    pt.hiss: change, Too long, way too long
    pt.lava: change, also loud
    pt.marching: change, The sound is a bit irregular, but ok. Loud though
    pt.rumble: keep, But loud
    pt.rustling: change, Don't know. Its long, only few sounds siomewhere in the middle. Not sure how you intend to use it
    pt.scratching: drop, Long, not sure which scratching it suits well
    pt.screech: change, A bit strange and sounds prolongued
    pt.squeaks: keep
    pt.tavern: change, Dont really hear a laughter
    pt.voices: change, it is more of a loud festive noises then just chatter
    pt.wind_howl: change, Very loud, but ok
    weather.snow: change, Is it really snowfall? SOunds... invasive. A lot of sound pressure
    weather.storm: keep, This is good
    note.eat: keep, 1
    note.drink: keep, 2
    door.lock: keep, 1,2
    fight.arrow.fly: keep, 2
    fight.arrow.land: drop, sounds more like sword over leather
    mob.orc.notice: change, both ok, but too long, like 2 times longer then needed
    mob.orc.idle: keep, both good, a bit loud and long
    mob.troll.notice: drop, sounds moire like a cat, esp compared to orc noises
    mob.troll.idle: drop, same, sounds like a cat
    mob.undead.notice: change, Too long
    mob.undead.idle: drop, Both, first is a bit okayish
    mob.wolf.notice: drop, Not really a wolf
    mob.wolf.idle: keep
    mob.beast.notice: keep, 2
    mob.beast.idle: drop, Both like a cat
    mob.insect.notice: keep, Too loud tho
    mob.insect.idle: keep
    weather.thunder: 2
    note.level_up, others: keep, 1

How to apply them (the session's reading, not the user's words):

- A number names the takes to keep; the others go. "Drop" goes back to `wanted` with no file; "change" is cut again or
  turned down, and the user hears it again before landing.
- item.light and item.metal: picking up and dropping become separate events. "Keep all?" is read as yes for light.
- fight.fall: two sounds, one for a body falling and one for being bashed down; take 1 is the bash.
- place.barracks: only living barracks in cities, never ruined ones. Check which rooms the bed reaches.
- note.level_up: the wired tune goes; take 1 of the "others" row replaces it.
- Loudness: the page played loops (places, room words, weather) 12 dB louder than the game. Judge "too loud" for loops
  at the game's level before turning them down; creepy, noisy or wrong stays wrong at any level.
- Not answered: the balance of the whole mix (FIX.1166), the first item on the same page. It is still open.

## The whole mix, 2026-12-22

Answered after the verdicts above: the user said "The whole mix was fine". FIX.1166 (mix balance) needs nothing more from the user. `task_index.py set FIX.1166 done` still refuses: it wants an independent review of the landed state (the recorded one judged the older 2cab3ae346) and a named check. Give both to the reviewer of feat/sound-takes-1222, then close it.

## Sounds branch, 2026-12-23

feat/sound-takes-1222 @ 94607363dc, no bake. Verdicts applied; page with the 24 changed sounds waits for the user's ear (https://claude.ai/artifact/QMHxbnpnBazSXj2R7SKth6). Independent review of d5fb87865b said HOLD (false lock sound, unguarded emitters, stale fact); fixed, re-check running. Eating and drinking now sound (Char.Command, status observed). Locking a door yourself is silent: MMapper.Room.Door sends the same state for a door only found locked, so the cause must come from MMapper first. Not triggered yet: fight.arrow.fly, mob.*.notice, mob.*.idle. Smokes passed: scripts_compile, reactions, architecture, thing_sounds, door_state, fight_sounds, weather. Before landing: the user's verdicts, push of the sounds pack and store.json, quick_gate --landing, handover_check. Open with the user: do dwarf halls count as a city. Second round: free recordings for the dropped sounds, listed in storage/sounds-1222/recordings-found.md.

## Re-check, 2026-12-23

Same reviewer @ 94607363dc: findings 1 to 5 closed, eat and drink sound right. One hold: your own locking of a door is silent. It lifts if the user accepts the silence (asked 12-23), or when RoomDoors marks the player's own *click* in MMapper.Room.Door. The sound.thing fact now states the silence. Small and older: 'It's already unlocked, it seems.' on a door remembered as locked plays a lock; the same MMapper mark would fix it. FIX.1166: LAND, one green sound_mix_smoke on main still to record before closing.

## The user's second listen, 2026-12-23 (verbatim)

door.gate.open: keep door.stone: keep bed.indoors: keep bed.indoors.night: keep place.graveyard: keep weather.snow: change, This strange variating sound in mid is strange, i think pt.hiss: keep pt.rustling: keep pt.screech: keep pt.marching: keep pt.tavern: change, The main laughter is a bit unnatural pt.voices: keep mob.orc.notice: keep mob.orc.idle: keep mob.undead.notice: keep note.coins: keep item.cloth: keep pt.fire: keep pt.lava: keep pt.rumble: keep pt.wind_howl: keep place.barracks: keep place.guild: keep mob.insect.notice: keep

## After the second listen, 2026-12-23

@ cdb51aba7f: 22 of 24 kept. Snow recut from two steady loops (level even to 1 dB, no wind). Tavern: loud laughs out, one duller laugh once in 48 s. The user: 'dwarf halls are city': a lived-in barracks used by dwarves counts too; adds mm:17814 and mm:18913 (Hall of Heroes, Lhûn valley), nothing else changed in room_sounds. Both new takes wait for the user on the same page (now 'Two sounds to judge'). Still asked: may your own locking of a door stay silent for now. Python tests 61 passed; no Godot run since 94607363dc (only takes, one gain, the room table and texts changed). Then: store push of the sounds pack, store.json, release lists, quick_gate --landing, handover_check.

## Accepted, 2026-12-23

The user, asked about the two recut sounds and the silent own lock: 'Land'. Both takes kept, the silence accepted for now.

## Freesound previews allowed, 2026-12-23 (verbatim)

Asked whether Freesound's preview files (CC0, no account) may be used: 'Yes whatever you need. Are you using the sound LLM model we had on arch? because disk free session just deleted it. If needed, install it on the remote rented machine', then: 'May be we should use it?' The model was Stable Audio Open; no sound in the game was made with it.

## New recordings to judge, 2026-12-23

feat/sound-recordings-1223 @ 467de02fce: 14 sounds, 40 or so takes from Freesound previews and OpenGameArt (all CC0, keep/audio-libraries/SOURCES.md), on the listening page https://claude.ai/artifact/QMHxbnpnBazSXj2R7SKth6. Nothing lands before the user's verdicts. After them: reactions lines for mob.notice.troll, mob.idle.troll, mob.notice.beast.wolf, mob.idle.beast, mob.idle.undead; a trigger for fight.arrow.land; fight.death_you (the game says fight.death.you); a night stinger row for pt.owl; push the sounds pack.

## The user's third listen, 2026-12-23 (verbatim)

- door.gate.close: keep, 1, 2 - door.portcullis: keep, 1 - place.stable: change, Why birds nly? its a stable - mob.troll.notice: keep, 1,2 - mob.troll.idle: keep, 1 - mob.wolf.notice: keep, 1,2 - mob.beast.idle: keep, 3 - mob.undead.idle: keep - fight.arrow.land: keep, 2, this has the noise of flight, i like that - fight.death_you: change, 3, but this is ONLY deathtrap death - pt.scratching: keep - pt.frogs: keep, 1 - pt.owl: keep, 2 - pt.wolves: change, Keep both, but second has high noise volume

## Note 2026-12-24

2026-12-24: recordings (d651911cf1) and the model's takes (80d5387e17) landed, reviewed LAND. Not heard in the game. Open: own locking of a door (MMapper must mark the player's own click in RoomDoors), mount and dismount, climbing, deep-water splash; the deathtrap scream is unproven in a live death. The worktree setup restores stored sounds over new takes: push the pack before running it.

## The user's fourth and fifth listen, 2026-12-24 (verbatim)

Fourth: 'place.stable: keep' / 'pt.wolves: keep, 2' (read as: only take 2 stays; take 1 parked). Fifth, the sound model's trial: 'ai.arrow.body: drop, 3,4,5,6 are distorted, unusable. 1 and 2 are okayish' / 'ai.arrow.flight_body: keep, 1,2,3 ok' / 'ai.arrow.armour: drop, All are too little impact.' / 'ai.stable: keep, 1'. All applied and on main. Every verdict of the five listens is applied; nothing waits for the user's ear except the game itself.

## Independent review 2026-12-24 · 80d5387e1789 · independent Opus and Sonnet reviewers

- reviewer: independent Opus and Sonnet reviewers
- day: 2026-12-24
- sha: 80d5387e1789
- verdict: land
- check: thing_sounds_smoke, fight_sounds_smoke, test_sound_catalogue.py
- remaining: own locking of a door, mount and dismount, climbing, deep-water splash, affect tones; deathtrap scream unproven live
- source: <storage>/sounds-1222/review-recordings.md, review-model.md
- recorded_by: fdac586b-80ce-54e8-b504-721b8751231e

## Independent review 2026-12-24 · 5a766bb330 · claude-reviewer

- reviewer: claude-reviewer
- day: 2026-12-24
- sha: 5a766bb330
- verdict: land
- check: fight_sounds_smoke
- source: storage/sounds-1222/special/review-final.md (independent, fresh context; LAND on the second look)
- recorded_by: fdac586b-80ce-54e8-b504-721b8751231e

## Handed over 2026-12-24

Mount, dismount, climb, splash. The user on the mount: "I dont like any, really. 2 fits the most": a better recording is still wanted. Known: the player's own figure splashes at a login or relocation into deep water (step_sounds.gd), though the commit message says never.
