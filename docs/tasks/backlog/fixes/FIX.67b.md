---
id: "FIX.67b"
kind: "fix"
status: "done"
priority: "P2"
area: "bugfix"
legacy_id: "FIX.67b"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1961-1987"
closed: "2026-12-12"
---

# FIX.67b Both ways: the rule that left the gap

## Current triage

Dunland quarter hand moves implemented; one-cell jump 14415 to 14416 explicitly remains, no picture.

Evidence: ["TODO.md:1971", "geo verify Dunland31->30 cited by TODO"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1961–1987

  - **FIX.67b Both ways: the rule that left the gap** (F M · U M · I M · C M): the towns pass's "large group off its way"
    (archive: tasks/town-placement/DESIGN.md (git tag docs-archive-2026-10-21), Appendix B, "a quarter, 30 rooms") moves a quarter whole only where it lands
    on free cells; Westhill would have landed on An Old Garden and A Cluttered House, so it was flagged and left, and
    the layout kept MMapper's cells (placed_by map) with the 3-cell jump. The code fix: before giving up, pack a short
    dead-end branch of side rooms that stands where the quarter would land (here 2 rooms off a street) into the street
    room's own cell (one room: a squeeze; more: a miniature), then move the quarter.
    **Built 2026-10-04 (rule only; found not accepted)**: the towns pass is the detection script in DESIGN.md
    Appendix D (no game code moves quarters, so the found tool sees no change; and it never moved a quarter, free
    landing or not). Its new step Q (`quarter_move()`, described in DESIGN.md section 1) moves a quarter by
    (E+dir)-P where every room lands free of rooms outside it, after packing the smallest dead-end branch (at most
    3 rooms off one CITY/ROAD room) for each taken landing into that street room's cell. Over adra.xml 3 of the 7
    quarters move: Westhill by (0,-2) with 120170 and 120171 packed into Westhill Way 117674 (as FIX.67's hand entry
    has it), Hummock Lane by (0,-1) with Elysian Sanctum's 3 rooms packed into Cobblestone Avenue 117712 (FIX.52's hand
    shift too), Dunland's tents (14429 → 14425, 36 rooms) by (0,-1), nothing packed, no hand entry yet. Still flagged:
    Arnor Park, Narrow Path, Ingrove, the Ruins.
  **The user's answers, 2026-10-04 (to the Coordinator):** Dunland's tents (36 rooms, 14429 -> 14425) move one cell south as hand data.
  **The user, 2026-10-04 (later):** the literal move, not Map Editing's two-cell Winding Track (83d0d49c, not landed):
  move the quarter one cell south (about 20 room lines in compact:mume:4220235) and re-seat Training Ground (14421) and
  the Ancient Monument trail (14428) so their exits meet.
  **Done 2026-10-04 (CHANGELOG)** as hand data (tools/place_by_hand/dunland_tents.json, 18 lines in the camp's frame):
  the quarter's rooms one cell south (the cave under 14417 and the inn's house follow their anchors); Trail before the
  Gates (14429) and Between the Gates (14423) stay; Training Ground (14421) and Rough Barracks (14422) stay in their
  cells under 14429; Trail through an Ancient Monument (14428) and the Stables (14420) half a cell north of the moved
  quarter's row (full size), the Grocer's Tent (14432, a dead end) squeezed into the north half of its cell. Every exit
  of 14429, 14428, 14421 meets; `geo verify --area=Dunland` jumps 31 -> 30, nothing new. Left as it was: the same
  one-cell jump on the west side, Track through the Tents (14415) south to Open Square (14416), which moves with the
  quarter. Unseen: no picture.

## Track C triage 2026-12-11

Judged maybe-covered by the Track C triage: later work (landed commits named in the survey, <storage>/tmp/survey/trackc/CLOSE-REPORT.md) probably fixed it, and only a picture or live look can show it. Moved to needs-verification for the verifier's pictures; the rooms come from the record.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: Dunland quarter moved 2026-10; only 14415->14416 one-cell jump left, no picture; none found since
