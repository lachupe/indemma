---
id: "FIX.457"
kind: "fix"
status: "superseded"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-30"
---

# FIX.457 — Bare text readable on bright ground
## Goal and scope

Bare text over bright ground (computed, not confirmed): the room panel's ground over sand gives text 5.4 but dim 2.6; the lower right (alpha 0.16) gives text 2.2, dim 1.1. At night it reads well. Needs the follow-up capture first: a bright outdoor day, whole HUD plus the lower right close up. If confirmed, faintly grounded text uses `text`/`title` only and a stronger shadow. Nothing is darkened. Same rule as FIX.300, other side; no shared code.
Files: hud_style.gd (`shadowed`), hud_fade.gd, info_bar.gd, stats_bar.gd, mode_badges.gd, effects_strip.gd.

## Acceptance

- On the day capture every word of the room panel, log and lower right is readable.
- No ground made darker than today's; dim text is not used where the ground is under alpha 0.6.

## Validation

First the day capture (follow-up capture 1 of the review), via a live check per docs/manual/live-play.md (branch docs/live-play-manual); then a contrast rule test over the grounds.

Source: Fable UI/UX review 2026-11-12, T11. Review: storage-notes/reviews/fable-ui-ux-2026-11-12.md (screenshots: storage-notes/reviews/fable-ui-ux-2026-11-12/).

## Handoff / resume

Updated: 2026-11-12 (filed from the review)
Commit: none
Implemented: nothing yet
Validation: none yet
Next action: pick up, set owner
Blockers / unverified: none

## Closed 2026-11-30: not needed

Not needed: the day capture 11-30 shows every word readable (closed on the coordinator's word, mume-19, 2026-11-30
00:15). Off screen on main f7930e849, 1920x1080, noon, summer, clear sky, HUD shown (tools/verify_capture.sh `@hour 12`,
`@season summer`, `@weather clear`, `@hud show`), over sun-lit sand: the beach 1368 and the sandy field 108297, each at
eye height and from above. The room panel's ground and the lower right's shade come out much darker over bright sand
than the computed 5.4 / 2.2: OB/DB/PB, aggressive/normal and the dim Drawn:/Missing: lines all read clearly at 3x.
The weakest words on screen are elsewhere and outside this ticket: an area label in the world (white on light sand,
from above) and the thin top performance line over bright sky.

Evidence: <storage>/tmp/fix457-day/ on arch (four pictures; crops/ has the lower right and the room panel at 3x).
