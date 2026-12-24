# 0530 — Elven roofs are steep with a slight curve
Status: accepted, revised in part by 0548
Date: 2026-12-22   Decided by: the user (via the House kit session)
Tags: cities, roofs, kits, houses, elven   Tickets: FEAT.633

## Evidence
The user, 2026-12-22, asked whether elven roofs should be curved or straight, with both shapes drawn on Harlond:
> I guess slightly curved is good. Look at the screenshot for inspiration as well

The screenshot shows a commercial set of tabletop houses. It is for inspiration only: no model, measured outline or texture of it is copied.

## Context
ADR 0174 kept the elven lid's shape and curve: low, with a deep sag and an eave that ends almost level. The house kit then planned one roof over
elven houses that touch, in that shape (`curved`), with a steep straight one (`slender`) beside it as a choice.

## Decision
- The kit's elven roofs in the Grey Havens and Rivendell are steep and slightly curved: steepest at the ridge, easing towards the eave, and still falling
  at the lip. The shape is `gentle` in `data/house_kit/elven_looks.json`, whose `shape` names the one in use.
- Gables and spires stay.
- House kit's choice, not the user's word: the ridge is a plain roll and the gable's edge a plain board, without knobs, scallops or curled feet. The user
  spoke of the curve only and may change this after seeing the roof.
- The colours of ADR 0174 stay: white tile in Rivendell, grey slate elsewhere, dark wood on Rivendell's pavilions.
- `slender` and `curved` stay in the file for comparison and are not drawn.

## Why
The user's choice between the two. The picture's roofs are steep with a gentle sweep; the old shape is low with a strong one.

## Consequences
- Revises ADR 0174 in part: its clause "The elven lid's shape, curve, gables and spires stay" holds for gables and spires only, where the kit plans the roof.
- A lid the kit does not plan (pavilions, platforms, domes, elven lands outside the two places) keeps the older form until the kit reaches it.
- A change of shape needs `python3 -m tools.house_lab.elven_roofs` and its `elven_roofs.json` in the same package, and no bake.
- Struts, chimneys and an arched eave over doors are a proposal only. The user sees the roof first.

## Sources
FEAT.633; the user to the House kit session, 2026-12-22; `docs/current/house-parts.md`, "Elven roofs".
