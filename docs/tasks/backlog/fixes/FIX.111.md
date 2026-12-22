---
id: "FIX.111"
kind: "fix"
status: "done"
priority: "P1"
area: "bugfix"
legacy_id: "FIX.111"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1406-1411"
closed: "2026-11-02"
---

# FIX.111 The Treetop Enclave (110653) stands beside the Dense Grove it is up from, with a flat green rectangle at its foot

## Current triage

Treetop Enclave offset and flat footprint remain; place over grove as geometry hand edit.

Evidence: ["TODO.md:1406 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1406–1411

- **FIX.111 The Treetop Enclave (110653) stands beside the Dense Grove it is up from, with a flat green rectangle at
  its foot** (F M · U M · I L · C S) *seen off screen 2026-10-08 (/home/aza/mume/captures-2026-10-08/havens/FIX62-110643-before.png); not chased*.
  The grove (110643, 54,-92) has its way up to the Treetop Enclave, which MMapper drew at 54,-93: it is drawn there as
  a plank platform one cell south of the grove, 4.6 over it, with a straight-edged flat green rectangle on the ground
  south of it. An upper room beside its room instead of over it, in the world (FIX.52's kind; a hand stack of the two
  would be the layer's answer).

## Handoff

### 2026-10-15 night-places (branch night/places): stacked by hand

**Cause:** MMapper drew the Treetop Enclave (110653) at 54,-93, a cell south of the Dense Grove of Trees (110643,
54,-92) it is up from; no rule or hand stacked it. It stood aloft only because `RoomFacts.raised_up_a_tree()`
(tools/found_gd/rooms/room_facts.gd:49) read it as raised beside the grove, so `RoomTrees.build_tree()` (src/runtime/rooms/room_trees.gd:142)
built it a ground of its own (`build_tree_ground()`, the `TreeGround` patch: the flat green rectangle at its foot).

**Fix (hand entries):** tools/place_by_hand/treetop_enclave.json, applied to data/overlays/spaces.json: 110653 at
[54,-92] a storey up in the world, straight over the grove. Stacked, the raise rule no longer holds, so a hand
`up_a_tree: true` in data/overlays/readings.json (fp:1dba3d30dd54) keeps it up its tree by its words ("a broad
platform ... using three huge trees as its supports"). Its trunk now reaches down into the grove's floor and no
TreeGround is built. `place_by_hand.py check tools/place_by_hand/treetop_enclave.json`: 0 stale lines, 0 exits that do
not meet. Undo: drop the fp:1dba3d30dd54 position line from spaces.json and its up_a_tree entry from readings.json.

**Test:** tests/farm_house_smoke.gd (map): 110653 one storey over 110643 in the world, aloft, no TreeGround, its trunk
below a storey. ok. **found.json needs the integrator's refresh** (spaces.json and readings.json changed).

**Look at:** the Dense Grove of Trees (110643) and the Treetop Enclave over it; the empty cell 54,-93 south of it.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
