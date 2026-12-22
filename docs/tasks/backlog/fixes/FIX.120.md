---
id: "FIX.120"
kind: "fix"
status: "done"
priority: "P2"
area: "bugfix"
legacy_id: "FIX.120"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1533-1539"
closed: "2026-12-12"
---

# FIX.120 Other things the words set along the walls drawn as one piece

## Current triage

Wall-kin sets built but remaining look/unsupported kinds need acceptance; preserve remaining scope.

Evidence: ["TODO.md:1533 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1533–1539

- **FIX.120 Other things the words set along the walls drawn as one piece** *the coordinator for the user,
  2026-10-09, on FIX.119's remark* ("very often descriptions mention ... at the walls and in the room there is like
  exactly one ... randomly somewhere"). *Done on the branch `wall-kin` (pictures: captures-2026-10-08/walls/WALL-KIN-*):*
  Built 2026-10-09 (branch wall-kin): torches, shelves, benches, tables, statues, banners stand as sets along the walls; history in docs/history/todo-done-2026-10.md
  *Left, listed:* alcoves and niches (18 rooms; no kind) and arches (9; a side's architecture). *Still wrong:* the
  sets are of the kind's ordinary pieces, so six lanterns in a hall are six of the same few models; a table at a wall
  has no chairs; the pictures show little at the play camera's size, and the banners not at all.

## Handoff / resume

### 2026-10-15 night-props (branch night/props): findings, the rest needs the user

- Sets along the walls in a room larger than a cell (shared with FIX.119): `MapProps.arrange_along()` now stands more a
  side along a longer wall (`each` times the side's length in cells) and keeps the inset from the wall at the room's
  size, and `most` grows with the room (up to PropArrangement.MOST); the rounds are no longer cut at 4 a side. On
  adra.xml with the shipped layers no room larger than a cell has such a set today (scratch census of each room's first arranged kind: 995 rooms,
  the sized ones are smaller than a cell or carry columns), so nothing drawn changes now.
- Left, each a decision for the user rather than a bug to fix blind:
  - alcoves and niches (18 rooms): no kind exists; needs a model or a wall-kit recess piece.
  - arches (9 rooms): a side's architecture (WayOpenings / the wall kits), not a prop.
  - "six lanterns are six of the same few models": `any` picks a model per slot by seed. Should a set be one model
    (a matched set) or keep the variety?
  - "a table at a wall has no chairs": the table kind already has `single_table_plank_stools` among its `any`; should a
    set of tables at the walls always take a table with seats (that model, or chairs stood beside it)?
  - "the pictures show little at the play camera's size, and the banners not at all": a sizing/look question for
    the banner and small wall kinds, to judge on screen.
Next action: the user's answers to the questions above.

## Decision 2026-12-11: closed, report when seen

The user, 2026-12-11 (trackc-decide-1211): close; report when seen. Sets along walls exist (branch wall-kin, `MapProps.arrange_along()`); model variety follows ADR 0133. The left looks (matched sets, seats at tables, banner size at the play camera, alcoves, arches) are not decided as a batch; each comes as its own ticket or MAPEDIT when seen in play.
