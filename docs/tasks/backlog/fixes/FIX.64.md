---
id: "FIX.64"
kind: "fix"
status: "done"
priority: "P2"
area: "bugfix"
legacy_id: "FIX.64"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "2028-2041"
closed: "2026-11-02"
---

# FIX.64 A town's instance drawn from outside as a bare wall with a door

## Current triage

Long Hallway hand gap closed and house icon implemented; retain actual play acceptance, avoid duplicate full rule implementation.

Evidence: ["TODO.md:2028", "tools/place_by_hand/fornost.json", "FIX.64b"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 2028–2041

- **FIX.64 A town's instance drawn from outside as a bare wall with a door** (F H · U M · I M · C S) *the user, screenshot
  2026-10-04, The King's Road (#3910, Fornost)*: east of the road, the instance "A Long Hallway" (patch:mume:1621419, 9
  rooms, a rule patch) shows only as a wall with a door, because the rule named its look after its entrance kind
  (`icon: door`). The user: it should read as a bulky building, a tower where it has many ways up and down. Write a
  hand `icon` per space in spaces.json (house, keep or tower by its storeys; the icon set is in MapLayout.ICONS), not a
  rule. Ten town spaces carry the door look today: In an Ancient Crypt, Burial Crypt, Overgrown Valley, The Circular
  Temple, A Modest Temple, Osse's Temple, Columbia's Condo, The Tube, A Long Hallway and one more (count with a script
  over found.json, icon door, anchor in a CITY or INDOORS room); crypts and valleys may rightly keep a door or take a
  cave or barrow look, so check each one's words.
  **Inside it, a jump too** *the user, 2026-10-04*: A Long Hallway's own rooms are joined by a jump; close it with a
  few squeezes (half cells, shifted rooms inside the space), by hand, not by stretching a room over the gap.
  **Both ways** *the user, 2026-10-04*: the Fornost cases are general; fix the rule or drawing code that produces them
  and also move the actual rooms as hand data where that applies.
Hand data done 2026-10-04 (tools/place_by_hand/fornost.json, town_icons.json: A Long Hallway a house, its jump closed, ten door-look spaces checked) and FIX.64b rule built 2026-10-04 (SpaceRules.building_icon(), 12 icon changes proposed; the user's answer below); history in docs/history/todo-done-2026-10.md

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
