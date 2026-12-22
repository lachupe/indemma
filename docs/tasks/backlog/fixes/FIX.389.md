---
id: "FIX.389"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-17"
---

# FIX.389 — A hand 'none' on a side with a door is turned back to stone (house_model hole 2430 keeps its street wall)
## Goal and scope

MAPEDIT.323 (the user, 2026-11-04: "the hobbit houses should NOT be surrounded by the walls"), In a Small Hobbit Hole 2430 (house_model hobbit_small_hole_a, hand boundaries none on all sides). `MapPresentation.boundary()` ends with `if result["door"] and result["kind"] == "none": result["kind"] = "stone"` (map_presentation.gd ~412), so a hand "none" on a side that has a door is ignored: 2430's south (the hidden door to Small Street 2426) keeps the street's stone wall with a gate, a remnant of the yard. `hand_none()` also requires a way-free side (`not result["door"]`). No door_looks value avoids it (door_look() draws the leaf in the wall; "ground" is a mound with a mouth in a wall of its kind). Wanted: a hand `none` on a door side of a room with a `house_model` (a hobbit hole) draws no wall; the model's own round door is the way in (the door's gap/leaf is not cut in a wall).
Also: `hand_none()` mirrors a statement to the room across, so a hole's "none" took the shop 2429's east wall; interim by hand: 2429 east stated "stone" (spec hand_20261107_e3_shire). A one-sided statement option would end that.

## Acceptance

- A hand `none` on a door side of a house_model room draws no wall and no gate across the side; the model's door is the way in (Discovery on and off).
- A 'none' on one room's side does not take the neighbour's own wall when that neighbour states another kind; no check keyed to 2430.

## Validation

Captures of 2430 and 2429 before/after; smokes: town_sides_smoke, hand_edits_hold_smoke, door/way smokes by their names in docs/manual/tests-and-gates.md; quick_gate.

## Decisions and evidence

Evidence: MAPEDIT.323 and its Outcome; the verify of batch e3-shire (2430 fingerprint sides [none, none, none, stone], doors [south]).

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Closed (2026-12-17)

Solved another way (old-bugs batch 5, checked on main de7b45025a and the shipped world). The "door side back to stone" clause
is gone from both copies of the rule (bake/room_rules/side_records/boundary.py, the bake's; tools/found_gd/rooms/map_presentation.gd, the
found tool's). A room drawn by a building
model has no side of its own from outside: bake/side_pieces/side_small.py under_model() holds every side of it for the model and lays
its kit walls and their doorways for the inside only (the user, 2026-11-17, MAPEDIT.971-975; the header's `inside_only`, read by
SidePieces). In the shipped bake 2426 north / 2430 south carries only the hole's timber kit wall and its door, listed
`inside_only` for the building 2429-2431, so from the street the Hobbit_Hole model stands with no wall or gate across its front, found
or not; the way in is the model's own door (bake/edges/way_sides.py drawer_of(): a house model's room is drawn by HouseDoor). The second
point holds by the rule: hand_none() turns a side to none only when every statement on it is none, so the shop 2429's stated `stone`
keeps its east wall (shipped closure: stone by 2429, `over: stated`). No hand line is needed for 2430's south.
