---
id: "FEAT.62"
kind: "feature"
status: "done"
priority: "P3"
area: "assets/characters"
legacy_id: "FEAT.28 (dressing branch, 2026-10-14; renumbered 62 on landing)"
owner: "unassigned"
source: "User request in conversation, 2026-10-14"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.62 — Dress figures in their worn equipment, with dyed and coloured gear
## Goal and scope

The user, 2026-10-14: they want to be able to "dress" figures with all the equipment the game has. And:
"We have painted (dyed) armour, like green fine metal breastplate and lots of plain equipment may also
have colour."

A figure (the player, other players, mobs) shows what it wears: helmet, body armour, cloak, arm and leg
pieces and shield, not only the wielded weapon (`docs/weapons.md`). The colour of a piece follows its
MUME name, whether the piece is dyed or painted ("a green fine metal breastplate") or plain gear whose
name gives a colour or material ("a black cloak", "a brown leather jerkin"). Requested, not yet designed.

Split out 2026-10-14: FEAT.66 (colour from item names, also for weapons drawn today), FEAT.63 (Tripo
P2.0 in our tool), FEAT.64 (full UAL clips), FEAT.65 (procedural creature motion).

Related: A.14's open question "Whole models per variant, or one base body per race and sex with outfits?"
(this task depends on its answer); FEAT.25 (the inventory's anatomical slots); 9.7 (wear/remove sets);
A.11 ("models stay neutral and are tinted at draw time"); `docs/inventory.md` (item name to category
table: armour/jerkin/tunic/dress/...); `docs/weapons.md` "Design" (weapon tints by name: black to dark
iron, silvery to steel, golden to gilt).

## Acceptance

- A worn piece MUME reports (equipment list, `Room.Chars`, room line or MumeDB gear) appears on the figure
  in its slot; removing it removes it.
- Colour comes from the item's name: a dyed or painted piece takes its colour on the painted surface only
  (the metal of a green breastplate is green paint over metal, not green glass); a plain piece takes the
  colour or material its name gives, else the category's default.
- Colours stay in the muted, earthy palette: name colours map to muted tones (no saturated "green").
- One model per category and slot, tinted at draw time: not a model per item or per colour.
- Works across races and sexes at their true heights (A.13) without the body poking through.

## Validation

To be decided with the design: a smoke test that dresses a figure from an equipment list and checks
pieces, slots and tints; a colour-name table test; an off-screen lineup only when the user asks.

## Decisions and evidence

- **Decision 2026-10-25, the user: "That will be one of the last to approach".** Priority P3, status open; the open questions below
  wait until it is approached.

Open questions for the user:
- Whole models per variant (A.14) or one base body per race and sex with separate garments? Dressing
  wants the second.
- Which slots first? Suggested: body armour, helmet, cloak, shield; then arms, legs, hands, feet.
- Do mobs dress from MumeDB gear too, or only players?
- Paint/dye words and palette: which colours MUME uses (to be counted from the logs, as weapons.md did for
  weapon names).

Notes from the 2026-10-14 conversation (research, not decisions):
- Technique: garments skinned to the shared UAL skeleton (as Quaternius's Modular Character Outfits,
  already installed) attach at run time; rigid pieces (helmet, shield, pauldrons, bracers) hang on bones as
  weapons do. Hide or shrink body parts under a garment; fit per race by shape keys or per-race variants.
- Colour: textures split into a mask (paintable surface vs metal/leather/cloth trim) so one shader tints
  only the painted part; MUME colour word to muted tone by a table.
- Garment sources: Tripo P2.0 (released 2026-09-21) separates clothing and armour as parts, gives quad
  meshes (easier to fit to a base body) and Smart UV (clean masks for tinting); its segmentation v2 (beta)
  also splits uploaded meshes (Meshy figures). Unproven for us: whether our API key reaches P2 (v2 API vs
  v3 host), its price, and the parts' quality. Check by Tripo's free validation trick first, see
  `docs/tripo.md`; every paid step priced and confirmed.
- Weapons in hand (related, not this task): bodies without finger bones keep hands as modelled; P2's
  Mesh Edit can re-make only the hands as fists. The full Universal Animation Library (UAL2 Source,
  $14.99 on itch.io, CC0, the rig and clips as .blend) adds weapon clips; its paid-only spear, bow and
  dodge clips are unverified (check Quaternius's animation viewer before buying).

## Handoff / resume

Updated: 2026-10-14
Commit: branch `claude/feat-dressing-task` (this record only)
Implemented: nothing; the request recorded
Validation: none
Next action: the user answers the open questions; then a design with an adviser (a big piece) and a priced
Tripo P2 trial of one armour set
Blockers / unverified: A.14's body question; Tripo P2 access and price
Proposed TODO / changelog text: none until built

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
