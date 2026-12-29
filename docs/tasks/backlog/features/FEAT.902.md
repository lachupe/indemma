---
id: "FEAT.902"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "House kit"
verification: {"scenario": "Under Tharbad's north gate the lid is off, the walls stay, the figure is seen; outside the gate stands whole"}
topic_plan: "self"
fast_check: "tests/gate_tower_smoke.gd"
deep_check: "gate-run.sh views on the rented machine"
implementers: ["House kit", "bc410bdf-7d74-5f6b-bc84-caa0fd7f992c"]
stage: "in-progress"
branch: "feat/gate-lids-1229"
worktree: "mume3d-hk-sight-1229"
assignment: {"session": "bc410bdf-7d74-5f6b-bc84-caa0fd7f992c", "name": "House kit", "machine": "archalpha", "worktree": "mume3d-hk-sight-1229", "branch": "feat/gate-lids-1229", "started": "2026-12-29T18:40:35Z"}
---

# FEAT.902 — Gates you walk through open like houses: a ceiling and a lid that comes off while you stand inside
## Goal and scope

Request: the user, 2026-12-29, asked what the gate of Tharbad should do when they stand under it (front faint and the rest solid; the whole gate faint; all solid): "I think we need to handle such places as other homes. There should be a ceiling, a lid, which then "hides"". Before: MAPEDIT.1704, 2026-12-29, room 11543: "When entering the nice, massive gate. The actual gate disappears. Feels awkward. Lets discuss". This replaces the earlier wish of MAPEDIT.485 ("make it transpared whe char enters it") for the gate as a whole.
Outcome: a gate or gatehouse one walks through behaves as a house does. From outside it stands whole. With the figure inside, its lid (what stands above the ceiling of the passage) is taken off, and its walls stay: solid, and faint only where they stand between camera and figure, by the one rule for walls. On leaving, the lid is back. The gate leaves stay visible.
Places: Tharbad's north gate (11543) first, as the only one drawn as a tower that fades whole; then every other gate room with something built over the way, found by a count of the map.
Constraints: ADR 0311 (one sight rule for all closers), ADR 0501 (which rooms are one building), FIX.2247 (no wall goes whole). No second lid mechanism: the lid follows the rule house lids follow.

Fact and owner: the gate tower's shape is bake/shared/gate_tower.py; its model is built by tools/house_lab/city_towers.py; its fading is SideKitDraw.FADE_OVER.

## Acceptance

- 11543 with the figure inside, camera from the south and from the north: the figure is seen, the lid is off, the gate still reads as a massive gate with its walls and leaves.
- 11543 from the rooms before and behind it: the gate stands whole and solid, but for what stands in the way of the camera.
- Each other place found by the count is listed with what it does today and what is changed.

## Validation

tests/gate_tower_smoke.gd (lid off inside, back outside, body never goes whole); pictures of the views above; a look by the user.

## Decisions and evidence

- 2026-12-29, the user: as homes, a ceiling and a lid that hides (quoted above). The ADR goes with the landing.
- Picture of today's state on the package of the evening: the front of the gate hides the figure (storage/rented/results/integration-bake-1229-1300-1229-174322-3759115/pics/1704-11543.png).

## Handoff / resume

Updated: 2026-12-29 18:45 CET
Implemented: nothing yet
Next action: split the gate tower into body and lid, then the count of other gates
Blockers / unverified: whether the split needs a bake is open

## Note 2026-12-29

Engine run at 44923d6780: 9 pictures good (lid off inside, side in the way faint, whole tower from outside); gate_tower_smoke 2 of 435 checks red: the arch box was too high after the review; corrected on fix/see-through4-1229, which now carries FEAT.902 too. Pictures: storage/topics/old-kits-1229/gate-pictures/sheet.png. Waits for the user's look and a rerun.

## Note 2026-12-29

Rerun on fix/see-through4-1229 @ 8a559241d7: gate_tower_smoke green; low cameras good. Waits for the user's look only.

## Note 2026-12-29

The user on the gate pictures (2026-12-29): "Tbad gate seems ok, the others though do nit let you see much. The image is distorted too much." Gate accepted; which other pictures and how faded walls should look: asked.

## Note 2026-12-29

Handed over 2026-12-29: fix/see-through4-1229 @ 8a559241d7. Gate reds are the same 20 checks as on integration/bake-1229-1300 @ edaa4de377.
