---
id: "FEAT.538"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.538 — Struck figures react to spells by element, and die by element
## Goal and scope

A figure struck by a spell reacts once (at most about 0.7 s, no loops, no `Idle_ShakeOff`/`Idle Hurt`), and dies by
the spell's element. The existing damage band (flinch / hit / stagger / reel / knockdown) sets the strength; the element
picks the clip inside the band; the spell's level caps the band (magic missile, chill touch, burning hands, shocking
grasp never above "hit"; lightning bolt, fireball, call lightning, harm, dispel evil may reach reel). One table, owned by
the pose library; UAL clips now, Mesh2Motion variants with FEAT.537.

| Element / spell | Struck figure | Death |
|---|---|---|
| force: magic missile, magic blast | `Hit_Shoulder_L/R` or `Hit_Chest`, cut short | `Death01` |
| fire: burning hands, fireball | `Hit_Chest`; fireball `Idle_Shield_Break`, `Hit_Knockback` only at full force | `Death02` (later `Death_C`) |
| lightning: shocking grasp | `Hit_Head` then `Hit_Shoulder_R`, fast (a jerk) | `Death01` |
| lightning: bolt, call lightning | `Idle_Shield_Break` | `Hit_Knockback`, held on the floor |
| cold: chill touch | `Hit_Chest`; later 1 s of `Shivering` | `Death02` (later `Death_C`) |
| holy pain: harm, dispel evil | `Hit_Stomach` (doubles over); the effect sits on the target | `Death02` |
| choking, draining: smother, energy drain, black breath | `Hit_Stomach` | `Death02` (later `Death_C`) |
| light: colour spray, blindness | `Crying` cut to 1 s (hands to the face) | `Death01` |
| earth: earthquake | as today (totter, knockdown) | `Death01` |

Conditions: sleep (`IdleToLay`, then the sleep pose), fear (`Surprise` cut to 0.6 s, then the run), poison (`Hit_Stomach`
once when applied). No body reaction: heals, cures, buffs, detections, curse, silence, charm, dispel magic, store,
hold/paralysis.

Fact and owner: new: the struck figure's reaction clip by element and band; owner the pose library's table (`tools/facts.py who` the hit reaction first)

## Acceptance

- Every spell with a body reaction picks its clip from the one table; no element test in fx or combat code.
- No reaction exceeds its spell's band cap; none loops.

## Validation

A rule smoke over the table (every spell of the spell table with a reaction resolves a clip on every body, none over its cap); quick_gate; close pictures in a fight.

## Decisions and evidence

Decided by Fable while the user was away, 2026-12-06 (mume3d-knowledge readings/animation-clips-2026-12-06/decisions-fable.md, section 3), from the mapping study beside it and the
user's words of 2026-12-05: "What is missing is impact animation. Some spells like harm dispel evil are concentrated
around the impact more then effects, i think" and "higher level spells should have more grand effects".
Elements come from the spell table (FEAT.536, spell.identity).

## Handoff / resume

Updated: 2026-12-06 (Europe)
Commit: none
Implemented: nothing yet
Validation: none
Next action: build the table and wire it where the impact lands (FxPlayer.land / CombatBlows)
Blockers / unverified: FEAT.536 (spell table) landed
