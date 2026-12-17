---
id: "FIX.687"
kind: "fix"
status: "parked"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.687 — test_gem_fit judges gem rows on the last baked world: a row whose rooms the branch moves (layout/found) is refused before the package bake
## Goal and scope

`tests/test_gem_fit.py` (Shipped) lays every `data/overlays/gems_hand.json` row on the LAST baked world
(`tools/gem_fit.py load_rooms()`: plates from `data/world/surface.json`). The quick gate runs before a package's bake, so
a branch that both moves rooms (a `tools/place_by_hand/*.json` spec taking rooms out of an instance, or a found refresh)
and adds a gem row on those rooms is refused: the rooms have no world plate until the package bakes. Seen 2026-11-28 on
feat/minhiriath-cabin-trunk (MAPEDIT.1298): `gem.minhiriath-castle lay: none of its rooms has a plate`. 11446 left
space:the-entrance-hall-3 by the branch's spec; the last bake still had it in the instance. Because s1128g failed the same
way, the castle row had to be split onto its own branch.

Owned paths: tools/gem_fit.py, tests/test_gem_fit.py.

## Acceptance

- The pre-bake dry fit judges a row against the world the package will bake. A row whose rooms have no plate in the
  last bake only because the branch's hand layers (layout_hand.json spaces' `add`/`rooms`/`state`, as against
  found.json's bake spaces) take them out of a space is reported "waits for the bake". It is not refused, and it is
  named in the test's output.
- Every other refusal stays red, including a row whose rooms have no plate for any other reason.
- The release verify's gem thresholds still check the real result after the bake (one rule for stage and verify).

## Validation

A fixture in tests/test_gem_fit.py covering two rooms that both lack a plate: the hand layer moves one out of a space
(it waits) and not the other (it is refused). Then `tools/quick_gate.sh`.

## Decisions and evidence

Asked by the coordinator (mume-19), 2026-11-28, after package s1128g and the Minhiriath hand-over: "fix it by root
cause: test_gem_fit should skip rows whose rooms the branch moves through found or layout specs ... report them as
'waits for bake'". When this lands, the castle row (saved on feat/minhiriath-cabin-trunk's history, commit 133d78153)
can come back in the same branch as its room moves.

## Handoff / resume

Updated: 2026-11-28
Commit: none
Implemented: nothing yet
Validation: none
Next action: implement in tools/gem_fit.py dry_fit() / the Shipped test
Blockers / unverified: whether found.json's bake spaces or layout_hand.json is the better "what the package bakes" source

## Closing note (2026-11-29, Cities Icons)

Parked: the only case (gem.minhiriath-castle, MAPEDIT.1298) was worked round by its own branch and has landed; no open branch both moves rooms and adds a gem row on them (Bree's gem keeps its rooms). Pick up when one does.
