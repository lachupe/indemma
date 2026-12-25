---
id: "FEAT.500"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.500 — A live bulletin board on a wall where the room contents show one (split from FIX.460)
## Goal and scope

Where MUME's live room contents show a bulletin board ("A large bulletin board, entitled "Board of the Free Peoples", is
mounted here." at the Crown of Arnor Inn, #3926 Fornost), the room draws one board on a wall, as the words put it, and a
click on it examines it (FIX.349's verbs: read). Split from FIX.460 (decided by the Coordinator, 2026-12-04): FIX.460's heap
half is done (fixtures are no part of the ground heap), this half had no code at all.

The user's rule, 2026-11-03 (data/items/room_objects.json `about`): "Bulletin boards are the developers' own part of the game,
not the world (the user, 2026-11-03): their lines are live lines too -- no static prop; one dynamic board prop is drawn when the
live room contents show one (57 lines)."

Owned paths (to be confirmed): src/runtime/session/fixed_objects.gd (live_lines), the room's props (src/runtime/rooms/map_props.gd,
RoomProps) for a live item placed on a wall, src/runtime/bodies/ground_items_view.gd (no heap picture).

Fact and owner: new: prop.live (a prop the live room contents add, never the props bake's)

## Acceptance

- A room whose live contents list a board line draws one board on a wall (the words' side where they name one), and none when
  the line is gone.
- No static (baked) board prop anywhere; no heap picture of a board.
- A click on the drawn board offers its verbs (read).

## Validation

A rule test: a live board line earns one wall prop and no heap row; quick_gate; a capture at #3926.

## Decisions and evidence

- The user, 2026-11-03 (above): live, never static. Coordinator, 2026-12-04: its own feature, P2.

## Handoff / resume

Updated: 2026-12-04 (CET)
Commit: none
Implemented: nothing
Validation: none
Next action: find how live contents reach the room view (GroundItems.objects) and add the one live prop path
Blockers / unverified: none

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
