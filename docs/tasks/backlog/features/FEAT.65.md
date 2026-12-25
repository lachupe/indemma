---
id: "FEAT.65"
kind: "feature"
status: "done"
priority: "P3"
area: "animation/creatures"
legacy_id: "FEAT.31 (dressing branch, 2026-10-14; renumbered 65 on landing)"
owner: "unassigned"
source: "User request in conversation, 2026-10-14"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.65 — Procedural creature motion: spring bones and IK for tentacles, tails, wings and legs
## Goal and scope

The user, 2026-10-14, asked for more professional animation for the kraken, animals and birds. No
universal library covers non-humanoids; games add procedural motion on top of a few keyed clips. Godot
4.7 has it built in (no addons): `SpringBoneSimulator3D` for things that trail and sway (tentacles, tails,
wings' feathers, cloaks) and IK modifiers to plant feet and arm tips on the ground.

First bodies: the kraken (`Fornost_Cephalopod_Tripo.glb`, `tools/blender/tripo_tentacle_clips.py`),
Mormaeg and the great spiders (`tripo_spider_clips.py`), the scaly beast's tail, Mithnaur's tail and
wings, the warg's tail. Keyed clips stay; the procedural layer adds follow-through and ground contact.

Related: A.17 (moving animals are made on Tripo only, with the user's yes); `docs/tripo.md` "In the game".

## Acceptance

- Tentacles and tails trail and settle after a move or a blow instead of moving rigidly with the clip.
- Legs and arm tips that walk keep contact with the ground on uneven floors: no sliding, no sinking.
- Cost bounded: modifiers only on figures near the camera, off when far (frame cost per `archive: perf/ (git tag docs-archive-2026-10-21)`).
- Forward+, Mobile and Compatibility.

## Validation

A smoke test that steps a creature through walk and attack and measures tip contact and tail lag; frame
cost on the laptop profile; an off-screen look only when the user asks.

## Decisions and evidence

Alternatives noted 2026-10-14 (prices and licences unverified): bought creature libraries (Truebones,
Malbers Animations, Fab packs; style must match the muted low-poly look), Anything World's "Animate
Anything" auto-rig and animation. A research pass on them can come first if the user wants.

## Handoff / resume

Updated: 2026-10-14
Commit: branch `claude/feat-dressing-task` (this record only)
Implemented: nothing
Validation: none
Next action: prototype spring bones on the kraken
Blockers / unverified: none
Proposed TODO / changelog text: none until built

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
