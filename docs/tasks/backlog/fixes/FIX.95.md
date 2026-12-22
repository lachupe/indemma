---
id: "FIX.95"
kind: "fix"
status: "done"
priority: "P1"
area: "bugfix"
legacy_id: "FIX.95"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1445-1449"
closed: "2026-11-02"
---

# FIX.95 A cellar under a trapdoor stands in the open at ground level

## Current triage

Cellar placement/drawing residual remains; small checkerboard material correction is not whole issue.

Evidence: ["TODO.md:1445 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1445–1449

- **FIX.95 A cellar under a trapdoor stands in the open at ground level** (F M · U M · I M · C M) *the off-screen
  pictures of 2026-10-08 (16-stairs-a, Dusty Cellar 11145, mume:6600749); not chased*. The map has the cellar at z 0
  with a hidden trapdoor up to 11110; it is drawn as a cut-away earth-walled room on the grass. A room whose only
  way is a trapdoor up is under what is over it: sink it, or draw it only from inside. Its walls' two-brown
  checkerboard is fixed (branch `looks`: WallPieces.build_earth() shaded quad by quad).

### 2026-10-15, night-leftovers (branch night/leftovers): Under the Barn by hand

- data/overlays/spaces.json `house:mume:10489673` {"add": ["mume:16492140"], origin hand} (commit 217dbb11a,
  "FIX.95: Under the Barn (3141) a storey under Maggot's barn"): Under the Barn is a room of the barn's house, as
  keep:mume:6049569 adds the Shadow Crypt. Probe (storage/night-2026-10-15/leftovers/probes/probe_cellar.gd, output
  cellar-plain.txt and cellar-live.txt, the same on a plain and a live-edits load): 3141 in house:mume:10489673,
  storey -1 of it, floor 2.81 under the Barn's 3.15 (lift -0.34, a storey at the nested miniature's scale 0.07), in the
  same cell (180,-85). Its west way through the hidden wall to Barrel's Tunnel (3146, the patch's, storey 0) crosses
  out of the house's lower storey, as the Cellar (3147, keep:mume:10489673 storey -1) already does at the tunnel's
  other end.
- vertical_ways_smoke golden accepted alone (e7489ad76): 3141|3143 leaves the queue (was same_cell), nothing else.
- found.json not refreshed (off limits): the integrator's refresh takes the hand entry in; the plain load already
  applies it.
- To look at in the game: body in Under the Barn (3141) and in the Barn (3143), the map camera, on Maggot's farm
  (Maggot's Lane 2853); and the farm house cellar (11145 Dusty Cellar, night-ways' note) while there.
- Proposed changelog: Under the Barn on Maggot's farm (3141) a storey under the barn, a room of the barn's miniature
  by hand, where it stood level with it, a cellar open at ground level (FIX.95).

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
