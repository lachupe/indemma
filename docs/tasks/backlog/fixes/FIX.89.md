---
id: "FIX.89"
kind: "fix"
status: "done"
priority: "P1"
area: "bugfix"
legacy_id: "FIX.89"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1573-1580"
closed: "2026-11-02"
---

# FIX.89 Rock caps over places that are no caves

## Current triage

Built places classified/drawn as cave caps unresolved; prefer scoped hand corrections with provenance.

Evidence: ["TODO.md:1573 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1573–1580

- **FIX.89 Rock caps over places that are no caves** (F M · U M · I M · C S) *met on the map-editing block,
  2026-10-08; a lead*: of the 18 rock caps whose only way in is a door (tests/mapedit_block_smoke.gd prints them) at
  least seven are built things by their names, drawn as a hill of rock because their room reads as underground: Crazy
  Wizard's Hut (cave:101335), A Wooden Cottage under the Three Trees (cave:111195), Inside a Tree
  (cave:mume:6447809), Inside the Old Hobbit Mill (cave:mume:8611828), An Abandoned Sheepfold (cave:mume:7662748), A
  Hobbit Hole (cave:mume:6305497, from 2545), Foyer (cave:mume:3984532), Dimly-Lit Lounge (cave:113482). The user read
  the Warm Cave's cap as "the hut" (2026-10-07). To decide: their sky (a reading's or the rule's), or a hand entry each
  as the hobbit homes outside the Shire got (2026-10-07).

## Handoff / resume

### 2026-10-15, night run (night-ground, branch `night/ground`)

Current state (probe of every rock cap on adra.xml, before the change): 102 rock caps; of the record's eight, seven
were still caps (Inside the Old Hobbit Mill, cave:mume:8611828, is none any more). Cause: a one-room miniature whose
room the sky rule reads `underground` (`RoomSky.sky_of()`, no stated sky) gets rock (`LocalSpaceRoot.under_rock()`,
`build_cap()`). Read one by one by their own words:

- Crazy Wizard's Hut (104099, `fp:bd0444085097`): "made entirely out of wood" -> roofed by hand.
- A Wooden Cottage under the Three Trees (113409, `fp:aa169bcecc28`): "built from wooden logs" -> roofed by hand.
- Inside a Tree (553, `mume:14431904`): a hunter's store inside a tree -> roofed by hand (wood over it, not rock).
- An Abandoned Sheepfold (17766): "This limestone cave" -> rock is right, left.
- Foyer (17699, with Crystal Room 17873): "a dwarven home cut into one of the hills" -> rock is right, left.
- Dimly-Lit Lounge (116488): "carved out of rock" but in the great tree's platforms, windows through leaves -> left;
  **for the user**: rock or a house?
- A Hobbit Hole (2625, from Scary's party field 2545, in the Shire; a reading states it underground) -> left;
  **for the user**: in the Shire a hobbit hole may be drawn as a hobbit-hole model (a hand `house_model`) rather than rock.

Done: a curated hand entry each for the three in `data/overlays/readings.json` (sky "roofed", the words quoted in the
note). Rock caps 102 -> 99, with a door for their only way in 18 -> 16. Test: `tests/mapedit_block_smoke.gd` checks
the three are no rock caps (91 checks, green). Commit ea758ac14. found.json's sky table still says underground for
the three (a stated sky wins at run time), so **found_fresh_smoke is red until the found layer is refreshed**
("cave:101335, cave:111195, cave:mume:6447809 no longer found"; Rivendell's patch:mume:10085070 and
patch:mume:14392795 differ, their rooms back in the parent): the designated writer refreshes found after landing.
After the refresh the three rooms are most likely rooms of their parent places (roofed), not spaces of their own (not run); until then
each is still its own miniature, now with a lid.

Status needs-verification: look at the three places from the rooms they are entered from (101335 for the hut,
111195 for the cottage, 554 in the Lhun Valley for the tree): a lid or house, no hill of rock.
The two questions above remain.

### 2026-10-15, night run (night-places2, branch `fix/places2`): the user's two answers

The user, 2026-10-15, on the two questions above: A Hobbit Hole, "Hobbit hole is very special, I think. Make it a
hobbit model."; the Dimly-Lit Lounge, "read the description" (the integrator's reading: a dwelling carved into rock
among the trees, with windows; a roofed room with rock-cut walls, not a rock cap).

Done (commit 56a9c6501):
- A Hobbit Hole (2625, from 2545): a hand `model` on its miniature `cave:mume:6305497` in data/overlays/spaces.json,
  the Shire's grassy dome with its round door (`res://assets/town/meshy-shire/Hobbit_Dome_Hole.glb`,
  data/props/hobbit_holes.json `hobbit_dome_hole`). A miniature's model stands in place of its cap
  (src/runtime/world/local_space_root.gd `build_shell()`, then `if under_rock() and shell == null: build_cap()`), its front
  to the anchor room (2545, west), and comes off while the body is inside. Undo: drop the entry.
- Dimly-Lit Lounge (116488, `fp:b6a1c9f919fd`): a curated hand entry in data/overlays/readings.json, sky `roofed`,
  materials walls `hewn_rock`, floor `carpet` (the readings layer's), the words quoted. Undo: drop the entry.
  Its windows are not drawn: a room's walls have no window field to state (the lid's house walls are the kit's).
- tests/mapedit_block_smoke.gd: the hole's space has the model, a shell and no cap from 2545, its front to 2545; the
  lounge is roofed, its walls hewn_rock, no rock cap. The cap count leaves out miniatures with a `model` (they take it
  in place of the cap): rock caps 99 -> 97, with a door for their only way in 16 -> 14 (Foyer and the Sheepfold stay,
  by their words).

Seen in the list and not touched (follow-up if wanted): Inside a Small Hobbit Hole (`house:mume:15524351`, from 2263)
and Inside a Dim Hobbit Hole (`house:mume:8789654`, from 114594) are still rock caps; if they are in the Shire the
same hand `model` would do.

found refresh: needed for 116488 (found.json's sky table says underground; the stated sky wins at run time). After
the refresh the lounge may become a room of its parent place rather than a miniature of its own.

Status needs-verification. Look at: A Hobbit Hole from Well-tended Field (2545): a grassy dome with a round door
facing the field, no rock; walk in east, the model comes off. Dimly-Lit Lounge from Massive Oak Tree (113482): a
roofed room (lid), rock-cut walls inside, no hill of rock. The three of the earlier handoff (101335, 111195, 554) as
before.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
