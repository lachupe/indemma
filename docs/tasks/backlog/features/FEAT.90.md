---
id: "FEAT.90"
kind: "feature"
status: "done"
priority: "P2"
area: "assets"
legacy_id: "FEAT.90"
owner: "unassigned"
closed: "2026-10-29"
---

# FEAT.90 — Animation lab: any model, any pack's clips, weapon, demo battle
## Goal and scope

A standalone lab (`./animlab.sh`, `tools/animation_lab.gd`, `tools/animlab/`) for comparing animation packs on our own
bodies: pick any rigged model (filtered by use in the game, source, rig/fingers, name), what it wields, a pack and one
of its clips (lengths shown, speed slider), an opponent, and a scripted demo battle with Reset. Bare floor and orbit
camera; no map or MMapper. The demo studio (`./demo.sh`, `src/demo/`) is unchanged. How-to:
[animation lab](../../../current/animation-lab.md). Owned paths: `animlab.sh`, `tools/animation_lab.gd`,
`tools/animlab/`, `tools/bake_animation_packs.gd`, `data/animation_packs.json`, `tests/animation_lab_smoke.gd`,
`RetargetedBody.KEVIN_BONES` / `bake_rig_clip()`, the `assets/animations/{kevin,m2m}_*` store folders.

## Acceptance

- `./animlab.sh` opens the lab; any listed humanoid model plays any clip of any humanoid pack; fingers move where the
  body has finger bones (the Tripo finger bodies, where installed).
- A weapon and a shield hang as the game hangs them; the demo battle runs to the end and Reset stands the two apart.
- Filters narrow the model list; animal sets play only on bodies with their bones.
- The game's own library and figures are unchanged (KayKit's bake goes through the same code, generalised).

## Validation

`./run.sh --headless --script tests/animation_lab_smoke.gd` (32 checks: lists and filters, every baked humanoid pack's
tracks on the library's bones, a Kevin clip turning a finger body's index finger (the Tripo finger elf where
installed, else the Bestiary's Puglin; both passed), sword attach, the Mesh2Motion fox,
the battle to its death beat with a clip for every beat, Reset). Off-screen xvfb pictures on the desktop (2026-10-22,
`~/mume/storage/tmp/animlab/`): the elf on Kevin's guard with a sword, a full battle elf against a Meshy orc (31
frames), the elf's open hand at the game's idle and its fist on Mesh2Motion's bow hold. Quick gate: see the handoff.
Visual acceptance in a window is the user's.

## Decisions and evidence

- Packs are baked once onto the animation library's rig (`tools/bake_animation_packs.gd`), the way KayKit's clips
  are: `RetargetedBody.bake_kaykit_clip()` became `bake_rig_clip()` with a bone map (KayKit's bake is unchanged). The
  Kevin Iglesias FBX files read directly with Godot's FBXDocument (metres, Y-up, T-pose), so no Blender step. A whole
  bake of all packs takes about 7 s on the desktop.
- Baked: Mesh2Motion human base/addon/mocap 87/75/16 clips (51/26/3 with moving fingers), Kevin Iglesias Melee 94 (16),
  Archer 136 (78), Soldier 128 (84), Throwing 103 (68), Crafting 62 (40), Spellcasting 90 (56), Basic Motions 118
  (80), Dwarf Melee 96 (9); eight Mesh2Motion animal sets on their own rigs (73 clips). About 27 MB, in the store's
  `animations` pack (store commit 8cfa74f0); provenance in `data/asset-provenance.json` (Kevin: no redistribution).
- Mesh2Motion's `static/models/model-*.glb` are bare meshes; the skinned animal bodies are the meshes inside the
  animation files, kept as `assets/animations/m2m_<animal>/<Animal>_Mesh2Motion.glb` (not in the creatures pack: an
  unpushed branch had pushed a newer creatures pack, FEAT.89's Noldo_Warden_Tripo, and overwriting it would have
  dropped that body from the store's tree).
- Kevin's weapon clips hold a fixed grip, so fingers are posed rather than moving in most melee clips (16 of 94); his
  run clips come twice, the "_RM_" copy with root motion (the battle never picks those).
- Battle clips are picked by name (`tools/animlab/lab_battle.gd` INTENTS and WIELDING); a pack lacking a beat (Kevin
  Melee has no cast or incapacitated clip) falls back to the game's library, and the log says which clip played.
- Fixed after the user's first look (2026-10-22): the finger elf, dead, lay a metre in the air. Its cloak is skinned
  to its shoulder bones and reaches the whole height from them, and the hip motion lifts a lying body until its lowest
  skin is on the floor. RetargetedBody's skin reading now leaves out skin further from its bone than the bone's length
  and LOOSE_SKIN (0.2) of the height: the elf's dead hips came from 1.1-1.4 m to 0.33-0.37 m; the Meshy man's (0.22 m)
  did not move; animation_floor/animation/people/hands smokes pass unchanged. The game's figures get the same fix.
- The two Tripo finger bodies are not in the store (FEAT.89 parked them); the lab lists them where they are installed
  (the desktop's `mume3d-tests`).

## Handoff / resume

Updated: 2026-10-22 (Europe/Berlin)
Commit: branch `animation-lab` (see its tip), cut from origin/main with `tripo-rig-v3` (FEAT.89) merged in for the
finger bone map.
Implemented: lab, bake tool, pack table, KEVIN_BONES and bake_rig_clip(), smoke test, how-to, provenance; store
`animations` pack pushed (store commit 8cfa74f0) and recorded in `data/store.json`.
Validation: `tools/quick_gate.sh --base=origin/main animation_lab_smoke` PASSED at bd7ea840b on the desktop (4 of 4
tests, 19 Python modules; log `~/mume/storage/tmp/animlab/quick_gate.log` there). A first gate failed the
architecture ratchet (two `StandardMaterial3D.new()`, now MaterialLibrary; the body's feet-on-floor line allowlisted).
Landed on main up to 91487860a (the Coordinator, CHANGELOG "animation lab"). Not yet on main, for the Coordinator:
the cloak fix (2215bbda1: RetargetedBody.LOOSE_SKIN, game figures too) and animlab.sh without run.sh's 15-minute
limit (feba7f626: the lab was stopped mid-session), branch tip 17429f58a (main merged in); `tools/quick_gate.sh
--base=origin/main animation_lab_smoke animation_floor_smoke animation_smoke animation_people_smoke
animation_hands_smoke` PASSED on the desktop (8 of 8; log `~/mume/storage/tmp/animlab/quick_gate2.log` there).
Proposed changelog text: a lying body is no longer held up by a cloak or other loose skin (the finger elf lay dead a
metre in the air); the animation lab no longer closes itself after 15 minutes.
Next action: the user tries `./animlab.sh` and compares packs; Mixamo clips when fetched (keep/animation-packs/mixamo).
Blockers / unverified: no window run looked at by the user; the Kevin finger poses checked by numbers (index finger
turns), not by eye; the `tripo-rig-v3` branch lands with this one (or first).
Proposed TODO / changelog text: Animation lab (`./animlab.sh`): any of our bodies, any clip of the game library,
Mesh2Motion (CC0) and eight free Kevin Iglesias packs (baked onto the library's rig, fingers included), weapons, an
opponent and a scripted demo battle with Reset, to choose packs for combat and peaceful variety.
Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): done; the animation lab landed
