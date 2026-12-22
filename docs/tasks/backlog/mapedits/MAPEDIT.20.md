---
id: "MAPEDIT.20"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.20"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "366-373"
closed: "2026-10-15"
---

# MAPEDIT.20 Columns stand too dense in A Great Hall (34276), Moria

## Current triage

Column rows spacing implemented; no new visual acceptance evidence inspected.

Evidence: ["TODO.md:366", "git 4039ec3f 2026-10-09"]

## Acceptance and validation

Review the named rooms/frames; apply a reversible authored edit with provenance and undo. Compare direction/overlap/arrow checks and retain before/after evidence. Presentation acceptance remains explicit.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 366–373

- **MAPEDIT.20 Columns stand too dense in A Great Hall (34276), Moria** *the user, 2026-10-09: "some columns are
  standing too dense, like 34276. Even if it should be a circle, it should be wider"*. The room says "Two parallel
  lines of large pillars march down the centre of this major road"; PropArrangement reads that as rows ("march down"),
  not a ring, and stands 4 a row, 3.7 apart along the hall and 3.5 either side of its middle (ROW_ALONG, ROW_ACROSS in
  room units of a full cell), the same in a hall drawn smaller. Not looked at yet; the same rule stands every "rows"
  room (42 of them). Likely a FIX: rows and rings spaced from the room's drawn size, wider in the great halls.

  **Done 2026-10-09** (4039ec3f): rows of three, 5.4 apart, 4.0 either side of the middle, in every room of rows (42).

## Handoff

### 2026-10-15 eye-mapedits (batch eye-mapedits: MAPEDIT.4, 7, 12, 13, 16, 20, 21, 24, 25, 26, 28, 29; branch worktree-agent-afc6248a43e31adb1)

Off-screen pictures (xvfb, Forward+ on the RTX 3060 Ti, the user's overlay as committed, noon) in /home/aza/mume/captures-2026-10-15/eye/; the user's checklist is docs/visual-checks.md, section J, entry J-MAPEDIT.20.
Pictures: before MAPEDIT.20-34276-top, -play, -wide, -eyes-e; after -top-after, -play-after, -eyes-e-after.
Found: A Great Hall's pillars were NOT in rows: a ring of six about 2.6 from the middle (-34276-top), the dense circle the user saw. Cause: the generated reading (data/overlays/readings_props.json, mume:4124987, `where` "down the centre of the road") is read by MapProps as the kind `centre`, which overrides the words' "two parallel lines ... march down"; 4039ec3f's wider rows never applied here.
Fix (hand data, reversible): data/overlays/readings.json `mume:4124987` (a hand `add` replacing the reading list for this room: column, n 2, where "in two parallel rows down the length of the road", origin hand, evidence and note naming MAPEDIT.20). After: two rows along the hall, about 5.4 apart and 4.0 either side of the middle (one column of the south row left out, clear of the way to the statuary door); looks right. props_golden_smoke's record accepted for exactly that room (tests/golden/props_rooms.json: 1 changed, Moria, A Great Hall 34276; committed alone).
The generated layer drops the room, as tools/readings_props.py does for a room whose `add` a hand layer writes
(tests/test_readings_props.py, test_what_it_may_hold): data/overlays/readings_props.json without `mume:4124987`, its
"Props per kind" count column 142 -> 141. Done as that one room's removal, not a full regeneration: a full run of the
tool (today dump of 13161 rooms) differs from the shipped layer in ~170 lines elsewhere (statues, tables, campfires:
drift since its last generation), which is not this batch's to land.
Gate: tools/quick_gate.sh props_golden_smoke props_smoke: PASSED in 125 s (4 of 4 tests, 10 Python modules).
Undo: delete the `mume:4124987` entry from data/overlays/readings.json, put the reading entry back into
data/overlays/readings_props.json (or regenerate it), and revert the golden commit; the reading's ring comes back.
Not changed: other rooms whose reading `where` says "centre" over row words may have the same fault (the rule's side; not counted). Found refresh: not needed (readings.json is a hand layer).
State: needs-verification.

### 2026-10-15 the user's look (session mume-cf)

Accepted in the game (first person in 34276): "columns are great". The small sharp edges at the joins of the
column's segments are FIX.216 (the model), not this placement. Status: done.
