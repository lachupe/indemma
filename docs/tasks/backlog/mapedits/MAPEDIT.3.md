---
id: "MAPEDIT.3"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.3"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "382-386"
closed: "2026-10-15"
---

# MAPEDIT.3 Rooms aboard big boats and ferries drawn as a walled paved yard on bare land

## Current triage

Ship/ferry request links FIX.77; ship/deck code exists but unresolved ferry positions remain under FIX.113.

Evidence: ["TODO.md:382 (live snapshot 2026-10-12)"]

## Acceptance and validation

Review the named rooms/frames; apply a reversible authored edit with provenance and undo. Compare direction/overlap/arrow checks and retain before/after evidence. Presentation acceptance remains explicit.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 382–386

- **MAPEDIT.3 Rooms aboard big boats and ferries drawn as a walled paved yard on bare land** *the user, 2026-10-04,
  screenshot inside Aboard a Large Fishing Boat (#1725, ship:hand:fishing-boat, CITY)*: "Add TODO to fix the room n
  board of big boats and ferries. They cannot be like this, without water outside too." Inside the ship instance the
  room is drawn as a town room: stone paving, stone walls, a gap north, bare grassland round it. Ticket: FIX.77.

## Handoff

### 2026-10-15 sea-mapedits (batch sea-mapedits: MAPEDIT.2, 5, 6, 3; FIX.112, FIX.69, FIX.113)

State: needs-verification. Branch: worktree-agent-ac3229b7ae080eb6c (worktree .claude/worktrees/agent-ac3229b7ae080eb6c); pictures off screen
(xvfb, the shipped layers, noon), Forward+ `-after.png` and, for the shader, Compatibility `-after-compat.png`, in
/home/aza/mume/captures-2026-10-15/sea/. No found.json refresh is needed (nothing of the layout or the layers changed).
Seen: Aboard a Large Fishing Boat (1725, ship:hand:fishing-boat) is a plank deck with bulwarks and the sea all round
(FIX.77): MAPEDIT3-1725-orbit-before.png (the same after). For the user's eye: stand on 1725 and pull back; pass =
"They cannot be like this, without water outside too": a deck on the water, not a walled paved yard on land.
Seen in the same picture, not this ticket's: the land of the Havens' frame beyond the boat is drawn as straight-edged
polygons (InstanceSurround's shore), against the standing rule that nothing natural runs on a straight line.
The ferry (111275, FIX.113): on the river between its banks since 2026-10-15, but its deck is the whole 16 by 16 cell,
a plank square over the narrow Anduin and both banks (FIX113-111275-orbit-before.png): a question for the user, in
FIX.113. Masts, rigging and hatches by the words: FIX.77 (props), open.

### 2026-10-15 the user's look (session mume-cf)

Aboard a Large Fishing Boat (1725): "1725 is not really a boat, is it? But that will probably do for now": the deck with the sea all round is accepted for now; a boat's shape (a hull with a bow and stern, a mast) is FIX.77's follow-up. The ferry 111275 is FIX.113. Status: done.

### 2026-10-15 sea-mapedits, round 2 (branch sea2: the user's answers 17 and 18)

The user, 2026-10-15 (answer 17): the ferry 111275, shape A: "a hull about 4 wide by 10 long in the river channel, short gangplanks to both banks, water showing on both sides". Built (FIX.113's round-2 note): a hull 4 by 10 in the Anduin's channel with gangplanks to both banks.
FIX113-111275-orbit-before.png against FIX113-111275-orbit-after.png and -top-after.png. Status stays
needs-verification for the user's eye (1725 and 111275).
