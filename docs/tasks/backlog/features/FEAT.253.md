---
id: "FEAT.253"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted cities and instances list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.253 — Numenorean kit completion: corner, pillar, pilaster, blind arch, weathered wall, door leaf
## Goal and scope

Complete the Numenorean wall kit, which today has only a straight wall and a wall with a doorway, so corners, ends and long lanes repeat one panel (403 walled Numenorean rooms as places spread; examples 3769 Courtyard of Fornost, 104206 Arnor Lane, 11546 NW Corner of the Wall in Tharbad, 5086). Pieces (model list row 7): corner, pillar in three parts (foot, shaft, head), wall with pilaster, wall with blind arch, weathered wall, and a door leaf.
Models: corner, pillar, pilaster, blind arch and weathered wall are new pieces in the approved first batch (Model generation on the desktop; existing p1 corner and Amon Sul ring wall would need scaling, which the user ruled out). The door leaf is a retexture of openings-door-leaf-planks: NOT approved yet, needs the user's yes (10 credits); until then the plain leaf stays.
Owned: data/props/meshy_kits/ (the Numenorean kit), tools/found_gd/rooms/wall_kit_rule.gd only where the kit's module list lives (stay clear of CULTURE_KITS/PLACE_KITS, which feat/builder-kits owns), bake/side_kits.py if corners need a slot.

## Acceptance

- Numenorean corners use the corner piece; long walls mix plain, pilaster, blind-arch and weathered panels with stable variety per place (fit, room words, hash of the room id).
- Pillars stand where the kit's rule marks pillar slots; no scaled models.
- Rooms of other peoples are unchanged.

## Validation

Rule tests on a made-up map (corner chosen at a corner, no panel repeated more than the rule allows); off-screen before/after captures of FEAT.252 rows 12-13 (Arnor Lane, Courtyard of Fornost, the Tharbad corner); quick_gate + handover_check.

## Decisions and evidence

Source: kits study 2 (indemma-knowledge proposals/kits-study-2-1112, STUDY.md), ticket 6; filed on the user's word, 2026-11-12 ("Yes, file both"). Waits for the models from Model generation.

## Handoff / resume

Updated: 2026-11-12 (Europe/Berlin)
Commit: filed on tickets/kits-study-2-1112
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: nothing yet
Validation: none yet
Next action: see Goal
Blockers / unverified: none

## Closed by the user, 2026-12-25

> Close

Source: in chat to Orga Small, 2026-12-25 (pasted cities and instances list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
