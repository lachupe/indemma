---
id: "FIX.209"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.209"
owner: "unassigned"
closed: "2026-10-15"
---

# FIX.209 — props_golden_smoke red on main: A Small Bridged Stream (1764)'s bridge evidence after FIX.50
## Goal and scope

`props_golden_smoke` (map tier) red on main aeb743a5f (`/home/aza/mume/storage/final-aeb743a5f/map/props_golden_smoke.log`):
"1 changed: A Small Bridged Stream (1764): the same 3 items, a detail of one differs". Owned path:
`tests/golden/props_rooms.json`.

## Acceptance

- props_golden_smoke green with only room 1764's record changed.

## Validation

Run in the worktree: report `0 added, 0 removed, 1 changed (15666 recorded, 15666 now)`, the one change 1764.
`tests/accept_golden.sh --map=/home/aza/mume/adra.xml props_golden_smoke "..."`: ACCEPTED, 9 checks ok. The golden
diff is the header's totals (dump sha256 be00abe8... -> ea917e44...) and 1764's fingerprint (bf54bf4a0d85 ->
ac3d78e6eccb), its three item ids unchanged.

## Decisions and evidence

The dump's 1764 line: `reading:bridge@north#0`'s evidence now carries FIX.50's words ("Left open by the town roofs
(FIX.50, 2026-10-15; one of the six A1 doubts, decided by its words) ..."), from data/overlays/readings.json as
73fb678fe (FIX.50) wrote it; found refresh fe3c328c8. A meant change; nothing else in the dump moved.

## Handoff / resume

Updated: 2026-10-15 (CEST)
Commit: on branch mume-da/final-three, the golden commit "Golden (props_golden_smoke): FIX.50 (fe3c328c8) ..." (alone)
Implemented: the props golden accepted for 1764.
Validation: props_golden_smoke ok.
Next action: none
Blockers / unverified: none
Proposed TODO / changelog text: "props golden follows FIX.50 (FIX.209): A Small Bridged Stream (1764)'s bridge
carries its new evidence; nothing else changed."
