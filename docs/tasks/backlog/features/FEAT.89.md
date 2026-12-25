---
id: "FEAT.89"
kind: "feature"
status: "done"
priority: "P3"
area: "assets"
legacy_id: "FEAT.89"
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.89 — Finger rigs for player bodies (trial parked)
## Goal and scope

Player bodies whose hands move: fingers that close round a weapon's grip, open, rest. The user, 2026-10-22: we
only need to know what we can do now; re-making or re-rigging the bodies waits until the tools are better, prices
lower and a release nearer. Owned paths: `tools/tripo/tripo.py`, `src/runtime/bodies/retargeted_body.gd` (SOURCE_BONES,
TARGET_RIGS), `tools/weapon_lineup.gd`, the player bodies in `data/races.json`.

## Acceptance

- A player body with finger bones grips each weapon kind on guard and in the swing (`tools/weapon_lineup.gd --close`).
- Bodies without fingers (Meshy, Tripo Mixamo, KayKit) animate as before.

## Validation

`tools/weapon_lineup.gd --body=elf_fingers --close` (and `man_fingers`, `meshy_open` to compare) on a display
(xvfb); `tools/quick_gate.sh` for the retarget change.

## Decisions and evidence

- Tripo's rig v3.0-20260909 (2026-09, "finger bones") gives a biped 61 bones in UE Mannequin naming, 5 fingers x 3
  bones a hand, all skinned. Only the v3 API has it, at `openapi.tripo3d.ai/v3` (our key; the `.com` host is China's
  and refuses it). `tripo.py rig` now uses it for bipeds by default; `tripo.py import` uploads a glb of ours for free
  (v2 STS token + import_model), so a Meshy body can be rigged without re-making it.
- Costs (credits): Tripo P1 model 50, rig 25, rigcheck/import 0, preset animation 10 (not needed: the library animates
  bodies); a picture edit on Meshy nano-banana-2 6. All 48 Meshy player bodies re-rigged ~1,200 Tripo credits;
  re-made and rigged ~3,600. Re-making a body means rigging it again.
- The rig names match the Universal Animation Library's own (only `head` and twist bones differ), so its clips move
  the fingers once SOURCE_BONES maps them to the humanoid profile (done on the branch).
- Fingers need a model with separate fingers, so a picture with open, slightly spread hands. Our player pictures were
  drawn with closed fists (`images/*/figures/*.png`); the Meshy bodies' hands are mittens of 10-30 vertices a finger
  that fold into a lumpy fist. The trial elf: the noldor elf warrior picture edited to open hands
  (`images/unsorted/elf-warrior-male-fingers.png`), Tripo P1 at 6,000 faces: 60-70 vertices a finger, a clean fist.
- Godot lineup (2026-10-22, desktop): both trial bodies close their fingers round the grip in the swings and on the
  bow. Gap: on guard the fingers stay at rest, because the guard and weapon clips come from KayKit, which has no
  fingers: the elf's open hand floats by the hilt. Needs a held-weapon finger pose over those clips.
- Open: the re-rigged Meshy man's texture looks washed out, as if half transparent, after Tripo's rig and
  `meshy_finish.py` (not looked into). The elf's long cloak stretches sideways in some poses.
- KayKit's clips stay (the user, 2026-10-22): many unarmed or peaceful bodies keep them so that figures differ a
  little. Only 28 of the Knight's 76 clips plus 4 bow clips are baked today (the weapon ones); its locomotion,
  sitting and lying were left out as the UAL has them, and would have to be baked for that variety. Their fingers
  stay at rest; where a finger body needs a grip, a UAL clip or a held finger pose takes over.
- Tripo P2 (`P2-20260801`, preview, API): quad topology "for games and real-time", 48-50,000 tris or 48-25,000 quads
  (`tripo.py image3d --version P2-20260801 [--quad]`), 100-130 credits a model (P1: 50). Parked (the user,
  2026-10-22): when taken up, make the same open-hand elf with P2 (110) and rig it (25), and compare finger creases,
  cloak and size with the P1 elf (Noldo_Warden_Tripo).
- The elf from the trial is the elven knight's body: `Noldo_Warden_Tripo.glb` (pinned in mobs.json, things record,
  provenance `tripo-finger-rig-2026-10-22`). Its long cloak is skinned partly to the arm bones and stretches when an
  arm swings out: re-weight it to spine/legs in Blender, or give it spring bones.
- Tripo Studio (web, the user, 2026-10-22): the free plan (200 credits) makes P2 models but exports nothing usable:
  no download with a skeleton, and the open-hand orc could not be downloaded at all; free models are public. Max: €18
  the first month, then €81, 25,000 credits (~160 rigged P2 bodies at ~150 each), private models, commercial use,
  batch generation and export. Team: €119 for 3 seats, 90,000 credits in all. Studio work is by hand (batches);
  credits likely separate from the API's. Not decided; if taken: prepare the open-hand pictures first, then one month
  of Max, cancel the renewal. Meshy: Ultra for €9 a month from 2026-11-06 (a retention offer).
- Meshy's rig still has no fingers (24 bones). Universal Animation Library: we use the free Standard builds; UAL1 Pro
  ($9.99) and UAL2 Source ($14.99) add the rest of the clips and the .blend.

Pictures: `storage/finger-test/` (Blender finger curl sheets, lineups and hand close-ups). Tripo jobs:
`keep/tripo/man-warrior-male-fingers`, `keep/tripo/elf-warrior-male-fingers`.

## Handoff / resume

Updated: 2026-10-22 (Europe/Berlin)
Commit: branch `tripo-rig-v3` (see the branch tip); the two trial models are not committed: they sit in the
worktree `indemma-tripo-rig-v3/assets/creatures/tripo/{Man,Elf}_Fingers_Tripo.glb` and on the desktop in
`~/mume/indemma-tests` (from `keep/tripo/*/rigged.glb` by `meshy_finish.py --texture 256`, the elf with `--turn -90`).
Implemented: tripo.py v3.0 rig + import step; finger bones in SOURCE_BONES and a TARGET_RIGS entry for Tripo's
unreal rig; two lineup bodies (their models absent on main: the lineup names them only for this trial).
Validation: weapon lineup by eye on the desktop (pictures above); `tools/quick_gate.sh --base=origin/main` PASSED
at 8af4f1006 on the desktop (13 of 13 tests, 69 Python modules; log `~/mume/storage/finger-test/quick_gate.log`
there). Again PASSED at a10a662e0 (14 of 14 tests, 71 Python modules; `quick_gate2.log`), after the elven knight's
model, picture and store record (store a4675977; its record also names the newer world `height_fine-b57783a1.bin`
another machine pushed: take the newer side on a store.json conflict). For the Coordinator: branch `tripo-rig-v3`,
ready to land; the lineup's two `*_fingers` bodies need the
models above, which are not on main (the lineup's other bodies are unaffected).
Next action: none until the user takes it up; then the held-weapon finger pose, then decide re-rig vs re-make.
Blockers / unverified: man texture; cloak; no player body uses a finger rig yet.
Proposed TODO / changelog text: Tripo's new finger rig tried on two player bodies (2026-10-22): `tripo.py` rigs
bipeds with v3.0 (five fingers, Unreal naming) and imports our own models; the animation library's finger bones now
retarget onto any body that has them. Parked until bodies are re-made with open hands; the guard needs a grip pose.

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
