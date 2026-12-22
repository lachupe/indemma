---
id: "FIX.53"
kind: "fix"
status: "done"
priority: "P3"
area: "bugfix"
legacy_id: "FIX.53"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "2225-2242"
closed: "2026-10-12"
---

# FIX.53 The Grey Havens' Elven Village (1699) as one miniature

## Current triage

User answered Keep it small on 2026-10-08; miniature acceptance closed and seen off-screen.

Evidence: ["TODO.md:2225"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 2225–2242

- **FIX.53 The Grey Havens' Elven Village (1699) as one miniature** (F H · U H · I M · C S) *the user, 2026-10-03:
  a miniature in the Grey Havens or an instance, a miniature preferred*. It is entered west from Small Cobblestone
  Street (1616, at 45,-83), yet MMapper draws it at 41,-78, away from the street, and its rooms carry no area. The
  village is 11 rooms on a 4×4 patch (x 39-42, y -80..-77): 1699 Elven Village, 1698 Vegetable Garden, 108327
  Shaodan's Garden Cottage, 108329 An Old Statue, 108330 Faiozf's Enclave, 108331 Small but Elegant Home, 108332
  Hvezdicka's Hideout (up from the statue: over it, FIX.52), 119421 Kang's Cottage and Archery Range, 119422 Run-down
  Dwelling, 119844 Overgrown Herb Garden, 119845 Cugel's Workshop. Make it one miniature (a village is one miniature,
  with at most one nested space) on the west side of 1616, its way in at 1699's east edge facing the street, scaled
  to fit; a hand entry in the shipped layers (`data/overlays/spaces.json`, `tools/spaces.gd --shipped`) that wins over
  the Grey Havens' `displaced` patch in `found.json`. Falls back to an instance only if no scale fits beside the
  street. Check headless that 1616 west joins 1699 and every inner way still joins.
  **Done 2026-10-03 (P1)**: village:mume:8358962, all 11 rooms, in the one free cell west of 1616 at 0.25 (the
  smallest a miniature may be); the Hideout over the statue; the rules' two house spaces in it rejected. The Elven
  Village room is two cells wide in the village's own frame so that it is the miniature's east edge, where 1616 meets
  it. All joins checked headless. Open question: 0.25 makes its rooms 4 units across; a larger area would need cells
  the street's neighbours hold.
  **Closed 2026-10-08:** the user, "Keep it small". Seen off screen (/home/aza/mume/captures-2026-10-08/havens/FIX53-1616-before.png: small roofed
  houses west of the street).
