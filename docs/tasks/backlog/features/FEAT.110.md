---
id: "FEAT.110"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
legacy_id: "FEAT.110"
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.110 — Player bodies remade in Tripo Studio from the picked portraits

## Goal and scope

The user, 2026-10-24: the Tripo subscription (about 150 models, made by hand in Tripo Studio) first goes to the player
bodies. The user picked 35 HUD portraits, one for each race, sex and look. Codex draws a T-pose picture from each, the
user makes the model in Tripo Studio on the desktop or the laptop, and the zip is taken in and installed. Schu and the
Meshy orc warrior (avatar `orc--warrior--male--03`) complete the set. The other portraits are parked out of the game.
The old player bodies are parked too, kept for later NPC use.

Steps and who does each: [docs/tasks/player-bodies/README.md](../../player-bodies/README.md). Owned paths:
`data/players/body-plan.json`, `tools/player_bodies.py`, `assets/ui/avatars/` (index, prompts),
`data/races.json` (body lists, when bodies are installed), `assets/creatures/tripo/players/`.

## Acceptance

- `assets/ui/avatars/index.json` lists the 37 kept portraits only. The other 161 are in
  `keep/avatars/parked-2026-10-24/` with `status: parked` in `prompts.json`. Done 2026-10-24.
- `tools/player_bodies.py status` reports each of the 35 bodies' step. `intake` moves a zip named with a body's code
  into `keep/tripo-studio/player-bodies/<code>/` and leaves a zip without a code where it is.
- Each installed body is first in its race's list in `data/races.json`, at 1K/2K/4K. The body it replaces is listed as
  parked, with its files kept. No race is ever left without a body.

## Validation

`hud_top_band_smoke` (the portrait catalogue still gives the profile and group portraits), `python3
tools/player_bodies.py status`, and an intake `--dry` run against a test zip.

## Parked bodies cast as named NPCs (2026-10-25)

The user, 2026-10-25: "make sure old bodies are still in the pool and reused"; "They are actually worth considering for
some prominent positions. May be unarmed preferably, but prominent." Each of the 31 parked bodies was looked at in the
model itself (front and side renders of the GLB with its texture; no T-pose pictures exist for the Meshy player
bodies). Cast by race and sex onto named NPCs that had no body of their own: a hand's `model` in `data/mobs/mobs.json`
(`by: hand`, `at: 2026-10-25`), or ahead of a shared common body in `data/mobs/notables.json` for the two she-trolls.
No hand-picked pin was replaced; no common mob got one. Unarmed bodies went to unarmed roles; the four armed ones
(shield or bow on the back) to a marshal, a gatekeeper, an elven captain and his rangers, and a spear-wielding orc.

| Parked body | Look (in the model) | Armed | Cast as |
|---|---|---|---|
| Man_Warrior_Male | grey-bearded, mail, green cloak | round shield on back | Haldin, Rohir field marshal |
| Man_Caster_Male | older man, blue-grey robe, belt pouches | no | Dolbeth the Seer (old man in a grey robe), Yerik the Sage |
| Man_Scout_Male | hooded green ranger | bow and quiver on back | Harry the Bree Gatekeeper |
| Farmer (Quaternius) | farmer, hat, dungarees | no | Farmer Green (also zone_models' pin, and the civilian pool's "farmer" as before) |
| Traveller_Male (Quaternius) | traveller with a large pack | no | Fardur the guide |
| Man_Warrior_Female | hooded woman, plain tunic, belt pouch | no | Janice the guide |
| Man_Caster_Female | robed woman, shawl, satchels | no | Mrs. Brown (a worried Bree-woman) |
| Elf_Warrior_Male | silver-grey lord, long cloak | no | Orophin, Lord of the Galadhrim |
| Elf_Caster_Male | grey-robed elder | no | Amanrandil the High Daedeltir, Aldereon |
| Elf_Warrior_Female | pale blue gown, cloak | no | Celebrindal, Lady of the Galadhrim; Uiniel half-elven (lady in blue) |
| Elf_Scout_Female | hooded, green leathers | no | Anarwen |
| Elf_Scout_Male | leathers, cloak | quiver on back | Maheel the elven Captain, Rehan and Sinor the elven rangers |
| Hobbit_Warrior_Male | waistcoat, red breeches, cloak | no | Mr. Mugwort, Otho Sackville |
| Dwarf_Warrior_Male | helmed, armoured | no | (already the pin of Vig, Nordri, Rekk, Ginnar, Dori, Frar, Frag, the overseer) |
| Dwarf_Scout_Female | hooded, backpack | no | Heidi the stable-hand (a young dwarf, MumeDB) |
| Orc_Warrior_Male | armour, tooth necklace | no | Grachul the Ohurk-murg, Bulag |
| Orc_Caster_Male | hooded shaman, bone charms | no | Mrak the orkish shaman |
| Orc_Warrior_Female | crested helm, ragged armour | no | Lazrria the Orkish Commander |
| Orc_Scout_Male | hooded, bracers | quiver on back | Khorg the Ohurk-gothai (wields a spear) |
| Troll_Warrior_Male | horned helm, green cloak | no | Karcarak, Umuk |
| Troll_Warrior_Slender_Male | gaunt, ragged | no | Bathmhurz the Ancient, Urgorl |
| Troll_Warrior_Female | hulking, hides | no | the ugly troll mother (notable, before Troll_She_Female) |
| Troll_Warrior_Slender_Female | gaunt, long hair | no | the ancient she-troll (notable, before Troll_She_Female) |
| Black_Numenorean_Scout_Male | dark leathers, bandolier | no | Cinard the Master Thief |
| Black_Numenorean_Caster_Female | dark gown, red cape | no | Jhadur the Southron (lady in foreign garb) |
| Black_Numenorean_Scout_Female | hooded, dark | no | Thena Shadowstalker |

Left unused, with the reason in `data/races.json` `parked_unused`: Dwarf_Warrior_Female and Dwarf_Caster_Female (no
named dwarf woman besides Heidi), Orc_Caster_Female (Lazrria is the only named orc woman), Hobbit_Scout_Female (bow on
her back; Lobelia carries none), Black_Numenorean_Caster_Male (no unpinned Black Númenórean). Guesses: Anarwen's and
Thena's sex is read from the name; Mrs. Brown's race is not stated (her record's brief makes her a Bree-woman).
`tests/profiles_smoke.gd` (`parked_use_checks`) now checks each parked body is pinned or listed unused (not both), is
none of the townsfolk, and goes by a hand only to a named NPC. Not looked at in game.

## The user's review (2026-10-25)

The user, 2026-10-25: (1) "Now that avatar images are equal to body selection - they should be linked. I would also
hide class based filtering for now"; (3) "remove models like this from prominent positions. Keep a list to replace them
almost asap."; then "somehow all tripo models have very short hands", "It seems all bodies are like this, almost. Some
were not."

- **Body and portrait, one choice.** In the profile creation form a body with a portrait selects it (even over one
  picked by hand), and a portrait picked in the picker selects its body when the race lists it
  (`ProfileScreen.follow_body_avatar()`, `follow_avatar_body()`). A body without a portrait leaves a hand-picked portrait
  alone; a portrait without a body leaves the body. Class filtering is hidden, not deleted:
  `AvatarCatalogue.CLASS_FILTERS = false` hides the picker's class drop-down, stops the class sorting portraits and
  bodies, and a class change no longer resets the body; the class itself is still chosen and saved. Checked in
  `avatar_profiles_smoke` (each linked body and portrait, both ways) and `profile_creation_smoke`.
- **Crude bodies off the named NPCs.** The screenshot is `Man_Warrior_Female_Meshy` (Janice the guide): brown hood, mail
  coif and shoulders, dark baggy trousers, boots (rendered off screen with its texture). Every parked Meshy player body
  is the same generation, 2,900 to 3,300 triangles (the Tripo player bodies 10,000 to 20,600); the Quaternius Farmer
  and Traveller are flat-shaded (70 to 80% of their area on flat facets). So all 35 hand pins and the two she-troll
  notable entries of d4511360b are reverted: `mobs.json` and `notables.json` are back to their state before it. 24
  bodies move to `parked_unused` with "crude low-poly: replace"; the five already unused get the same prefix. Farmer
  stays in the zone pools (common farmers) and Dwarf_Warrior_Male on the eight dwarf notables pinned 2026-10-09 (A.18,
  the overseer an accepted proposal), so they are not listed unused. The replacement list is
  `data/players/replace-soon.json`: each NPC, its old body, what it has now, and its look brief (race, sex, garb from its
  MUME description, `data/things/mob/<npc>.json`), plus the same-class bodies not demoted (the dwarf notables, the
  half-elf and other Meshy player bodies, the hand-picked Meshy notables such as Elrond and Gandalf: the user decides).
- **Short arms: the models, not the rig.** Measured on all 59 player bodies (rest against the idle, off screen): the
  retarget keeps every arm's length exactly (rotation only), and the elbow and finger turns equal the UAL mannequin's own
  idle. The arms are short in the models: shoulder to wrist 0.24 to 0.29 of the head joint's height on the Tripo
  bodies, against 0.30 to 0.41 on the Meshy ones and about 0.37 on a real adult; T-pose span 0.73 to 0.90 of the height
  (about 1.0 on a real adult). The cause is the T-pose pictures: drawn on a tall 1024x1536 canvas, where a T-pose as
  wide as tall does not fit, they came back with the arms shortened (span 0.68 to 0.87), and Tripo modelled them as
  drawn. With the UAL idle's closed fingers (Tripo's rig has finger bones, Meshy's none, so their hands stay open), the
  hands sit at the belt. Fixed at the source for new bodies: `tools/player_bodies.py` draws on a square canvas, says
  "fingertip to fingertip as wide as the figure is tall" in the prompt, and `proportions` (and `status`) flags a picture
  under 0.92; `body-plan.json`'s 33 humanoid prompts updated. The 33 installed Tripo bodies need new pictures and new
  models (Tripo credits); no runtime stretch was made. `profiles_smoke` now checks each rig keeps its arm length in the
  idle (within 3%) and warns on bodies whose arms are short. Pictures: storage/tmp/feat110-arms/ (sheet.png).

## Longer arms (2026-10-25)

The user, 2026-10-25: "Is it possible to manually pull the arms a bit to fit the 1.0 rule? :("; "Not all tripo body,
Schu for example is ok. It needs to do measurement at least." `tools/player_bodies.py stretch-arms [CODE ...] [--dry]`
measures each installed humanoid Tripo body of the plan from its 4K master in keep/ (`tools/blender/stretch_arms.py
--measure`: the span as if the arms were held out level, shoulder breadth plus each shoulder's reach to its furthest
fingertip, over the height sole to crown) and lengthens the arms of those under 0.95: the upper arm and forearm along
their own axes by one factor towards 0.985, at most 1.25 (no smear seen at 1.25); clavicles, hands and fingers keep
their size. The pose is applied to the skin and then as the rest, so nothing is scaled at runtime. The stretched master
is finished and installed again with its tiers as install does it (`character_texture_tiers.json` finish:
"--smooth; stretch_arms.py --factor F first"); the masters in keep/ are untouched and the bodies installed before are
in keep/tripo-studio/player-bodies/<code>/before-stretch/ (copy back to undo). Each body's `arms` in body-plan.json
records the span before and after, the factor and the cap.

All 34 installed Tripo player bodies of 2026-10-24/25 were under the line (0.75 to 0.93) and were stretched; 26 hit the
cap and end at 0.85 to 0.96. Left as they are: Schu (1.05) and Orc_Warrior_Male_Tripo (1.08, made from the Meshy orc,
an A-pose), which are not plan bodies, and the Beorning bear. `profiles_smoke`'s short-arm warning no longer names any
stretched body but Troll_Warrior_Male_Monstrous_Tripo (0.18 to 0.23 of head height; 1.49 wanted); arms keep their length
in the idle. Before and after (T-pose and idle) for every body: storage/tmp/feat110-arms/stretch/sheet.png; relaxed
fingers in the idle tried on two bodies (sheet-open-hands.png), not applied. Store pushed (eae6836f). Not looked at in
game.

## Handoff / resume

Updated: 2026-10-25 (CEST)
Implemented: 35 Tripo bodies installed; the review of 2026-10-25 (linked body and portrait, class filter hidden, crude
bodies off the named NPCs, short arms traced to the T-pose pictures), branch feat110/review-1.
Next action: the user looks at the stretched arms (storage/tmp/feat110-arms/stretch/sheet.png) and the open hands; the
26 capped bodies (span 0.85-0.96) and the monstrous troll may still be remade from the square prompts; new models for
data/players/replace-soon.json.

## Legs and arms in one pass (2026-11-02)

The user, 2026-11-02: "all except Schu had this issue ... can you check all models and see if we can get hands a bit
more longer, like comparable to Schu?"; "at least man female models have way too long legs. If possible this could be
fixed by changing both directions at the same time ... please check ALL models." `tools/player_bodies.py
body-proportions [CODE|NAME ...] [--dry]` replaces stretch-arms (tools/blender/stretch_arms.py became
body_proportions.py). It measures every installed humanoid player body from its master in keep/ (height sole to crown;
span; leg = hip joints to sole; torso = hip joints to neck, each over the height) and, from the master, in one pass:
legs over their race's LEG_LINE are shortened to LEG_TARGET (thighs and shins only, feet kept, hips lowered so the soles
stay on the floor; at most to LEG_FLOOR 0.80), then arms are lengthened towards SPAN_TARGET 0.99 of the new height
(upper arms and forearms, ARM_CAP 1.40). Lines: men, elves, orcs 0.505 to 0.50; dwarves, hobbits 0.51 to 0.49 (Schu
0.506 stays); trolls keep their legs. Only the Tripo bodies and Schu change; the Meshy bodies are measured and listed
(their legs lie at 0.45 to 0.54). Records: body-plan.json `proportions` by model path (before, after, factors, rule,
undo = keep/<master folder>/before-proportions/); tiers finish "--smooth; body_proportions.py --legs L --arms A first".
Held by the caps: Troll_Warrior_Male_Monstrous_Tripo (span 0.95, 1.51 wanted), Orc_Warrior_Caster_Female_Tripo (0.965,
1.45), Man_Caster_Female_Tripo (0.94, 1.53); legs held at 0.80 leave the longest (Man/Numenorean casters) at 0.51-0.52.
Sheets: storage/player-proportions/sheet-*.png.

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
