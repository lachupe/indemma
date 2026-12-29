---
id: "FIX.2197"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
requests: ["0e6f48e96803042646f82c7808a8ca6e", "49979c07402739c6f64b1da9ab6f440d", "f906e676f24ae959f016b79aa4054b1e"]
verification: {"visual": "The columns, peak and ceiling remain visible."}
topic_plan: "self"
fast_check: "instance_surround_smoke"
deep_check: "Inspect 97325 both ways, 61 north and 69 up in first person"
implementers: ["01a2ba4d-b192-75e2-bff2-b749acf4a276"]
landed: "8e5e36653943 2026-12-29"
review: {"reviewer": "codex-canopy-review", "model": "Codex high", "day": "2026-12-28", "sha": "5cdca07722fe", "verdict": "land", "check": ["place_envelope_smoke", "ceiling_halls_smoke"], "source": "storage/ered1228/canopy-review2.md and canopy-review1.md. Shared ceiling and tower clearances.", "topic": {}, "recorded_by": "01a2ba4d-b192-75e2-bff2-b749acf4a276", "landed": "8e5e36653943 2026-12-29"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# FIX.2197 — Black geometry obscures Dum Khazdul, the mountain in Gabil Felak and the ceiling in Kizdin Crafts

## Goal and scope

Identify and remove the geometry across the sightlines in the three reported rooms. Preserve the graded floor in FIX.2181, interior darkness and the neighbouring storeys.

## Acceptance

- The lower floor, pillars and arch remain visible across Dum Khazdul. The mountain in Gabil Felak clears the overhead geometry and Kizdin Crafts shows the vault above its walls.

## Validation

Capture rooms: 97325, 61, 69

## Covers

Blue Mountains, 2026-12-28. Reporter 86c4c606.

| Room | Request | Picture |
| --- | --- | --- |
| Dum Khazdul (97325) | Hmm, not fixed. Dom Khazdul is still ripped | <keep>/finds/request-pictures/0e6f48e96803042646f82c7808a8ca6e.webp |
| Gabil Felak (61) | tops of the mountains are also coverred | <keep>/finds/request-pictures/49979c07402739c6f64b1da9ab6f440d.webp |
| Kizdin Crafts (69) | ceiling here as well | <keep>/finds/request-pictures/f906e676f24ae959f016b79aa4054b1e.webp |

The westward 97325 picture also shows cut pillars. The eastward fixture on FIX.2181 still shows a wedge after the floor correction. Check the same obstruction in 61 facing the model bm_zirakzigil and 69 looking upward. Preserve shadowed headroom, the lower landing and the exit to the west.

## Independent review 2026-12-28 · 5cdca07722fe · codex-canopy-review

- reviewer: codex-canopy-review
- model: Codex high
- day: 2026-12-28
- sha: 5cdca07722fe
- verdict: land
- check: place_envelope_smoke, ceiling_halls_smoke
- source: storage/ered1228/canopy-review2.md and canopy-review1.md. Shared ceiling and tower clearances.
- recorded_by: 01a2ba4d-b192-75e2-bff2-b749acf4a276

## Godot results 2026-12-28

The camera ray hit Gabil Felak's canopy 5.65 m from the eye in 97325. Seven captures on 5cdca07722 with the one-room 97313 grade trial, under <storage>/ered1228/headroom/checked. East and west clear of the wedge, 61 shows the silver peak, 69 shows its vault. Red peak too dark in the wide shot. The east wall gap above the masonry and the upper ramp sightline need checking on the full bake. Gate passed 9 of 9 in 133 seconds.

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
