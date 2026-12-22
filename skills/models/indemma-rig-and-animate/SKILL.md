---
name: indemma-rig-and-animate
disable-model-invocation: true
description: >-
  Rig a Indemma body, check its skeleton, give it clips, and look at it in the animation lab or demo studio. Use for
  "rig this", "Tripo will not rig it", "check the skeleton", "why does it not animate", retarget, a beast's clips,
  adding an animation pack (Mixamo, Kevin Iglesias), the animation library or coverage, animlab, demo studio.
---

# Rig and animate

Runs: an Opus subsession (higher effort for an unknown rig fault) ([agent workflow, "Fresh agents and models"](../../../docs/agent-workflow.md#fresh-agents-and-models)).

Request row: the creature's row in docs/model-requests.md keeps its status; add the rig or clips it gained to its status cell.

How-to: docs/current/animation-library.md (skeletons, pools, gaps), docs/current/animation-lab.md (the lab, adding clips), docs/current/assets-and-models.md "Bodies and creatures" and "Tripo". Every Blender tool's header lists its flags; run Blender (skill indemma-blender sets `$BLENDER` from machine.conf) as `"$BLENDER" -b --factory-startup -P tools/blender/<tool>.py -- ...`, never over its input.

1. Rig: humanoids and beasts get Tripo's auto-rig (Studio, or `tools/tripo/tripo.py rigcheck` (free) then `rig [--type quadruped] [--spec mixamo|unreal|...]`, paid). A long limbless body Tripo refuses or rigs badly (leech, worm, eel): `tools/blender/chain_rig.py --bones 10`.
2. Check the skeleton before any clip: `./run.sh --headless --script tools/skeleton_probe.gd -- --model=res://PATH.glb` (bones and clips; decides whether a library can move onto the rig). `RetargetedBody` knows Meshy's, Tripo's and Mixamo's bone names: every humanoid pack plays on every humanoid body, fingers only where the body has finger bones. `tools/blender/retarget_check.gd` tries a new rig's names against an existing entry.
3. Clips: a humanoid takes the library's clips through the retarget (nothing to bake). A beast plays its own: quadruped `tools/blender/tripo_quadruped_retarget.py --source assets/animations/quaternius-animals/<Animal>.glb` (Bull, Cow, Deer, Donkey, Fox, Stag, Wolf: clip sources only, library not release, so run it in a library checkout), bird/snake/fish/beetle `tripo_body_clips.py --kind ...`, spider `tripo_spider_clips.py`, tentacled `tripo_tentacle_clips.py`, special mobs the `smob_*_clips.py` scripts; the shared curve and triangle budget is `clip_kit.py`.
4. Proportions on the same rig: `tools/blender/reproportion.py --preset ...` (or indemma-tripo-bodies `--proportions`).
5. New clips: the source under `keep/animation-packs/`, bake `./run.sh --headless --script tools/bake_animation_packs.gd -- --only=PACK`, then `tools/animation_inventory.py` (data/animations/inventory.json) and `tools/animation_library.py --check` (every pool names a known clip; writes coverage.json); `tools/store.sh push --only=animations` and `data/store.json`, provenance, on the branch.
6. Look: `./animlab.sh --model=NAME [--pack=...] [--fight]` (bodies, wields, clips, a demo battle) and `./demo.sh --stage=indoor|street|forest|cave|field|tunnel` (the game's explorer on a made-up map). Both open a window: ask first on someone else's screen; off-screen pictures under xvfb with `--capture=DIR` (each tool's header). Captures only as CAPTURES in `tools/machine.sh --show` allows.
7. Tests: `./run.sh --headless --script tests/animation_lab_smoke.gd`; then gate and hand over by [indemma-gate-and-hand-over](../../landing/indemma-gate-and-hand-over/SKILL.md) (`tools/quick_gate.sh --landing` once on the tip).
