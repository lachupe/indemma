---
id: "FEAT.139"
kind: "feature"
status: "done"
priority: "P2"
area: "assets/creatures"
legacy_id: "FEAT.139"
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.139 — Unusual creatures: swarms, lights and mist as effects; plant fighters, slugs, walking trees and unique beings as models
## Request

The user, 2026-10-28: "I recalled very special kinds of mobs: swarm of something, vines, slime ? slug abominations -
check the database for unique mobs", then on the survey: "That's a nice set, write it down as a ticket for
generation or handling".

## Goal and scope

Every unusual creature of data/mobs/mobs.json is drawn as what it is, in one of five ways. The counts are its log
files in the user's logs plus the community logs (storage/mob-models-2026-10-26/mine.tsv, community.tsv); the bodies
are today's. No mob is named slime or ooze; the slugs, leeches and worms come nearest.

**1. Effects, not models (client work).** A small effect kit in the game, each piece a drawn creature with a name
plate, target ring and fight like any other: a buzzing cloud of small dots, a drifting soft light, a patch of mist,
two eyes in the dark. Nothing here is a light node (BodyProps' rule: an emissive shape, never a light that darkens or
washes the map).
- Swarm cloud: mosquito swarm (176), swarm of blow-flies (154, and 55 fights in the user's logs), swarm of midges
  (144), red ant colony (130, a crawling patch on the ground), swarm of hornets (17). Today the Quaternius wasp.
- Drifting light: the enchanting will-of-the-wisp (160), tiny firefly (29).
- Mist: grey cloud of mist; "the misty shape of a man floats in the air" (a faint man-shape in the mist).
- Eyes: "a pair of tiny eyes gleam at you from the shadows" (48).

**2. Plant fighters: static Tripo props, no rig** (cheaper than a rigged model), with a sway or lash keyed in the
game. Today two Meshy blobs (Vines_Meshy, Fungus_Meshy) carry all of them.
- Vines and roots: mass of vines (154), thick tangle of vines (114), thick tangle of dark vines, clump of roots (61),
  massive tangle of roots (11), small tangle of roots, heap of rooting stems.
- Fungi: black fungus (132), giant fungus (130), dripping yellow fungus (16), brown fungus (11), "a giant, strange
  looking green fungus is here, ready to devour you in seconds".
- Bushes: giant spine-bush (23), broomrape plant (15), mass of buckthorn.

**3. Slugs and worms: rigged Tripo models (serpent frame).**
- Giant slug (45): its own model.
- Worm (88), small and large leech (104, 89): the beasts-2 leech, recoloured or resized (tripo_install.py variant).
- The worm-like creature in Moria (2): its brief is a guess; the user examines it in the game first.

**4. Trees that move.**
- Awakened trees (about 15: linden, beech, poplar, ash, yew, birch, rowan, "an old, wise tree with penetrating
  green eyes", withered old tree, menacing looking tree, giant and ancient yew): the beasts-2 huorn (the black
  alder), with recoloured and reshaped variants (tripo_install.py variant --recolour/--proportions).
- Old Man Willow and the willow soul: a model of its own (a notable).
- Ents (Quickbeam, Beechbone, the beech-like Ent, the hornbeam Ent): Ents of their own; today the old Meshy bark ent.

**5. Unique beings: one each, after an examine where there is no description.**
- Dark presence of the monitor (50): no description; examine first, maybe an effect (1) rather than a body.
- Mewlip (25), guardian stone beast (10, today the Meshy stone golem), ice-demon (6).
- Never met in the logs: tentacled beast, ashen aberration, "a wet, gilled reptile-like creature lurks in the
  water here", "something", Nagrorh the abomination (has the Meshy vampire body).

Flow for the models: picture batches as people and beasts (tools/images/bulk_images.py export --frame model), the
user's Tripo run, tools/images/tripo_sort.py and tripo_install.py (docs/references/tripo-pictures-2026-10-27.md).
The effects are client code (EntityView/BodyModel): a separate slice, and its own decision on how they look.

## Acceptance

- Each creature above is drawn as its kind (cloud, light, mist, eyes, plant, slug, tree, unique body), never as
  townsfolk or another kind's stand-in; the shared ones by pins (data/mobs/mobs.json).
- Effects fit the muted look and readability rules: no light nodes, nothing darkening the view, small and
  restrained.
- Each new model is looked at in renders before it is pinned; asset provenance and the store record on the branch.

## Validation

Renders of each model on arch; for the effects, the creature tests and a capture asked of the user first;
`tools/quick_gate.sh creatures_smoke room_mobs_smoke animation_smoke` on arch.

## Decisions and evidence

- Survey of 2026-10-28 over data/mobs/mobs.json (210 names matching unusual-creature words), with counts from the
  user's 1,251 and the community's 2,054 log files.
- Swarms and lights as effects: Tripo cannot model a cloud of flies well, and a light is not a body.
- Plant fighters unrigged: they do not walk; a sway keyed in the game is enough.

## Handoff / resume

Updated: 2026-10-28 CET
Commit: none yet
Implemented: nothing
Validation: none
Next action: decide the order; the cheapest first step is the plant fighters (2) and the giant slug (3) as one
picture batch
Blockers / unverified: the worm-like creature and the dark presence of the monitor wait for the user's examines
Proposed TODO / changelog text: "Unusual creatures drawn as what they are: swarms, wisps, mist and gleaming eyes as
effects; vines, roots and fungi as plant fighters; the giant slug, walking trees, Ents and unique beings as models."

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted props, figures, light, map, client list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
