---
id: "FIX.2149"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "No code reads a settlement socket row; Bree looks the same"}
topic_plan: "self"
fast_check: "the renamed smoke, test_socket_bed.py"
deep_check: "structure_dial_smoke and a picture pair at 117097 east"
track: "Bugfixing"
---

# FIX.2149 — Delete the small town drawing (SmallTown): no place uses it since Bree has its own miniature model
## Goal and scope

Request: the laptop's bugfix session, 2026-12-28: "the second half of that test always skips with 'the bake at hand draws no settlement'".
Outcome: the drawing of a town from outside out of its own houses (src/runtime/houses/small_town.gd) is removed. No socket row on the map
carries `settlement` any more: commit 89a6985636 (2026-12-26) gave gem.bree the model building:bree-small, and it was the only one.
Constraints: Bree's miniature itself stays as it is.
Fact and owner: town.outside (src/runtime/houses/small_town.gd), to be removed or given today's owner

## Acceptance

- No GDScript, bake or test code is left that only a `settlement` socket row reaches: SmallTown, its branches in gem_stand.gd, the
  `settlement` key of hand_layers.py, socket_bed.py and socket_fit.py, `town` in site_roads.py (first look what else sets it), fixtures.
- small_town_smoke keeps its checks that run (clay crown, shaded stone windows, every plot stands) under a name that says so.
- Bree from 117097 east and 117063 west looks the same as before.

## Validation

The renamed smoke, structure_dial_smoke, test_socket_bed.py, test_overlay_check.py; one picture pair at 117097 east.

## Decisions and evidence

- 2026-12-28: found by the laptop's bugfix session: the second half of small_town_smoke always skips with "the bake at hand draws no
  settlement". Traced here: data/overlays/gems_hand.json holds no `settlement` row on main 6bd69ee953; only tests/fixtures do.
- Before the work: ask House kit whether any planned town still wants this drawing (FEAT.739 is theirs).

## Handoff / resume

Next action: ask House kit, then delete.
Blockers / unverified: none
