---
id: "FEAT.112"
kind: "feature"
status: "open"
priority: "P3"
area: "feature"
legacy_id: "FEAT.112"
owner: "unassigned"
---

# FEAT.112 — The West-gate's inlaid picture lights up: the word said in Sindarin, or moonlight on the face

## Goal and scope

The user, 2026-10-24 (MAPEDIT.77 c): "the gate is more complex. It's a hidden, just rock type of exit. And it shines
and becomes "visible" only when someone says friend in sindarin or also only when moon shines on it. Lets just add a
grayed out sort of "picture" on the wall for now? I can find the special lines which may then enlighted the image
accordingly later."

Built now (MAPEDIT.77 c, branch mapedit/pack-2026-10-24): the faint picture on the smooth rock face east of 14967 Under a
Grey Stone Cliff (a hand's `door_looks` east "inlay", src/runtime/rooms/inlay_door.gd, src/runtime/world/shaders/inlay_lines.gdshader).
Its lines carry an instance uniform `glow` 0..1 (0 by default); InlayDoor.set_glow(root, value) sets it on every inlay under a node.

To build later:
1. The trigger lines: the MUME messages the user finds (the password said at the gate, the doors' own lines) read by the
   protocol/session layer as an event for the room, which lights the inlay (glow eased to 1) for as long as the game
   says, then back to 0. No invented duration (AGENTS.md: affects use the game's own messages).
2. Moonlight: glow follows the moon on the face (MapLighting's moon, the hour and the phase, night only), faint.
3. Then, maybe, the doors opening as two leaves when the game opens them (FEAT.108's door leaves).

## Acceptance

At 14967 the picture shines when the trigger line arrives and fades when the game says; by night under the moon it
shows a little more; by day and unlit it stays the faint grey inlay.

## Decisions and evidence

- The picture is our own simple line design (an arch on two pillars, a tree by each, a crown under seven stars, an
  eight-rayed star), not Tolkien's drawing nor any picture of it found online (the Tolkien Estate's copyright).
- Renumbered from a branch-local FEAT.109 (the Pandora retirement keeps 109), then from 110 (the player bodies hold it).
