---
id: "FIX.256"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
legacy_id: "FIX.256"
owner: "unassigned"
closed: "2026-10-22"
---

# FIX.256 — place_by_hand apply: refuse or warn when a spec is older than the hand layer it would overwrite
## Goal and scope

FEAT.83 step 6 made `tools/place_by_hand.py apply` work again (schema 4). The specs under tools/place_by_hand/ are older
than the hand layer: re-applying grey_havens.json loses later hand notes on 12 entries (step 6 worker, 2026-10-22). A
re-apply must never drop newer hand work silently: compare each entry the spec writes with the layer's current entry
(provenance/time or content); where the layer is newer or differs from what the spec last wrote, refuse that entry and
list it (or `--force` per entry), so a spec re-apply only changes what the spec still owns.

## Acceptance

- apply of grey_havens.json on today's layer changes nothing the 12 later hand notes hold, and reports them.
- A test on a made-up layer: a spec entry edited by hand afterwards is not overwritten without --force.

## Validation

The place_by_hand Python tests plus the new case; `tools/quick_gate.sh` with them.

## Handoff / resume

Updated: 2026-10-22
Done (branch fix/256-apply-guard): `tools/place_by_hand.py apply` keeps newer hand work. The one rule is `refuses()`:
an entry the layer holds that the spec would change is the spec's own only while its evidence ends with the spec's tag
and it holds no field the spec does not write (hand additions such as `frame`, `parent`, `grow`); a field without
evidence is the spec's only while equal; an entry the layer lacks, once the layer carries the spec's tag, was removed by
a hand. Refused entries are kept, listed ("refused N entries ... --force takes them") and `--force` takes them.
`PLACE_BY_HAND_LAYER=<file>` names a layer copy to try on.
Result: grey_havens.json on a copy of today's layer refuses 12 (space:elven-village with its frame/parent, 2 stack:
spaces a hand removed, 8 numbered spaces such as space:seagull-inn-2, and the size grow of mume:8358962).
Tests: tests/test_place_by_hand.py (made-up layer: rewrite kept, --force takes, hand removal kept; grey_havens on a copy).
Limit: a hand's new number in a field the spec writes, under the spec's own evidence tag, cannot be told from the spec's
own value (the layer records no time or hash); it is overwritten. Re-applying a spec extended since its first apply
needs `--force` for the new entries. Not landed; the shipped layer is untouched.
Next action: land after review.
