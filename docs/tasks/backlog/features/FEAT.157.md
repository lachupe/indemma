---
id: "FEAT.157"
kind: "feature"
status: "open"
priority: "P3"
area: "feature"
legacy_id: "FEAT.157"
owner: "unassigned"
---

# FEAT.157 — Valinor drawn far out west, and the Grey Havens ship voyage shown on the map
## Goal and scope

The user, 2026-10-29 (after FEAT.156 hid Carn Dum, Angmar and Valinor as places the world does not draw): "Valinor, we
could actually even draw. I just dont know how far out west it is. There is also this scripted ship ride from grey
havens to valinor and back, where we could also draw the ship on the map and this way also help user know about the
progress of the trip. But this is something for the later. ... There are several messages about ships progress and
what it passes on the way, plus the time should be about same every time."

1. **Valinor placed and drawn:** give Valinor's rooms (now a `special` space with no world place) a position far out
   west over the sea, beyond the Grey Havens' gulf (FEAT.54). How far is a choice: lore puts it beyond the Straight
   Road, so pick a distance that reads on the far map without stretching the world box; drawn as an instance, its
   label shown by FEAT.156's rule once it has a place.
2. **The voyage on the map:** the scripted ship ride Grey Havens -> Valinor and back. Collect its messages (the
   progress lines and what the ship passes) from logs; map each to a fraction of the way; draw the ship on the minimap
   and far map moving along a sea route, advanced by those messages and timed between them (the trip takes about the
   same time every time). Discovery rules as for rooms.

Needs: a few logs of the trip both ways (the user can record them), the message list, the trip's duration.

<Observable behavior; owned paths; relevant contract/design links.>

## Acceptance

- <Behavior or invariant distinguishing success.>
- <Compatibility requirement when relevant.>

## Validation

<Named development check; quick-gate invocation; broader verifier/visual/live
follow-up if required. NO SLOT is incomplete, never a pass.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Preserve existing FIX/MAPEDIT/FEAT IDs when migrating from TODO.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>
Proposed TODO / changelog text: <outcome, reason and remaining check>

## Valinor's own land is the Gulf of Lhun's coast today (found 2026-12-23)

The user, 2026-12-23: "valinor must be much, much more west. This land may be a mistake". Measured on the landed bake2 world: the frame space:valinor reads the world sea mask at its own MMapper cells (x 14-23, y -98..-85), which are the Gulf of Lhun on our world map: 99 % of its open points equal the mask. So whoever stands in Valinor sees the shores of Lhun. The open world draws nothing of Valinor (hidden space, no portal). Likely cause: frame_land.lay_sea() treats a frame whose cells lie on the map as standing there, also a frame that no exit joins to the world. Wanted: a space the world does not draw reads no world mask, and Valinor gets its own stated coast (data/overlays/frame_sides_hand.json, as the Grey Havens) far out west. Check space:the-coastal-path (Avallone) with it.
