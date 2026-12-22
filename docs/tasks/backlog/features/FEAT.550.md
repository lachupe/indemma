---
id: "FEAT.550"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Sound"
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
