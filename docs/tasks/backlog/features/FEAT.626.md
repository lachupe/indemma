---
id: "FEAT.626"
kind: "feature"
status: "done"
priority: "P2"
area: "presentation/graphics"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Keep relief and colour across zoom and clear on instance entry", "scenario": "Atlas Off and Auto persist and respond live without changing overlays"}
topic_plan: "docs/plan/visuals-track.md"
fast_check: "map_areas_smoke and graphics_settings_smoke"
deep_check: "Compare the same world pose on both lighting paths, enter Bree and return at survey distance"
landed: "f2f3a2fc2fa0 2026-12-15"
implementers: ["01a27933-e09a-7701-89c7-569e1def750d", "8a4720e5-4b8c-5511-b19f-daf42d23a017", "Graphics"]
review: {"reviewer": "fresh indemma-reviewer subagent, wrote no code", "day": "2026-12-23", "sha": "3d9398a7b9ec", "verdict": "land", "check": ["test_atlas_wood_cue.py"], "remaining": "The marsh farther out needs a baked open-water share (BAKE.186); frame time not measured", "source": "storage/topics/bree-finish/1223/atlas-look-review.md", "topic": {}, "recorded_by": "8a4720e5-4b8c-5511-b19f-daf42d23a017"}
user_word: {"quote": "Close all of this", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.626 — Living atlas trial — preserve 3D relief and paint regional terrain beyond Nearby in the open world
## Goal and scope

Advanced Graphics, 2026-12-15. “Height, the atlas has to keep height!” The user asked for more room-derived terrain and colour, little ink and paper, and a later transition in the big world. Continue [FEAT.624, advanced graphics](FEAT.624.md) with the first [live terrain experiment](../../../plan/living-atlas.md#keeping-the-atlas-in-3d). ADRs 0011, 0017, 0069, 0293, 0373 and 0377 apply. Trial the boundaries of proposal 0376 behind Graphics → Atlas. This pass changes the material only. Later work on route classification, forests and settlement symbols stays in the epic.

Fact and owner: new camera.atlas_amount in CameraController.atlas_amount.

## Acceptance

- Off is the default. Auto persists independently of quality presets, takes effect live and explains scope and shader work.
- Auto leaves Nearby, first person, missing or changing frames and every instance untouched. Return to the world at the same effective zoom restores the blend. The zone overlay remains independent.
- Preserve the existing mesh, heights, slope directions, occlusion, discovery, weather, picks and lighting options. Emphasise regional colours, actual road and water coverage and broad slopes without a new pass, sampler, load or bake.
- Compare on and off at fixed poses, including the ridge silhouette and a portal transition. No pale wash, sliding marks or abrupt steps.

## Validation

Capture rooms: 117097 117078 7058
Run map_areas_smoke for zoom, frame and material behavior and graphics_settings_smoke for persistence and control. Compare near and far on the same renderer. Wider acceptance includes the [topic checks](../../../plan/visuals-track.md#topic-acceptance), matched GPU timings, renderer fallbacks and an outward and return journey.

## Decisions and evidence

The first trial uses a logarithmic blend over effective view size 460 to 1500 from the offline study. These are engineering choices for comparison. No region-specific rules or new discovery data.

## Handoff / resume

2026-12-15 Europe/Berlin. First trial on feat/atlas-terrain-dec15. Visual judgement and broader performance evidence pending.

Implemented the frame and effective zoom checks, persistent opt-in switch and shared sampled terrain shader. Existing colour and coverage inputs supply the palette and road, marsh and water contrast. Dark green grouping is a colour cue only. No new label, hidden route or geometry inputs. The first shader compile caught an argument name collision. Renamed it and reran both headless checks successfully (25 area checks, 616 graphics checks). GPU timings, final appearance and independent review remain open.

2026-12-15. Landed in 51c0166d09. [In-game measurements, images and limitations](../../../plan/living-atlas.md#first-live-terrain-trial) from f2f3a2fc2f confirm the effective zoom blend on all eight rings and clearing on a real frame change into Bree. The test jumped between rooms. The square colour transitions and distant specks occur in both treatments. See FIX.586 (distant black specks). Visual approval, player travel, depth and picking comparisons and the other rendering methods remain open.

## The user's verdict, 2026-12-23

The user tried Atlas on Auto: 'i tested it, but did not notice much effect, to be honest. Shall we ramp it up a big? Distance where it starts to apply lower and effect stronger?' Next: start the blend closer than view size 460, reach full strength earlier than 1500, and make the treatment plainly stronger. Off stays the default until the user has seen it.

## Nearby gets a light touch, 2026-12-23

The acceptance line that Auto leaves Nearby untouched is replaced by the user's newer wish ('Distance where it starts to apply lower and effect stronger'): the blend runs from view size 250 to 800, so Nearby (340) gets about 17 %. Instances, first person and changing frames stay untouched. docs/plan/living-atlas.md still names 340 as plain and 460 to 1500; it follows when the user has accepted the look.

## The user's decision 2026-12-23

The user, 2026-12-23 about 21:17, in the Graphics session, after the before and after pictures: "3 i think so. it looked very vivid to me" (asked: calmer, less yellow open grass, and landing once its tests pass; built as vec3(0.98, 1.1, 0.66) in atlas_colour()).

## Independent review 2026-12-23 · 3d9398a7b9ec · fresh indemma-reviewer subagent, wrote no code

- reviewer: fresh indemma-reviewer subagent, wrote no code
- day: 2026-12-23
- sha: 3d9398a7b9ec
- verdict: land
- check: test_atlas_wood_cue.py
- remaining: The marsh farther out needs a baked open-water share (BAKE.186); frame time not measured
- source: storage/topics/bree-finish/1223/atlas-look-review.md
- recorded_by: 8a4720e5-4b8c-5511-b19f-daf42d23a017

## Closed by the user, 2026-12-25

> Close all of this

Source: in chat to Orga Small, 2026-12-25. Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
