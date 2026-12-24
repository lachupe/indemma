# 0275 — A spell's sound is its group and its caster's voice, each with one owner
Status: accepted
Date: 2026-12-06   Decided by: the user (approving Fable's design, made while the user was away)
Tags: combat, effects, sound   Tickets: FEAT.542, FEAT.532

## The user's words
> I love fables list!

The user also gave the complete orc shaman practice list: "Complete list. Some are unique, some shared with other"
(indemma-knowledge readings/spell-sides-2026-12-06/shaman-prac.md).

## Context
The spell sounds needed to tell what a spell is from who casts it. MUME's cast text never differs by caster; the
side of a spell lives only in the spell and in who casts it (indemma-knowledge readings/spell-sides-2026-12-06/
words.md, sides.md).

## Decision
- Every spell has one `group` of 14 (light, shadow, fire, lightning, frost, earth, force, bane, mind, ward, mend,
  sight, travel, make) in data/spells/spells.json, read only through `Spells` (facts row `spell.identity`). Only
  light and shadow are sided; no spell has a `side` field, and there is no divine or holy group.
- The caster's `voice` (elven, west, orc, black, fell, plain) is a fact with one owner, `CasterVoice`
  (facts row `cast.voice`, table data/spells/voices.json), found in the design's order: the player by race, another
  player by a race word in the name else Room.Chars type, a mob by MobDatabase race and side, else plain.
- `FxPlayer.sounded` carries `group`, `class`, `voice` (never empty) and `strained`; the sound engine reads only
  these, never figures, races or game text. Gather is the voice; the landing is the spell's own sound, else its group's.

- Amended by FEAT.584 (the user: "impact sound, aftereffects and reverbs afterwards. Quick, impressive." "Spells dont travel for seconds. The
  moment you see the lines, the spell already landed."): a spell makes one sound, when it lands; the carrier is silent and there is no
  generic thud. A named spell's own sound wins over its group's; `spell.land` serves a spell with neither. Lost armour, shield and
  sanctuary have their own sounds.

## Why
The user's words above; principle 1 (one owner of a fact: nothing but CasterVoice maps a race or side to a voice,
nothing but spells.json maps a spell to a group).

## Consequences
The Sound session (FEAT.532) composes its ids from these facts (design 2: `cast.<voice>`, `spell.<group>.<voice>`).
`strained` waits for MMapper to mark the sun's casts (FEAT.543). Another player's Room.Chars name is not read for a
race word until a capture shows its form.

## Sources
indemma-knowledge readings/spell-sides-2026-12-06/design-fable.md; FEAT.542; docs/current/session-and-protocol.md
("The facts for the sound").
