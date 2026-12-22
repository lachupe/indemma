---
id: "FIX.197"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.197"
owner: "unassigned"
closed: "2026-10-15"
---

# FIX.197 — thing_card_smoke red on main: the card under the room card, the chest under the HUD
## Goal and scope

`tests/thing_card_smoke.gd` (fast tier, no map) red on main: in the fast-tier runs on edf756540 (2026-10-15, aza desktop,
`tests/run_all.sh --tier=fast`) and alone on 414237e1e:

```
ERROR: and stands in the world's part of the screen: [P: (890.6747, 362.1486), S: (268.0, 124.0)] in [P: (12.0, 216.0), S: (1256.0, 428.0)]
ERROR: the chest is in sight, with no figure in front of it: (683.2271, 657.7927)
ERROR: and so does a click on a container in the scene
ERROR: a hard blow's jolt moves the view 7.4 px and leaves the card up
ERROR: once the fight's framing has taken the chest 0.0 px from where the card was put beside it, the card goes
```

Log: `/home/aza/mume/storage/long-edf756540/base-fast/thing_card_smoke.log`. Package fast-hud of mume-da, branch `mume-da/fast-reds`.

## Acceptance

- thing_card_smoke green on main, its expectation updated with the superseding commit cited or the code fixed; no check weakened
  without the commit that superseded it.

## Validation

`./run.sh --headless --script tests/thing_card_smoke.gd`; `tools/quick_gate.sh` with the package's six tests at handoff.

## Decisions and evidence

**Bisect** (git bisect run --first-parent from 2eec44c91 (2026-10-09, the fast tier green on the aza desktop) to 414237e1e, matching the test's own failure line, each step run alone (`./run.sh --headless --script tests/<name>.gd`, nice 19)): first-parent first bad `46609469c` (Merge hud-v1-s2); the branch's tip bd99987ce is red too; bisected inside the
branch: first bad `b7e5aa4ba` (HUD v1 slice 1: the palette service, charcoal/parchment/metal, the new anchors,
2026-10-10). So red since HUD v1 landed, not a recent landing.

**Stale expectations** of HUD v1's anchors. (1) The card was required to end above the room card's top, true
while the room card stood at the bottom; since b7e5aa4ba (and b8b3b0b05) it stands at the top left. (2) At 1280x800
the chest of this scene stands at the room's front edge: its centre (683, 658) is under the fight line (bars from
y 652), its upper part under the quick actions' strip (y 626-646, a strip cell takes the click), so the fight
section's scene click opened nothing and the jolt and framing checks failed in cascade.

**Fix:** tests/thing_card_smoke.gd: the card must not intersect the room card (and still lie in the world's part, off the
minimap). For the fight's scene clicks the quick actions are switched off (and on again after) and the click goes to
the middle of the part of the chest inside the world's part (`container_seen()`), checked to be the chest, with no
figure and no HUD control taking the pointer there (`pointer_takers()`). The guards stay: a click on a container in
the scene opens its card in a fight, a hard blow's jolt leaves it up, the fight's framing takes it away.

## Handoff / resume

Updated: 2026-10-15 Europe/Berlin
Commit: 1b32eb507 on mume-da/fast-reds
Implemented: test only; see Fix above
Validation: before: red alone (5 errors, 146 checks); after: green alone, 146 checks (jolt 7.8 px, framing 25.3 px)
Next action: none for the test
Blockers / unverified: a design question left open, not decided here: in a fight at 1280x800 this scene's chest is wholly
covered by the HUD with the quick actions on (strip and fight line over the room's front edge), and ThingCard's
world_rect (Hud.free_rect) does not leave out the quick strip. Whether the camera should frame the room's containers
clear of the strip, or free_rect leave the strip out, is for the HUD's owner.
Proposed TODO / changelog text: thing_card_smoke: follows HUD v1's anchors (b7e5aa4ba): the card keeps off the room card at the top left, and the fight's scene click finds the part of the chest in sight with the quick actions off; test only.
