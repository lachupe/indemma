---
id: "FEAT.111"
kind: "feature"
status: "superseded"
priority: "P2"
area: "feature"
legacy_id: "FEAT.111"
owner: "unassigned"
closed: "2026-10-29"
---

# FEAT.111 — Partial bake: re-bake only what a change reaches, spreading until it settles
## Goal and scope

A map-edit pack that moves a few rooms re-bakes only the land the change reaches, not the whole map (today a release
bake is 12-14 min plus the map tier, and a pack with a red round pays it twice). The user, 2026-10-25: "Partial bake -
sounds like a great idea. I guess this requires some sort of spreading changes calculator, which settles, when changing
settles down? Because, on room changing type of side may trigger a wave of changes around it, right? And if a rule
changes - then adjust more, right?"

Shape: start from the changed rooms (the hand layers' and found.json's diff against the last release's inputs); each
bake stage declares how far a change reaches (smoothing kernels a few cells, a river downstream, a side kind its run
along the border, a chasm its group); re-bake the marked tiles; where a stage's output differs from the last release,
mark its neighbours and repeat until nothing changes. Stages that are global by nature (the sea mask, the story height
solve) or a changed rule's code fall back to the full bake, or to the rule's own reach where it is narrow (e.g. only
fall rooms). Owned: bake/, tools/world_bake.py, bake/release.sh.

## Acceptance

- A partial bake of a pack equals a full bake of the same inputs byte for byte in the files it writes (bake/compare.py),
  on at least three real packs (a squeeze, a moved room on the land, a side change).
- It reports the tiles and stages it re-baked and why (the spreading rounds), and falls back to the full bake with the reason.
- Wall time for a small pack well under the full bake (target: a few minutes).

## Validation

compare.py against a full release bake per test pack; the map tier on the partial world; quick gate with the bake tests.

## Decisions and evidence

- 2026-10-25: filed after the map-edit pack's two bake+tier rounds (coordinator session); FEAT.107 made the full bake
  1315 s -> 731 s, the land stage is still over half of it.

## Handoff / resume

Updated: 2026-10-25
Commit: none
Implemented: nothing (filed)
Validation: none
Next action: after FEAT.91 package 11; measure per stage how far a change reaches.
Blockers / unverified: whether the height solve can be made local.
Proposed TODO / changelog text: Partial bake for map-edit packs (FEAT.111).
Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §2): superseded; partial offline bake = stamp-resume + manifest; merged into FEAT.133
