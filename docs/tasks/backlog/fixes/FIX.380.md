---
id: "FIX.380"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "layout"
renamed_from: []
owner: "unassigned"
landed: "6e81028e0f 2026-12-17"
review: {"reviewer": "Stabilize evidence review, Sonnet worker list 00", "model": "Claude Sonnet", "day": "2026-12-23", "sha": "53801977dd", "verdict": "land", "check": ["test_auto_display.py", "auto_display_smoke"], "source": "storage/topics/stabilize-1223/verdicts-00.md; the named tests ran green on 53801977dd on 2026-12-23", "landed": "6e81028e0f 2026-12-17", "topic": {}, "recorded_by": "unregistered"}
stage: "live"
stage_note: "Missing to close: the builder's name, to know the review is independent (ticket_review.py attribute FIX.380 --session=NAME)"
implementers: ["session of commit 06187e7b81, name not recorded"]
---

# FIX.380 — Down/up exits default to miniatures: make instance the auto default for vertical spaces, miniature only when rooms fit in place at full size
## Goal and scope

The user found many down (and up) exits still lead to miniatures; the project prefers instances. Cause: the auto
default. `Storeys.place_vertical` (tools/found_gd/layout/storeys.gd:537-540) and `LayoutPlacement.place`
(tools/found_gd/layout/layout_placement.gd, the display choice after `SpaceSchema.says_display`) draw a space as a
miniature whenever its fit `best >= settings.miniature_floor` (0.25, tools/found_gd/layout/rule_settings.gd:162, L-13
"a guess to tune"), else a portal; only a hand `display` wins.

Steps:
1. Count the effective auto→miniature spaces map-wide (`display_by` not "hand"): 198 auto entries in
   data/overlays/layout_hand.json and 1120 in data/overlays/found.json to start from; split by up/down vs level,
   and by fit (1.0 = rooms fit in place at full size, below = scaled).
2. Propose and implement: for up/down spaces the auto default is an instance (portal); a miniature only when the
   rooms fit in place at full size (fit 1.0, the "small places drawn in place" rule). One rule in one place for
   both call sites (remove the duplicated choice), with a contract test that an auto vertical space below full
   fit is never a miniature. Hand displays keep winning.
3. List what found refresh the change needs (which found.json spaces change display, whether their fronts/portals
   need rewriting), for the coordinator's single found writer; no found.json write from the worker.

Owned paths: tools/found_gd/layout/storeys.gd, tools/found_gd/layout/layout_placement.gd, tools/found_gd/layout/rule_settings.gd,
a new contract test. Not: found.json, layout_hand.json.

## Acceptance

- The count (before/after) is in this ticket, by kind.
- Auto up/down spaces below full fit are instances; full-fit small places stay drawn in place; hand displays unchanged.
- The found refresh needed is listed; arrows and ways in do not rise (batch tool before/after or space_dump).

## Validation

New contract test; `tools/quick_gate.sh --auto` (layout smokes); on the Arch queue, the arrows/ways-in count before and after.

Named checks: tests/test_auto_display.py and auto_display_smoke assert that an auto vertical space below full fit is never a miniature.

## Decisions and evidence

Coordinator brief 2026-11-07 (from the user's surprise at down exits into miniatures). Memories: small places
drawn in place; arrows are defects. No code yet.

The user, 2026-12-16, answering this ticket's open questions (ADR 0406):
> I cannot tell if general rule will make it better or worse. What I see is that miniatures do not work well if they are too small (fornost, possibly hobbiton), if they have exits down (overlaps, issues, defects). But sometimes they DO workd rather well. I do not like writing a general rule right now and changing 200+ places I possibly haven't thought about. But I tend to say - yes, make at least exits down an instance.

> This will not affect existing exits down in instance, will it?

> Once instance shall stay one instance, it is easier to navigate this way. There we have to solve storey rendering instead.

Decided: a squeezed space with ways up or down, or over storeys, is an instance; a space inside an instance stays in it;
full-size miniatures stay until decided place by place; no automatic move to own cells (ADR 0406).

## Re-scoped 2026-12-16: audit every miniature that fits at full size (P1)

The user, 2026-12-16: "The miniatures and city kit all together seems to provide a lot of issues." Reports (verbatim): "Why is it marked
as a miniature btw? all 3 rooms are full size" (MAPEDIT.1387), "why is this an extra room? It should be in the same space as rooms
north" (MAPEDIT.1427), "remove the miniature, place rooms in the actual bree. They all fit." (FIX.1172, 12-16), "The exits down in
miniatures often do that. Make this small place an instance. Why is it a miniature in the first place?" (MAPEDIT.1456, 102652, 12-16).
Also MAPEDIT.1377, 1397, 1450; FIX.1174 (miniature walls shown outside); FIX.366's verdict.
Added acceptance: the list of every miniature whose rooms are free at full size at their cells, with one verdict per space (kept
miniature, instance, full size) and the rule that decides it in one place; the count by kind before and after.
Analysis: <storage>/ticket-analysis-1216/clusters.md, class E. The Bree kit plan (FEAT.633) keeps miniatures as they are and fixes none
of these (<storage>/ticket-analysis-1216/bree-poc.md section 2).

## Handoff / resume

Updated: 2026-12-16 (round 2, after the user's answers and the review)
Branch: fix/380-miniature-rule-1216
Implemented: `LayoutPlacement.auto_display(scale, floor, vertical, storeys, inside_instance)` (bake/layout_py/layout_placement.py,
GD twin tools/found_gd/layout/layout_placement.gd), called once by `Storeys.place_vertical` and once by `LayoutPlacement.place`.
Full fit is unchanged; a space squeezed below full fit that is entered up or down, or laid over more than one storey, is an
instance unless it stands inside an instance or a hand states its footprint or scale; a miniature otherwise as before. The old
inline `"miniature" if ... >= miniature_floor` and `>= inside_floor` are gone and forbidden (facts.json `space.auto_display`).
The automatic own-cells step of round 1 is removed. ADR 0406 (revises 0044 in part).
Counts (bake layout over the map seed, 1424 spaces; before -> after): auto miniatures up/down squeezed 12 -> 1 (a hand scale),
level over storeys squeezed 20 -> 1 (space:entrance-hall, inside the instance bree), level one storey squeezed 90 -> 90, full fit
376 -> 376; all miniatures 550 -> 520, portals 685 -> 715. 30 spaces change display, all miniature -> portal: 11 up/down,
19 level (13 small buildings, among them 102652 An Elegant Kitchen and 101581 Entering a Damp Chamber); none inside an instance.
Audit: 91 level miniatures have their rooms free at full size at their own cells: 84 full size in place, 6 hand, 1 auto
(blackened-walls) kept; list with a verdict per space, the change table and the found refresh:
<storage>/ticket-analysis-1216/miniature-380.md.
Found refresh: 25 of the 30 are top-level in found.json bake.spaces (display and front portal display to portal), 5 nested in
miniatures or hidden spaces; 57 rooms in bake.realised to drop; fronts keep their spot; arrows and ways-in census is the
coordinator's after the bake.
Validation: tests/test_auto_display.py (rows, instance never split, laid-map checks incl. hand footprint/scale not overruled),
tests/auto_display_smoke.gd (GD parity), quick_gate.
Round 3 (re-review): the instance test walks every ancestor (a portal or a legend's home at any depth, `under_instance()`), and
"the hand sets the size" is an input of `auto_display()` (place: a hand footprint or scale; place_vertical: a hand scale only,
its hand footprint being the stairwell spot); parity rows for both. Re-count: the same 30 spaces, none under an instance.
Next action: coordinator: land in a baking batch, found refresh, arrow census.
Blockers / unverified: full-size miniatures (185 down caves, 29 down houses, 100 level) wait for the user place by place;
too-small miniatures (Fornost, Hobbiton) and storey rendering inside instances are open.

## State 2026-12-17 (old-bugs pass, batch 4): landed, left open

The rule landed on main (merge 6e81028e0f of origin/fix/380-miniature-rule-1216 in land/bake1217h, commits 06187e7b81, f63d22710e,
d580f45ea6; no Fixes trailer). What remains is named in the Blockers above and is the user's, place by place (full-size
miniatures, too-small ones such as Fornost and Hobbiton, storey rendering inside instances), plus the coordinator's found refresh
and arrow census after the bake. Not closed here.

## Reconciled 2026-12-18 (Stabilize)

Verification, not complete. The rule (exits down squeezed become instances, an instance is never split, ADR 0406) is on origin/main 0d0c5365d3
since bake1217h (merge 6e81028e0f: 06187e7b81, f63d22710e, d580f45ea6) and in every bake since, the release bake of bake1218b (b8e0ca24d7, 2026-12-18 11:53) included. `Refs:` only, so no
`landed:`: capture by id. Look at: 102652 An Elegant Kitchen and 18762 Under the Barn drawn full size in their instances, the way down
an arrow into the instance. Still open in this record, the user's place by place: full-size miniatures, too-small ones (Fornost,
Hobbiton), storey rendering inside instances; the coordinator's arrow census after the bake.
Capture rooms: 102652, 18762

## Audit 2026-12-20

Recorded verified merge ancestor `6e81028e0f` (on `origin/main` in `bake1218b`) and staged `shots` for picture verification.

## Independent review

Reviewer: an independent Opus reviewer, 2026-12-16. Handed over at d580f45ea6; the message names no separate SHA for the review. That is older than what landed: the landed commit 6e81028e0f was made on top of it. Verdict: LAND twice (the two findings of the second review fixed in d580f45ea6). Original: status board, message af5b4fd9f2b8, from mume-bf.

## Independent review 2026-12-23 · 53801977dd · Stabilize evidence review, Sonnet worker list 00

- reviewer: Stabilize evidence review, Sonnet worker list 00
- model: Claude Sonnet
- day: 2026-12-23
- sha: 53801977dd
- verdict: land
- check: test_auto_display.py, auto_display_smoke
- source: storage/topics/stabilize-1223/verdicts-00.md; the named tests ran green on 53801977dd on 2026-12-23
- recorded_by: unregistered
