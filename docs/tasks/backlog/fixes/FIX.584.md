---
id: "FIX.584"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Shaders track"
landed: "ba8245b462e0 2026-12-26"
review: {"reviewer": "independent reviewer a2d67d27d47d424d3 (read only)", "day": "2026-12-26", "sha": "ba8245b462e0", "verdict": "land", "check": ["test_road_surfaces.py", "test_land_tiles_set.py"], "source": "<storage>/topics/shaders-1221/land-painter/land-2-review-late.md", "landed": "ba8245b462e0 2026-12-26", "topic": {}, "recorded_by": "fbdd83b1-4529-51e6-b165-46e239402316"}
implementers: ["fbdd83b1-4529-51e6-b165-46e239402316"]
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.584 — A dark smear along the Greenway just north of Bree 117098

## Goal and scope

Found by the coordinator's distance-dial check, 2026-11-20: a blurry dark streak along the road north of 117098, and a
near-black pond to its west; smoke, a ground patch or a dark paint. Pictures on arch: the sibling storage/check294/woods/117098-z170.png,
the sibling storage/check294/sides/117098-shoulder.png, storage/check294/woods/117098-low.png.

## Goal and scope

<Observable behavior; owned paths; relevant contract/design links.>

## Acceptance

- <Behavior or invariant distinguishing success.>
- <Compatibility requirement when relevant.>

## Validation
Named checks: a new test: test_no_dark_ground_smear.py (to be written by the fix: no ground patch or paint along a road is darker than the land beside it by more than a set margin).

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Preserve existing FIX/MAPEDIT/FEAT IDs when migrating from TODO.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Capture

Capture rooms: 117098
Look from the south at the road north of Bree.
## State note (2026-12-17, old bugs batch 9)

Still open, unjudged: the filing pictures (storage/check294) are gone and no later picture of 117098 at that zoom was found.
Picture wanted: 117098 at zoom 170 looking north along the Greenway, and its shoulder view, on today's main; compare with
FIX.586's specks (the same area) before deciding whether it is a cause of its own.

## Cause found 2026-12-25 (Bugfixing)

road_surface.gdshaderinc:135-139 turns the stone colour of flagstone and setts roads through srgb_tone (power 2.2) although that code already works in screen colours, so it is darkened twice: (0.455, 0.442, 0.41) is drawn as (0.177, 0.166, 0.141), near black, while the same stone on a floor is (0.416, 0.395, 0.360). The smear north of 117098 is room 116848, 'paved with smooth stones'. The class: 120 road rooms with flagstones or setts; 28 rooms with dwarven tiles are a little too dark. None of the words read asks for a dark road, except 118037 ('dark squared stones'), which should then be a fact of that room. PERF.216 carries the same fault on (STREET_TONE_POWER = 2.2 at fbba4b5fc2) and the Shader session has asked the user about the near-black paving. Not cured here, so that there are not two cures. Acceptance: power 1.0, tiles and rows made again; the brightness of a flagstone road within 15 % of the same stone on a floor; dwarven tiles about 0.38, not 1.0; picture 117098 looking north at zoom 80. No render with the cure was made. Findings: <storage>/topics/bugfixing-1224b/584-findings.md

## Independent review 2026-12-25 · 263fdf463c · independent reviewer aa11abc9b993b8f6e (read only)

- reviewer: independent reviewer aa11abc9b993b8f6e (read only)
- day: 2026-12-25
- sha: 263fdf463c
- verdict: land
- check: test_road_surfaces.py, test_road_builders_stones.py
- remaining: Nothing of this ticket; looked at on the landed world in room 118037, on the East Road and north of Bree.
- source: <storage>/topics/shaders-1221/land-painter/land-2-review.md
- recorded_by: fbdd83b1-4529-51e6-b165-46e239402316

## Independent review 2026-12-26 · ba8245b462e0 · independent reviewer a2d67d27d47d424d3 (read only)

- reviewer: independent reviewer a2d67d27d47d424d3 (read only)
- day: 2026-12-26
- sha: ba8245b462e0
- verdict: land
- check: test_road_surfaces.py, test_land_tiles_set.py
- source: <storage>/topics/shaders-1221/land-painter/land-2-review-late.md
- recorded_by: fbdd83b1-4529-51e6-b165-46e239402316

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
