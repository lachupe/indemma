---
id: "BAKE.143"
kind: "bake"
status: "done"
priority: "P2"
area: "fix"
renamed_from: ["FIX.1140"]
owner: "unassigned"
user_word: {"quote": "Close all of this", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# BAKE.143 — Land._json returns a fallback when a pack is missing instead of refusing
## Goal and scope

Bake reshaping, 2026-12-14: "Land._json fallback when a pack is missing (bake/layout/land_layout.py ~55-56)".

Filed for Bake reshaping, 2026-12-14 (goal 7, bake track). Records only; evidence gathered read-only on main 2b7852a4e1. Goal 7 (Bake reshaping track); stage backlog.

Fact and owner: see Decisions and evidence (cleanup of an existing fact; no new fact).

## Acceptance

- `Land._json` has no fallback: a missing pack refuses with its name; the :150-151 wrapper goes.
- Where a pack may honestly be absent (e.g. no ledges), its producer writes an empty pack, so absence is always an error.
- A ratchet in the style of tests/test_found_layer_sum.py NoFallback forbids a caught or tested-for missing land pack.

## Validation

The named tests of the change plus tools/quick_gate.sh; bake-touching changes go through the coordinator's package (workers do not bake).

Named checks: tests/test_found_layer_sum.py gains a NoFallback-style ratchet: a new test, test_land_pack_no_fallback.py (to be written by the fix: no caught or tested-for missing land pack in Land._json, absence is always an error).

## Decisions and evidence

- bake/layout/land_layout.py:62-71 `Land._json(name, fallback=None)` returns `fallback` when the pack is missing, on both the surface branch (:64) and the disk branch (:69, `os.path.exists`).
- Callers passing one: :109 `self._json("ledges.json", {})`; :150-151 a subclass wraps `_json` so that every read gets `{}` when no fallback is given.
- A missing pack then reads as empty land data instead of a refusal (the same class of bug as the found.json fallbacks, ADR 0354).

## Handoff / resume

Updated: 2026-12-14
Commit: none (record only)
Implemented: nothing yet
Validation: none
Next action: pick up on the bake track
Blockers / unverified: evidence lines read on main 2b7852a4e1; callers not opened one by one may add more

## Refresh 2026-12-22

Landed 2026-12-14 with FIX.1139 (the `cells`/`banks` second names on the land): 1db1528e86, merge 3ab8651f44. `Land._json(self, name)` (bake/layout/land_layout.py:62) takes no fallback. The handoff above ("nothing yet") is older than the landing. Reviewed before landing (the record did not say so): HOLD, answered in 30862e3fa3, no second verdict (<storage>/bake-split/neon/REVIEW-1139-1140-codex.md). Open: the named check (tests/test_land_layout.py).

## Closed by the user, 2026-12-25

> Close all of this

Source: in chat to Orga Small, 2026-12-25. Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
