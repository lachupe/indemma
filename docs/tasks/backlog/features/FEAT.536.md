---
id: "FEAT.536"
kind: "feature"
status: "needs-verification"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
landed: "52054e8f8631 2026-12-06"
stage: "shots"
prove_by: "spell_sounds_smoke,fx_player_smoke,test_spell_table.py"
stage_note: "landed 2026-12-06; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FEAT.536 — Spell table and FxPlayer's sounded signal: every spell and cast names its sound moments, drawn or not
## Goal and scope

The user, 2026-12-06 (verbatim): "merge sound and spells and get them to usable state"; "Let fable be the lead, judge and
designer. Use as advisor, reviewer and decision maker." Standing: "sounds and casts work over the text incoming, parsing
and built in client". Design: Fable's sound review 3, section A (<storage>/ui/sound-review-fable-3.md), agreed by the
Spells and skills and the Sound sessions; the spell side of FEAT.532 ("Spell and cast sounds: FxPlayer's cues").

- One table of spells, data/spells/spells.json (73: MUME's help spell list plus corrupt and create focus; name, aliases,
  guild, level, school, help page; source and date in its `source`), read only through Spells
  (src/runtime/data/spells.gd, the data layer: the world and the features both read it). data/fx/effects.json keeps the
  looks only (a `tint` for the cues that name no spell); its aliases moved to the spell table.
- FxPlayer keeps a record per played cue (FxCue) whether or not a show is drawn, and emits
  `sounded(cue, phase, source, at, facts)` from it: gather, release, fizzle, backfire, carrier, impact, kill, ended;
  facts: yours, spell, school, level, lands_at, serial (and `to` at the carrier). Emitted before the look-up, the
  Settings > Comfort > Spell effects mode and the budget. gather and ended share a serial, as do carrier, impact, kill
  and ended. Casts and spells with no figure emit too (source null, `at` the target, else the caster, else the
  listener): CombatDirector.on_unseen_cast() keeps their casts by name, with the same timeout. Blows and the parry's
  sparks (blow/*) and the earthquake fall's dust (self/*) never emit.
- Nothing listens yet: FEAT.532 connects the SoundEngine to `ctx.ui.combat.fx.sounded`.

Fact and owner: new: spell.identity, owner src/runtime/data/spells.gd (record data/spells/spells.json); fx.event_look
(src/runtime/world/fx_player.gd:play) gains the record and the signal.

## Acceptance

- Rule tests (tests/spell_sounds_smoke.gd): made events give the phases in order; every gather is ended once (break,
  finish, figure leaving, timeout, seen or not, forgotten); the same moments sound with effects off and with the budget
  full; a spell or affect with no look sounds with its school and level from the table; no blow, swing or clang sounds.
- tests/test_spell_table.py: every spell whole; no other data table holds a school, nor a level under data/fx or
  data/audio. Facts forbids: no `"school":` in code but Spells, no `"level":` in fx_*.gd or audio, nobody reads the help TSV.

## Validation

tests/spell_sounds_smoke.gd, tests/fx_player_smoke.gd, tests/test_spell_table.py; quick_gate.

## Decisions and evidence

- Spells lives in src/runtime/data/, not src/shared/data/ as the brief said: src/shared is a bake input (a change there
  stales the bake) and the bake has no use for spells; the data layer is below world and features alike.
- The signal keeps the agreed name `sounded` (review 3 A9 proposed `cued`; the brief, agreed by both sessions, names
  `sounded`).
- Schools for the 56 spells with no look follow indemma-knowledge readings/spell-effects-2026-12-05/visual-design.md 3;
  heal's level is now the help's 14 (effects.json had 8), so its heal column draws a little larger.
- CombatDirector.SPELLS (the attack spells a blow's detail can name, aliases included) stays: it is MMapper's protocol
  list, not the spell table; its words must resolve in the table (fx_player_smoke).

## Handoff / resume

Updated: 2026-12-06 CET
Commit: see branch feat/spell-sounds-hook
Implemented: spell table, Spells, FxCue record, FxPlayer.sounded, unseen casts, rule tests, facts row
Validation: see the gate line
Next action: FEAT.532 connects the SoundEngine
Blockers / unverified: a death of a target with no figure gives no kill (slain() needs a figure); others' unnamed casts release with no spell (protocol, review 1 F2)
