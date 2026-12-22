---
id: "FIX.135"
kind: "fix"
status: "done"
priority: "P1"
area: "bugfix"
legacy_id: "FIX.135"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "2822-2831"
closed: "2026-10-26"
---

# FIX.135 Fornost's small houses and nooks at full size

## Current triage

Done 2026-10-25 by the user's decision (MAPEDIT.109): the groups crowding Arnor Lane's two cells are legend homes, hidden.
The half-cell houses that are not homes (Olly's Tavern, the Guild of Warriors, the library) stay as accepted on 2026-10-11.

Evidence: ["TODO.md:2822 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 2822–2831

- **FIX.135 Fornost's small houses and nooks at full size** *the user, 2026-10-11, through the coordinator: draw them
  in place at full size, every exit in its direction*. **Done 2026-10-11, branch farm-and-directions** (81921429,
tools/place_by_hand/fornost_houses.json; details in docs/history/todo-done-2026-10.md).
  - Open questions: the Foyer's house (house:mume:14610018, 18849 must stand in (222,-4), which the kept
    cave:mume:5762737 holds) and the Great Hall (house:mume:5762737) or A Nice Garden (nook:map:102596), which both
    need (220,-4): which one is drawn in place, and does the Foyer's house stay a miniature?
  - The user, 2026-10-11 (through the coordinator): "Accept for now" for Fornost's half cells: the houses stay at 0.5
    to 0.71 in place; the user looks in the game. The Great Hall vs A Nice Garden choice of cell (220,-4) stays open
    for the user.

## Handoff

### 2026-10-15 night-places (branch night/places): no change; the open part is the user's

Nothing to fix without the user: the half-cell houses are "Accept for now". Still to decide: the Great Hall
(house:mume:5762737) or A Nice Garden (nook:map:102596) for cell (220,-4), and whether the Foyer's house
(house:mume:14610018, whose 18849 wants (222,-4), held by the kept cave:mume:5762737) stays a miniature.

## Answer

The user, 2026-10-25, verbatim, looking at FIX.135's capture of Arnor Lane: "On your first screenshot, there are some rooms
merged together. Someones chambers, someones livingroom etc etc. This are all legendhomes, same as in rivendell. Mark them as
such and hide them. They only blow the city area up, they were never in the original design."

So neither the Great Hall (Pedrag's home: its words sing "Pedrag's favourite songs", its only ways the lane and Pedrag's
Chamber) nor A Nice Garden (Utgbald's) takes cell (220,-4), and the Foyer's house (Sylan's) is no miniature: all four groups,
with every other player house of Fornost Erain (31 in all), are legend homes, a door at each way in and no cell
(MAPEDIT.109, tools/place_by_hand/fornost_legend_homes.json, branch mapedit/fornost-legendhomes). Fornost's other FIX.135
half-cell houses (2026-10-11, "Accept for now") are unchanged; Aratha's Domed Chamber and Feera's Private Library, which
FIX.135 had drawn in place, are legend homes now.
