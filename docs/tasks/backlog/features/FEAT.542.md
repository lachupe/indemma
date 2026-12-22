---
id: "FEAT.542"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
landed: "4f38e1f9de79 2026-12-09"
closed: "2026-12-10"
---

# FEAT.542 — Spell groups and caster voices for sound: spells.json group, CasterVoice, sounded facts
## Goal and scope

Build sections 2 and 4 (data and facts) of Fable's design, indemma-knowledge
`readings/spell-sides-2026-12-06/design-fable.md`, approved by the user on 2026-12-06: "I love fables list!". The
sounds themselves are the Sound session's (FEAT.532), built from what this exposes.

- `data/spells/spells.json` gains `group`, one of Fable's 14 groups (light, shadow, fire, lightning, frost, earth,
  force, bane, mind, ward, mend, sight, travel, make) for all 73 spells, and `shaman`, the level an orc shaman learns
  the spell at (null when shamans are not taught it), from the complete list the user gave (indemma-knowledge
  `readings/spell-sides-2026-12-06/shaman-prac.md`; the user: "Complete list. Some are unique, some shared with
  other"). No `side` field: a spell's side is its group. `class` stays as the help page says. `Spells.group_of()`,
  `Spells.shaman_level_of()`; `Spells.identity()` returns spell, school, level, group, class.
- The caster's voice, a new fact `cast.voice` (elven, west, orc, black, fell, plain) with one owner, `CasterVoice`
  (`src/runtime/world/caster_voice.gd`), whose table is `data/spells/voices.json`. It finds the voice in the design's
  order (section 2): the player from Char.StatusVars race/subrace through the race table, else the profile; another
  player from a race word in the name the lines give, else Room.Chars `type` (ally: the player's side's default,
  enemy: the other side's); a mob from MobDatabase race and side; a caster with no figure by the name rule; else plain.
- `FxPlayer.sounded` facts gain `group`, `class`, `voice` (never empty) and `strained` (bool). CombatDirector passes
  `voice` and `strained` in `fx.play()`'s facts (`CombatDirector.play_fx()`, the one way the fight plays an effect);
  FxPlayer only carries them.
- `strained`: the player's own cast begun by "Struggling against the Yellow Face, you try to concentrate..." and a
  cast broken by "The cruel light of the sun made you lose your concentration!".

Fact and owner: `spell.identity` (owner `src/runtime/data/spells.gd`, gains group, class, shaman); new: `cast.voice`
(owner `src/runtime/world/caster_voice.gd`).

## Acceptance

- Every spells.json row has a `group` among the 14 and a `shaman` that is the list's level for its 38 spells and null
  for every other; the source URL and date are in `source`.
- Every `FxPlayer.sounded` facts dictionary carries group, class, voice and strained; voice is never empty.
- CasterVoice: an orc mob gives orc, an elf gives elven, an unknown gives plain, and the player's own race wins over
  anything their figure or name would say.
- Nothing but CasterVoice computes a voice (a forbid in the `cast.voice` row).
- `docs/current/session-and-protocol.md` describes the new facts and the fallback order for the Sound session.

## Validation

`tests/test_spell_table.py`, `tests/spell_sounds_smoke.gd`, `tests/caster_voice_smoke.gd` through
`tests/run_all.sh`; then `GATE_JOBS=1 tools/quick_gate.sh` and `tools/handover_check.sh`.

## Decisions and evidence

- The design says `family` is replaced by `group`; this base has no `family` field, so `group` is added and no
  `family` appears anywhere.
- The race-word name form: MUME's text lines name another player by race ("*Kråka the Orc*" in the cast and blow
  lines, `words.md` 1; "*an Orc*" in the room lines and corpses, FIX.831, `RoomChars` mount notes). No capture holds
  a Room.Chars `name` of an enemy or neutral player (163 live captures: only npc, ally, player and you types, none
  with a race word; no GMCP in the kept MMapper logs). So the name rule reads the name a cast or blow event gives
  (from the text) and never the Room.Chars `name`; for a figure the Room.Chars `type` is the fallback.
- The sun's lines reach the client only as an ordinary `cast` `started` / `broken` event; the line is in `text` and
  nothing marks it (indemma-libs `mumetext/src/mumetext/CombatLines.cpp`, the player's start and break patterns). No
  line text may be read in fx or combat code, so the client reads `quality` `sun` on those events
  (`CombatFeed.strained()`, a stub labelled `SUN_STUB_UNTIL` = FEAT.543) and MMapper's marking is FEAT.543. Until it
  lands `strained` is always false.
- The player's race is read in one place, `ProfileRaces.standing()` (status race, then subrace, then the profile);
  NotableMobs and CasterVoice both call it. A Black Númenórean whose status race is only "Man" reads as a man (the
  race table lists "Man" for both); the same in both readers.
- Troll players and mobs have no voice of their own in the design: `plain`.
- hold's class stays `cleric` (design 4); the shaman list also teaches it at 16, so its `shaman` is 16.

## Handoff / resume

Updated: 2026-12-06
Commit: feat/spell-voices
Implemented: see Goal.
Validation: pending
Next action: gate and hand over.
Blockers / unverified: the Room.Chars name of another player (never captured); the sun marking waits for FEAT.543.

### Closed on the user's word (2026-12-09)

The user: "You can close sound tickets, i will be testing in the game later" and, to the Coordinator: "sounds tickets: close them, i will raise fix if needed".
