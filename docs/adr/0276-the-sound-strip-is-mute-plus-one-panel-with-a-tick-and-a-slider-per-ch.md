# 0276 — The sound strip is mute plus one panel with a tick and a slider per channel
Status: accepted
Date: 2026-12-06   Decided by: the user (asked by the Sound session)
Tags: ui, hud, audio   Tickets: FEAT.528, FEAT.535, FEAT.454

## The user's words
> About the shortcuts i asked to build - they probably need to be extended as a for of dropdown eith checkboxes or so?

Asked how the strip should look with five channels (master, music, ambience, effects, notify), the user chose
"Mute + one panel (Recommended)".

## Context
FEAT.528 built the strip over the minimap from the user's words of 2026-12-06 ("shortcut settings over minimap (mute,
music on&off, ambient on or off, volume)"): mute, music and ambience glyphs and a volume glyph with a master slider.
Effects and notify gained their own switches with FEAT.531/535 ("Why cant you mute effects and notify?").

## Decision
1. The strip keeps two glyphs: mute (one click) and a speaker glyph; the wheel over the speaker moves master as before.
2. The speaker opens a small drop-down panel: master's slider, then one row per channel (music, ambience, effects,
   notify) with an on/off tick and its slider, and a "Sound settings..." link to Settings > Sound.
3. The music and ambience glyphs leave the strip; their ticks are in the panel. The panel, the Sound page and `#audio`
   change the same SoundSettings, so each shows the others' changes at once.

## Consequences
- The strip is narrower; the compass moves back by the freed width.
- sound_mix_smoke's strip checks change to the two glyphs and the panel's rows.
