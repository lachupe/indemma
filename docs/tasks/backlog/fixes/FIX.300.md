---
id: "FIX.300"
kind: "fix"
status: "done"
priority: "P1"
area: "presentation/lighting"
legacy_id: "FIX.300"
owner: "unassigned"
closed: "2026-11-27"
---

# FIX.300 — Mirkwood's gloom darkens play at noon: the region keeps out 66% of the sun and adds dark fog, hiding the character
## Goal and scope

The user, 2026-10-26, on the trial page's 115360 (canyon at the Stone Bridge, Southern Mirkwood): "Why is the image so dark?
It is supposed to be sunny? Is this the canopy effect? It shouldn't be that bad and in the way of users seeing his character."
Cause (trial session, 2026-10-26): not the capture nor the trial. `data/overlays/regions.json` Southern Mirkwood has gloom 0.85;
`MapLighting.under_trees()` (src/runtime/render/map_lighting.gd ~595) then keeps out 0.78 x 0.85 = 66% of the sun and 36% of the fill and
adds a dark green fog, at every hour including noon. Standing rule: readability over atmosphere (nothing may darken or block the
view of the character). FEAT.117 (lighting from the prompt's light char) will redo light as a whole; this fix is the gloom now.

## Acceptance

- At noon in Mirkwood the character and the room read as clearly as in other forests; gloom is a tint, not a dimming that
  hides the body. A test bounds what gloom may take of the sun and fill.
- Mirkwood still reads as Mirkwood (muted, darker greens), the user to judge on a picture page.

## Validation

tests/dark_wood_smoke.gd (fast, no map) holds the bounds; tests/lighting_smoke.gd's gloom checks (map); pictures of
115360 at noon from above and in first person, before and after: storage-notes/ui-package-10-2026-11-12/ on the test
machine. The user judges the look on the picture page or live in the morning.

## Decisions and evidence

- Found partly done (2026-11-12): FEAT.67 look round 3 (010908a4b, 2026-11-05, the user's "Lighter from above") had
  already cut the sun and fill cuts from above to 0.40/0.14 x gloom (Mirkwood: 34% and 12%). Still there: an exponential
  near-black fog (0.022 x gloom, colour 0.06/0.08/0.065), scaled to be as thick at the look point at every zoom: at
  the character about 42% of their colour went to near-black murk, at noon. That was the dimming that hid the body.
- Decided by Fable, 2026-11-12, user asleep: from above keep the sun cut 0.40 x gloom, the fill cut 0.14 x gloom and the
  0.6 x gloom tint (the user's 11-05 choice). The murk begins past the look point, at 1.25 x the camera's distance to
  it, in a muted green-grey (0.16, 0.20, 0.17), at most 0.35 at the far end. First person keeps 0.78/0.42 and the
  murk, beginning past the character's own room. Test bounds, any gloom up to 1, at noon: from above sun cut <= 0.40,
  fill cut <= 0.15, the character's lit brightness >= 0.60 of open land's, murk at the character <= 0.02 and anywhere
  in the room <= 0.10, murk colour luminance >= 0.15; first person murk in the room <= 0.15; the wood's fill stays
  greener and darker than open land's.
- Built (ThinkPad UI-10 worker, branch fix/ui-package-10): DarkWood (src/runtime/render/dark_wood.gd) holds the light
  under a dark wood (under_trees(), murk()); MapLighting.apply_fog() draws the murk as a fog by depth from the eased
  `murk` key of the light. One murk colour for both views (first person's murk begins past the room, so the lighter
  colour costs it nothing near the body).

## Handoff / resume

Updated: 2026-11-12 Europe/Berlin
Commit: branch fix/ui-package-10
Implemented: the murk past the character, DarkWood split out of MapLighting, the bounds test
Validation: tests/dark_wood_smoke.gd green (36 checks; arch, 2026-11-12), tests/lighting_smoke.gd green (287 checks);
pictures of 115360 at noon from above (orbit 0, 0.8, 21) and in first person, before and after, in
storage-notes/ui-package-10-2026-11-12/{before,after}/ on the test machine
Next action: the user's look at Mirkwood at noon (115360), from above and in first person
Blockers / unverified: the look on a real screen
Proposed TODO / changelog text: in the commit's Changelog trailer
