---
id: "FEAT.247"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted cities and instances list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.247 — Guild wall fittings: a fitting set that hangs on any kit, for guild rooms
## Goal and scope

The user, 2026-11-12 (decision 1, amended the same day): "would be nice to have wall fittings for guilds": a guild fitting set that hangs on any kit. Shop and inn fittings and per-kit function panels are parked (see the parked record). A guild is recognised by its room flag and, sometimes, by its special wandering mobs (keepers), not by a name match.

Rooms: 33 guild and training rooms (Fornost 10, Rivendell 5, Bree 3, Grey Havens 3, Tharbad 2). Words: weapon rack 12, target 5, torch 5, lamp 5, mat 3, shield 3, board 3. Existing: banners by guild (mage, cleric, warrior, ranger, scout, orc), racks, dummies, targets.

Fitting set (wall-hung, one or two a room, any kit): a board of crossed weapons or a painted shield, weapon pegs and racks, a shrine niche, banner rails, a wall plaque, a torch sconce. Most models exist unused (study E.x): `temple_banner_rail_triple`, `arcane_banners_pair`, `arcane_seal_disc_bronze` (plaque, never drawn), `dungeon_wall_torch_single` and `made_torch_sconce`, `outpost_sword_rack`, `outpost_spear_rack`, `outpost_polearm_rack`, `props-orc/weapon-rack`, `arcane_skull_horned` (trophy), `temple_wall_niche_shrine`. Pieces not imported to the registry are imported first. Only missing pieces go to Model generation (weapon pegs row 31 partly).

Rule: place the fittings on the room's inner faces of whatever kit the room wears, by the guild flag; the guild banner keeps its guild.

## Acceptance

- Each of the 33 guild rooms shows one or two wall fittings on its walls, whatever the kit.
- Rooms that are not guilds get none; no function is inferred from a room name.
- Fittings use existing models where one fits; the registry lists each with the room reason (provenance).

## Validation

Rule tests for the rule and data part (run on the desktop, `ssh arch`, never on the ThinkPad); captures taken off-screen on the desktop, before and after, of the places named above (the capture list of study section A.5 gives the 'before' set). Quick gate; no Godot on the ThinkPad. Rule test: guild flag to fittings on a sample of each kit. Retexture rows are not approved: a retexture of an existing model (10 Meshy credits each) needs the user's yes first; the study's credit estimate is not an order.

## Decisions and evidence

Source: kits study 2 (indemma-knowledge proposals/kits-study-2-1112, STUDY.md), ticket 7 (guild part only), decision 1 (amended).

## Handoff / resume

Updated: 2026-11-12 (filed from the study by the kits-tickets session)
Commit: none
Implemented: nothing; record only
Validation: none yet
Next action: pick up when unblocked; claim with tools/claim.sh
Blockers / unverified: none

## Closed by the user, 2026-12-25

> Close

Source: in chat to Orga Small, 2026-12-25 (pasted cities and instances list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
