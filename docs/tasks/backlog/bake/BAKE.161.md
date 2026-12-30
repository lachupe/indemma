---
id: "BAKE.161"
kind: "bake"
status: "superseded"
priority: "P2"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "a changed edge with a solved storey makes the story shifts again"}
topic_plan: "self"
fast_check: "tests/test_story_cache.py"
deep_check: "rehearsal bake, next normal bake"
closed: "2026-12-30"
superseded_by: "BAKE.153"
---

# BAKE.161 — The kept story shifts name no edge kind: with a solved storey a changed edge could leave an old shift
## Goal and scope

Request: the Bake session, 2026-12-22, board message 07fc094b95fe, on the independent review of BAKE.103: "the old hole of review section 5 (the story key names no edge kind, so with a solved storey a changed edge could leave an old story shift) needs its ticket, please file it as BAKE with your evidence".
Outcome: a kept entry of the story shifts is never read back after a change of the edges that its passes read.
Depends on: none. BAKE.156 and BAKE.153 change the same step; look at their state first.
Constraints: rules 4.1 and 4.9 of `docs/contracts/bake-rules.md` (a kept result hangs on everything its making read); a change of an edge that the passes did not read must not make the shifts again (rule 4.2).

Fact and owner: none changes.

## Acceptance

- With a storey that is solved, a changed edge table makes the story shifts again.
- With no solved storey, as today, a changed edge table leaves the kept entry in use.

## Validation

Fast: `tests/test_story_cache.py`, with a made-up story of each kind. Deeper: the rehearsal bake, the next normal bake.

## Decisions and evidence

Found by reading, at 7ff76dbb0e. It does not happen today: the code list of the newest kept entry on the test machine holds no `edge_pieces.py`, so its passes read no edges.

- `bake/shared/story_cache.py` `base_parts()` takes the digest of four kinds only: terrain fact, terrain fact of an area, relief, fact. No edge kind and no digest of the table.
- `bake/world_bake.py`, the land stage: `floors_only` holds only while no storey of the story is in its `solved` list. Otherwise the shifts' pass makes the coarse bodies from the whole edge table and takes the houses from it (`"edges"` of `solved`).
- So: a story with a solved storey, then a changed edge, all else equal. The key is the same, the kept shifts are read back, and they rest on the old edges.
- Not looked into: which map edit gives a solved storey, and whether the edges can move the shifts themselves or only parts the pass throws away. If only the latter, the pass need not read them, which is the better cure.

## Handoff / resume

Updated: 2026-12-22 (Europe/Berlin)
Commit: none
Implemented: nothing
Validation: none
Next action: find out whether the edges can move a shift at all
Blockers / unverified: inferred from the code, never seen happening

## Superseded 2026-12-30 by BAKE.153

No case is left: since 670c7332fd (2026-12-23) the kept story shifts are made only in the heights step of its own (5h, bake/land/heights_step.py), which declares no edge read and hands its trial passes no edges. Found by reading at origin/main 6e3ff35f04. A later pass of 5h that starts to read edges would bring the question back.
