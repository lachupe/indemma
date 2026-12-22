---
id: "MAPEDIT.76"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.76"
owner: "unassigned"
closed: "2026-11-20"
---

# MAPEDIT.76 — The Trollshaws' Canyon Trail (6572-6577) over its canyon: the canyon floor drawn above the trail, a hill where the deadly fall is

Request: the user, 2026-10-20, in game at Canyon Trail 6576 on the full5 world (screenshot: a rocky hill rising north of the trail):
"6577 is wrong read. 1n of this is a deathtrap, which should be a deadly fall to the canyon floor. all rooms 1n are canyon floor."

Rooms / stable keys (MMapper x,y): the trail 6572 (373,-64), 6573 (374,-64), 6574 (374,-65), 6575 (375,-65), 6576 (376,-65), 6577
(377,-65); the deathtraps north of it, Canyon 6584 (374,-63), 119703 (373,-63), 119702 (375,-64), 6587 (376,-64: "En route to the ground
far below"; 6572, 6573, 6575 and 6576 lead north into it); the canyon floor 6790 (376,-63), 6791 (377,-63: "sheets of rock rising a
hundred"); A Rocky Valley 6792 (377,-64, up from 6791), 6793, 6794.

Cause: the bake (full5) put the canyon floor at 14.8 (6790) and 12.1 (6791), over the trail's 11.9-13.4: nothing joins the floor to
the trail but the deathtraps, so the story solve left it level. The catalogue read the trail right (a drop north, a cleft north, from
"the depths of the canyon", "the deep canyon to the north"), but a drop cannot go below a room held level beyond it, and the floor's own
"sheets of rock rising" walls raised the land between them: the hill in the picture.

Edit: data/overlays/heights_hand.json HS.33 (6790 and 6791 share one floor) and HS.34-HS.36 (6575 and 6576 over 6790, 6577 over 6791,
by at least 13.8, three storeys: "a deadly fall", "the ground far below", walls "a hundred" feet; the amount the coordinator's choice,
to be judged on the look). Undo: remove HS.33-HS.36.
Acceptance: after a rebake, the land falls from the trail north to the canyon floor (a cliff), no hill north of the trail; the user's
look at 6576/6577.

**2026-10-24 audit:** acceptance case for FEAT.91 package 5 (and 20); HS.33-36 (1d9dc9a42) to be removed if the fall rule makes them redundant; fall rooms 6584, 6587, 119702, 119703 not DEATHTRAP-flagged.

**2026-10-24, FEAT.91 packages 5 + 20 (branch feat91/5-chasms, not landed):** the fall rule now makes the chasm. The four Canyon
rooms are one chasm (fall cells touching at a corner); trap_features() cuts the lip north of 6572, 6573, 6575, 6576 and the far
walls (6790 south, 6792 west), the bed over the four cells at the floor below; the story stands 6572/6573/6575/6576 12 over 6790
(the rule's edges: HS.34 and HS.35 removed as redundant). HS.33 (one floor) and HS.36 (6577 over 6791) stay: without them the
trial left 6791 at 8.5 and 6577 4.2 over it. Trial: trail 14.1-16.2, floor 2.1 (6790 and 6791). Captures before/after in
storage/tmp/feat91-5/ (canyon-above, canyon-eye). Open for the user's look after the release.

## Fable review note, 2026-11-11

Stays a hand edit only until FEAT.227; there a trench object may re-solve its members' floors once (the escape from "floors never move"), which fixes the Canyon Trail floor at its source. Source: storage-notes/reviews/fable-render-land-plan-2026-11-10.md B1.1.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Moved out of the pack: done by FEAT.91 packages 5 and 20 (landed, 2e11df645: the fall rule cuts the chasm north of the Canyon Trail) and HS.36 (6577 over 6791); the rest is FEAT.227's trench (Fable note 2026-11-11). Waits for the user's look.
