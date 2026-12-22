---
id: "FIX.58"
kind: "fix"
status: "done"
priority: "P1"
area: "bugfix"
legacy_id: "FIX.58"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "2141-2148"
closed: "2026-10-15"
---

# FIX.58 The Grey Havens' other side (Forlond): the same fixes

## Current triage

Forlond mirror town pass partially landed; retain present remaining acceptance.

Evidence: ["TODO.md:2141 (live snapshot 2026-10-12)"]

## Night havens pass (2026-10-15, mume-da/night-havens)

Re-measured headless on origin/main 6a41807b8 (shipped layers, the layout as tools/map_report.gd loads it): both
items of this record hold.

- **The Forlond lighthouse.** The Lighthouse (1733) and Top of Lighthouse (1781) stand in their own tower frame
  (tower:hand:forlond-lighthouse), 1781 straight over 1733 (storey 1 over 0), both roofed and one building with a lid
  (MapBuildings key 1733), as Harlond's (tower:mume:7638052: the Lighthouse Pub 1706, Inside the Lighthouse 1648, Top of
  Lighthouse 1705, storeys -1, 0, 1). Both towers were seen as tower models on their jetties on 2026-10-08
  (captures-2026-10-08/13-lighthouse-*, FIX.57).
- **The Fishnet Reception (1768)**: a storey of the rules' house house:mume:11548067 (found by S-7 and copied, the
  2026-10-03 line), in the Fishnet Inn's cell 26,-76 of the city's frame, a storey over the inn (119497). FIX.52's
  hand stacks follow the same recipe ("a house in place as the Fishnet Inn with its Reception" in their evidence:
  Osse's Temple, the Book Lined Study, A Large Foyer, the Musical Garden).
- Held now by tests/havens_block_smoke.gd (lighthouse_checks(): each lighthouse room in its tower, each straight over
  the one it is up from; the Reception over the inn). Before: not held by any test but portal_icons_smoke's icon of the
  two towers.
- The one Forlond building still drawn without a lid, the Book Lined Study with the Crystal Chamber (1765, 17836), is
  diagnosed under FIX.50 (its way out leads only into the roofed bridge 1764).

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 2141–2148

- **FIX.58 The Grey Havens' other side (Forlond): the same fixes** (F H · U H · I M · C S-M) *the user, 2026-10-03*:
Done 2026-10-03 (P1) and seen 2026-10-08: Fishing Yard, Stable Yard and Stables squeezed into 26,-80; Gildor's roofed; the Fishnet Reception found as house:mume:11548067 and copied; history in docs/history/todo-done-2026-10.md
  - **The Lighthouse (1733, 23,-84) as the same lighthouse tower as Harlond's (1648, FIX.57), closed by walls**, its
    Top of Lighthouse (1781, drawn beside it at 24,-84) on top of it (FIX.52), reached from the Windblown Jetty (1732).
  - **The Fishnet Reception (1768) is good, the user says: the model for every up and down in the city.** It is up
    from the Fishnet Inn (119497, 26,-76), though MMapper has it at 26,-72; no hand entry names it (only the
    `displaced` patch in `data/overlays/found.json`), so find which rule draws it in place and how (stacked over the
    inn, a storey up, roofed) and make FIX.52's moves give the same result for the others.

## Handoff / resume

Updated: 2026-10-15 Europe/Berlin, mume-da/night-havens. Test-only: the places are held by havens_block_smoke; nothing
drawn changed. Closed as done; the study's lid is FIX.50's.
