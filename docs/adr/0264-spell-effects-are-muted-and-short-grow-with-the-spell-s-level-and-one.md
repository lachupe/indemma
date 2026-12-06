# 0264 — Spell effects are muted and short, grow with the spell's level, and one fx player draws them
Status: accepted
Date: 2026-12-05   Decided by: the user (style, glow in the hands); Fable's review (the architecture)
Tags: combat, rendering, effects   Tickets: FEAT.520, FEAT.521, FEAT.523

## The user's words
> I guess we in general follow the muted, serious style. No awfully flashy and long lasting effects, i guess. Also, spells have levels, so higher level spells should have more grand effects. Harm (though hard to animate), fireball should have a stronger effect that chill touch and magic missile. But they should be noticable in a fight

> Casting glow - i like it, i guess.

> cast ring? I thought cast would glow at this hand concentrating, the glow would be up there in the hand. all mentioned skills should not get a cast ring

(indemma-knowledge readings/spell-effects-2026-12-05/review.md, "The user's answers (2026-12-05)".)

## Context
The study of spell, skill and command effects (indemma-knowledge readings/spell-effects-2026-12-05/) proposed a
registry of effects; Fable's review found that a second listener of the combat feed would resolve names and queue
blows a second time, and that the player's own spell is unknown at the start and finish of a cast.

## Decision
- Effects are muted and serious: short (a second or less, a heal under two), never gaudy or lingering, noticeable in a
  fight; one desaturated colour per school.
- An effect's grandeur comes from the spell's level alone (data/fx/effects.json `level` -> `FxPlayer.scale_of()`).
- The casting glow gathers in the caster's hands, neutral for everybody, and lives exactly as long as the
  delayed-action ring; skills get no cast glow.
- One player draws every event effect: `FxPlayer.play(cue, facts)`, called by CombatDirector and its helpers with the
  figures they resolved and the impact time they computed; it listens to nothing (facts row `fx.event_look`). Particles
  and effect quads of events are made only in the fx layer.
- Setting: Settings › Comfort › Spell effects, full / reduced / off.

## Why
The user's words above; the one-resolver rule is AGENTS.md principle 1 (Fable's review, correction A).

## Consequences
FEAT.521 and later effects are new cues and looks of the same player. Shaders are our own (fx_glow, fx_ring,
fx_beam), colour by material uniforms of pooled shows, no lights, no trails.

## Sources
FEAT.520; indemma-knowledge readings/spell-effects-2026-12-05/ (visual-design.md, review.md).
