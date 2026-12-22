---
id: "FEAT.528"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
closed: "2026-12-16"
---

# FEAT.528 — Sound engine: buses, listener at the body, Settings > Sound, and the sound strip over the minimap (mute, music, ambience, volume)
## Goal and scope

Parent: [FEAT.454](FEAT.454.md) (the concept, its catalogue data/audio/sound_catalogue.json and Fable's review of
2026-12-01, whose "Review corrections" hold unless this record or the 2026-12-06 refinement says otherwise).

The user, 2026-12-06 (verbatim): "Take over the big sound and music topic. Start with simple refinement, then fable
review, then introduction of the basic sound system,  setting entry, shortcut settings over minimap (mute, music on&off,
ambient on or off, volume) Then add music by freya, then ambient sounds of the room or small subzone or biome, then add
sound effect described by the room desc or obvious from descirption. Then add additional sounds in combat and outside:
* direct tell in case of idle * damage, heavy damage * swings, hits, casting, spells landing, damage on others. Do this
as directional sound. Sounds have sources, esp in fps"

Step 1 of the user's order. The engine with nothing loud in it yet, and the player's controls:
- src/runtime/audio/ (features layer): SoundCatalogue, a pure SoundMix (levels, mutes, ducks: time passed in), the
  SoundEngine node (buses Master > Music, Ambience, World (+ its room buses), Notify, made from code idempotently; a pool
  of 3D players; limiters on World and Master), reached as a typed member of Contexts.UiContext; lower layers reach it
  by signals only.
- The listener at the character, turned with the view; in first person it is the eyes (the user: "Sounds have
  sources, esp in fps").
- Settings > Sound (a new SettingsWindow tab): Master, Music, Ambience, Effects, Notify sliders, mute; stored like the
  graphics settings.
- The sound strip over the minimap (the user: "shortcut settings over minimap (mute, music on&off, ambient on or off,
  volume)"): four small controls on the minimap's top edge (mute, music on/off, ambience on/off, master volume), the
  same settings as the Sound tab, one store.
- Two ratchets from the first commit: AudioStreamPlayer creation and AudioServer writes only inside src/runtime/audio/.

Fact and owner: new: sound.mix (each bus's volume and mute heard), owner src/runtime/audio/sound_mix.gd:levels; readers the engine, the strip, the page; drawn_check tests/sound_mix_smoke.gd (the registry is at its unchecked ceiling)

## Review 2026-12-06 (Fable, second: <storage>/ui/sound-review-fable-2.md)

These override the scope above where they differ.
- The strip goes in the 20 px row above the minimap, as EdgeMenu.GlyphButton toggles beside the menu glyphs and the
  clock (mute, music, ambience), plus a volume glyph that opens a small slider and takes the wheel (Master, 5 %); never
  on the map's face, which takes drags and clicks everywhere (S1.6). The compass moves by the strip's width.
- One SoundSettings object owned by the engine (ctx.ui.sound.settings), typed fields and `signal changed`, stored with
  GraphicsSettings.stored()/store() in user://renderer.cfg [indemma] (keys sound_master, sound_music, sound_ambience,
  sound_effects, sound_notify, sound_mute, sound_music_on, sound_ambience_on); written only when ctx.persist(), and on
  drag end, the bus on every change; perceptual curve in SoundMix (S1.4).
- Settings > Sound is a page (MenuRegistry has no slider kind): SettingsWindow.TABS gains SOUND after Interface, rows by
  SettingsWindow.row(), a new HudStyle.slider() (S1.5).
- SoundEngine (Node) in Contexts.UiContext.sound, made by the explorer beside `combat`, added through add_feature(); its
  own AudioListener3D always current: first person the eyes camera's transform, otherwise the head with the rig's yaw
  (three view modes: high, third, first) (S1.1, S1.3).
- Buses now: Master > Music, Ambience, World, Notify, found-or-added; a hard limiter on Master. The room buses, the
  3D pool and the catalogue reader come with the first sound that uses them (S1.2).
- Ratchets: `audio_player` and `audio_server` kinds in tests/architecture_smoke.gd, owner file sound_engine.gd, counted
  in src/ and tools/ (S1.7).
- Agents' game runs (captures, tours, live tests are not headless) stay silent: Master muted when the host does not
  persist, and INDEMMA_SOUND=0 / --no-sound for tools that run a persisting game; a rule test holds it (S1.9).
- Tests: tests/sound_mix_smoke.gd (fast), never `playing`, positions or meters (S1.8).

## Acceptance

- Settings > Sound and the strip change the same stored values; a change shows in both at once and survives a restart.
- Mute silences every bus; music off and ambience off silence only theirs; the volume slider moves Master.
- Headless rule tests on SoundMix (levels, mutes, idempotent buses) under the dummy audio driver; the two ratchets.

## Validation

Rule tests under the dummy audio driver; quick_gate; the user listens before the next step starts (FEAT.454).

## Decisions and evidence

The order of steps is the user's of 2026-12-06 (FEAT.454 "Refinement 2026-12-06").

## Handoff / resume

Updated: 2026-12-06 CET
Commit: none
Implemented: nothing
Validation: none
Next action: build it on branch feat/sound-engine-528
Blockers / unverified: none

Slice 1 (Cities, 2026-12-06, feat/sound-engine-528): the engine and the controls, nothing that plays yet.
- src/runtime/audio/: SoundSettings (eight values in renderer.cfg [indemma], one `changed` signal, written only when the
  host persists, sliders stored on drag end), SoundMix.levels() (the one owner of fact sound.mix: perceptual curve, mute
  on Master, music and ambience off on their buses, silent for a non-persisting host or INDEMMA_SOUND=0), SoundEngine
  (buses Master > Music, Ambience, World, Notify found-or-added, a hard limiter on Master, its own AudioListener3D: the
  eyes in first person, the figure's head with the rig's yaw otherwise, the ghost while peeking), in Contexts.UiContext.sound,
  added first after NotableMobs in ExplorerRoot.
- The strip: SoundStrip in the row over the minimap, left of the menu glyphs (mute, music, ambience, volume with a slider
  and the wheel), new glyphs in EdgeMenu.GlyphButton; the compass moves left of it. Settings > Sound: SoundPage (a page,
  rows by SettingsWindow.row()); HSlider styled in UiTheme.
- Ratchets audio_player and audio_server (owner sound_engine.gd, counted in src/ and tools/); facts row sound.mix with its
  drawn check; tools/live_play_driver.gd runs silent.
- Validation: quick_gate PASSED in 164 s (6 tests, 157 Python modules); tests/sound_mix_smoke.gd 27+ checks;
  settings_window, explorer_root, hud_targets, architecture, scripts_compile smokes pass. tooltips_smoke is red on main
  before this branch (87 > 85, measured on its base), handed to Release train.
- Not heard yet: nothing plays until FEAT.529 (the music); the user's first listen is 528 + 529 together (review S6).

### Next slice (ADR 0276, the user 2026-12-06): the strip becomes mute plus a speaker glyph whose drop-down panel has
master's slider and a tick and a slider per channel (music, ambience, effects, notify) and a "Sound settings..." link;
the music and ambience glyphs move into the panel. Built after FEAT.531/535 land (their effects/notify switches).

### Closed 2026-12-16
The user, 2026-12-16: "Aren't this two long done?" Slice 1 landed in e3cb6bf273 (2026-12-06); the next slice, mute plus one panel with a slider per channel (ADR 0276), landed as the Sound popover in d43240ca45 (2026-12-13).
