---
id: "FEAT.138"
kind: "feature"
status: "done"
priority: "P2"
area: "architecture"
legacy_id: "FEAT.138"
owner: "unassigned"
closed: "2026-10-28"
---

# FEAT.138 — ARCH.3: the state moves with the code: a private_reach lint, the forwarder lint widened, the Split-files rule
## Goal and scope

Draft ARCH.3 of the 2026-10-28 review (umbrella FEAT.132; `mume3d-knowledge/proposals/review-2026-10-28/architecture/`,
pattern P1). Every October split moved functions into sibling files as `static func f(host)` reading the host's
private fields and kept forwarders "for one round"; the forwarder lint counted functions only.

Done (fix/arch3-private-reach, 6a30ee95e):
- `tests/architecture_smoke.gd` kind `private_reach`: `receiver._name` with a receiver other than `self`/`super`, per
  file over src/, tools/, tests/ (comments skipped; property proxies counted). Frozen at 2198 reaches in 227 files
  (src 1337, tools 96, tests 765; top: layout_land 93, ground_discovery 87, inventory_smoke 78, space_nesting 75,
  room_positions 63). Counts only fall; a file over its count fails naming the lines and the allowlist line.
- Kind `forwarder` also counts one-line `get: return a.b` proxies (205 -> 243: world_terrain 9 -> 37, settled_land 3 -> 13).
- Optional `"deadlines": {kind: "YYYY-MM-DD"}` in `tests/architecture_allowlist.json` (none set).
- `docs/current/architecture.md` "Split files": the state moves with the functions; a static helper over a host reads
  public members only; a forwarder goes at the next landing touching the file; worked example FEAT.88 part 2.

Not in this ticket: the conversions (ARCH.13's WorldTerrain proxy block, ARCH.14-17, ARCH.22); each lowers its counts in
its own landing.

## Acceptance

A synthetic file with a new private reach fails the smoke (checked with a temporary fixture, removed); the tree passes;
`quick_gate architecture_smoke` green. Caveat: the count is lexical (a same-class `other._x` counts too), frozen like the rest.

## Validation

architecture_smoke 5 checks pass; quick gate PASSED 65 s.

## Decisions and evidence

Open for the user: deadline dates per kind.

## Handoff / resume

Updated: 2026-10-28 CET
Commit: fix/arch3-private-reach
Implemented: as above
Validation: as above
Next action: none here; conversions under FEAT.132
Blockers / unverified: none
Proposed TODO / changelog text: ARCH.3: a private_reach ratchet (2198 reaches frozen, only falling) and the Split-files rule "the state moves with the code"
