---
id: "FEAT.13"
kind: "feature"
status: "done"
priority: "P2"
area: "FEAT items (features found behind map requests)"
legacy_id: "FEAT.13"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1161-1166"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.13 A room's main prop where the text puts it

## Current triage

Main-prop placement request remains; verify current phrase fallback before implementation.

Evidence: ["TODO.md:1161 (live snapshot 2026-10-12)"]

## The user, 2026-10-17

- "sounds good, but needs desc check": the far-wall phrases ("the far wall", "opposite the entrance", "at the far end")
  place the prop on the side opposite the way in; and a room's main prop (throne, altar, hearth) takes the closed wall
  facing the way in where no phrase places it, but only after checking the room's description: whatever the words say
  of where it stands (a compass wall, "in the centre", "beside the door") wins, and the rooms the default would move
  are listed with their quotes for a look before it is applied.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1161–1166

- **FEAT.13 A room's main prop where the text puts it** (F M · U M · I M · C S) *the user, 2026-10-07*: the Raised
  Dais (7928, mume:507391) has "Resting against the far wall ... an immense throne of iron"; the throne stood by a
  side wall. "it should at least be placed closer to the northern wall (unless the desc says otherwise)". Today
  only compass phrases place a prop (RoomProps.PLACED_PATTERN). Proposed: "the far wall", "opposite the entrance",
  "at the far end" mean the side opposite the way in where a room has one; and, as a question for the user, a room's
  main prop (throne, altar, hearth) takes the closed wall facing the way in when no phrase says otherwise.

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
