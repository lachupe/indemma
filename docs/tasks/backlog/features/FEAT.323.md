---
id: "FEAT.323"
kind: "feature"
status: "open"
priority: "P3"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.323 — Old Man Willow moves: breathing, swaying boughs, a lash attack
## Goal and scope

The user, 2026-11-19: "Is there any animation for Old Man Willow? Sort of breathing, moving the branches a bit,
hitting?" and "add a ticket. Not today".

Old Man Willow (notable `old-man-willow`, 3214 Small Dark River in the Forest, a supermob) has his own body since the
supermobs batch: `assets/creatures/tripo/Hoary_Withywindle_Willow_Tripo.glb`, a Tripo-rigged tree (68 bones), 10 m
tall in the game. It has no clips, so it stands still. Give it keyed clips in Blender, on its own rig (no retarget):

- **Idle**: a slow "breath" (the trunk chain leaning a degree or two and back) with the hanging boughs drifting out of
  step with one another, the motion growing toward the bough tips.
- **Attack**: two boughs lash forward toward the target (the face side) and back; the root chains curl as if to grab.
- **Hit**: a shudder through trunk and crown.
- Death optional: the crown sags (no fall; he is a tree). Never a walk.

Owned paths: a new Blender script beside `tools/blender/tripo_body_clips.py` (or a `--kind tree` in it), the installed
GLB, the `clips` of `old-man-willow` in `data/mobs/notables.json` (and its copy in `data/demo/smob_proposals.json`).

Rig (from the download, keep/tripo-studio/supermobs-1119/old-man-willow/old-man-willow-rigged.zip): `tripo::Root`;
the trunk chain `tripo::0_Left_Limb_0..3` down to the ground; four root chains of 3-4 bones (bone_22..36) low on the
ground; about ten bough chains of 3-5 bones in the crown (bone_37..67, `tripo::Spine_*`, `tripo::Head_*`,
`tripo::*_Right_Limb_*`, `tripo::1_Left_Limb_*`). The face in the trunk looks along -Y in Blender (the front).

Related: FEAT.191 (a stationary supermob drawn as a prop from afar, the live figure when looked at).

## Acceptance

- In the creature gallery and in room 3214 the willow breathes and its boughs sway when idle, lashes when it attacks
  and shudders when hit; nothing tears (no stretched bark between boughs and trunk), the roots stay on the ground.
- Its clips play only on its own body; no other body changes.

## Validation

Off-screen captures (tools/creature_gallery.gd --models --filter=Withywindle --capture, a few frames of each clip),
then `tests/run_all.sh notables_smoke animation_smoke creatures_smoke` and `tools/quick_gate.sh` once.

## Decisions and evidence

- Body and rig: supermobs batch 2026-11-19 (docs/image-batches/2026-11-19-supermobs.md, block 3; provenance pack
  `tripo-studio-supermobs-2026-11-19`).

## Handoff / resume

Updated: 2026-11-19 CET
Commit: none (ticket only)
Implemented: nothing
Validation: none
Next action: write the clip script on the willow's rig; pictures first, then tests
Blockers / unverified: none
