---
status: current
checked: 2026-12-31
---
# Equipment: switching weapons and gear, and the bags it lives in

Topic **Equipment** of the client track, [FEAT.913](../backlog/features/FEAT.913.md). Findings only: parked, nothing is built.

The user, 2026-12-30: "The game seems to have the variable for the main weapon, but lacks understanding how weapons work. Some are
two handed, some are single handed. So, we need equipment switching functionality. The problem is - everyone did it in a
different way. Some put it things in the backpack, some dont." And: "May be by providing a system that supports all types of
weapons in general (very long aliases in the code ...). And when the char logs in, we can see which weapon skills he has and
align?" Then: "Compare how khazdul swaps items. How he handles containers for the items. (rings, scrolls, draughts) How does
he handle different kinds of backpack (satchel, sack) ... Write down all findings, close for now, i guess".

## Main finding: MUME already names weapons by class

Weapons carry a keyword for their class, so one alias fits every weapon of that class, with no variable to fill in.
Counted in `data/items/item_stats.json` (the keywords MumeDB lists), 2026-12-30:

| Keyword | Class | Weapons of the class that carry it |
|---|---|---|
| `sweapon` | slashing | 27 of 30 |
| `stweapon` | stabbing | 13 of 14 |
| `pweapon` | piercing | 26 of 26 |
| `clweapon` | cleaving | 11 of 17 |
| `cweapon` | concussion (crushing, pounding) | 24 of 32 |
| `fweapon` | bows and crossbows | 11 of 11 |
| `wweapon` | whips | 3 of 3 |
| `chweapon` | charging (lances) | 2 of 2 |
| `tweapon` | two-handed | 17 of 22 only two-handed, 4 of 5 that go either way |

- Most of the gaps are two-handers that carry only `tweapon` (halberd, poleaxe, great warsword, war mattock).
- A weapon that goes either way carries both: steel claymore `sweapon tweapon`, steel-shafted mattock `cweapon tweapon`.
- Oak staves, the istari wand and the black runed sceptre carry none. They need their own word.
- The user's old `sla`, `sta`, `smite`, `po` use exactly these: slashing, stabbing, two-handed, concussion. They are not labels:
  MUME's `label` works on characters only (help labels).
- The keywords stand in the old play logs too. Not tried live in today's MUME.

## What MUME does by itself (its help pages)

- `draw <weapon>` takes a weapon from the inventory or a sheath. The one in hand goes into a free sheath, a bow onto the
  back, else into the inventory. It does not look into a backpack.
- `wield X 2` holds in both hands, `wield 1` and `wield 2` change the grip of the weapon in hand. Plain `wield tweapon`
  therefore does not promise two hands for a weapon that goes either way.
- With a two-handed weapon only a buckler or target shield can be worn.
- `get X all` searches all containers. Not checked: whether that includes containers lying in the room.
- A command that takes worn, carried or room things searches in that order; `2.boots` is the second match.

## Khazdul compared with the user's setup

Sources: Khazdul's published profile `bridge/launcher/templates/khazdul.tin` in https://github.com/Khazdul/mumecockpit
(0fffa08b, 2026-09-26) and https://github.com/Khazdul/webcockpit (8cdee2af, 2026-12-30). The user's: the Core rules file.

| Things | Khazdul | The user |
|---|---|---|
| Rings | one function `_eq_ring NAME`, 10 short aliases call it. Remembers the ring worn in `$ring`: take off, get the new one from `sable`, wear, put the old one into `sable`. Does nothing when that ring is on | one written-out alias per ring, always `sable`, takes off `ring` whatever it is |
| Cloaks | the same shape, `_eq_body` with `$abody`, 12 aliases, container `pack` | `def`, `moves`, `ob`, `fur` with `$cloak`, `$fur`, container `$pack` |
| Body armour | `rem $body;wear plate`, loose in the inventory. Triggers on 8 "You wear ..." lines keep `$body` right | none |
| Head | `rem helm;wear circlet`, loose | through the backpack, `$onhead` |
| Boots, gloves | `rem boots;wear 2.boots`, loose | through the backpack |
| Scrolls | `get azurescroll all;recite azurescroll`: from whichever container holds it | the same; parchments from `sable` |
| Draughts, miruvor | `get draught pack;quaff draught`, always `pack` | draughts from `$pack`; antidote, cup and miruvor from `$pouch` |
| Arrows | `$acontainer` is `quiver` or `case`, and sets `$arrow` to arrow or bolt | none |
| Weapons | three keys send `draw $weap1`, `$weap2`, `$weap3` | `we`, `ws`, `wd` wield a variable; `sla`, `sta`, `smite`, `po` wield by class |
| Shield with a two-hander | nothing | `smite` puts it into the backpack, the others fetch it |

**Kinds of bag.** Khazdul does not handle them: `pack` and `sable` are written into the aliases, and satchel or sack appear
nowhere. The user is ahead here with `$pack` and `$pouch` (`set_pack satchel`), but the ring, head, boots, belt and shield
aliases still say `backpack` or `sable` outright. The keywords show why one word cannot serve:

| Bag | Keywords | Does `pack` find it? |
|---|---|---|
| a leather backpack | backpack, pack | yes |
| a silvan satchel | satchel, pack, silvan | yes |
| a leather satchel | satchel, leather, bag | no |
| a large sack | sack, large, largesack | no |
| a sable pouch | pouch, sable | no |

The web client has no gear swaps. Its help shows one container variable as an example (`setc quiver`, then `pa arrow`).

**Worth taking:** the one swap function for rings and cloaks, "already on, do nothing", and scrolls from `all`.
**Weak in it:** the remembered ring or cloak is wrong after a change by hand or a refused step. Our client reads the worn
gear (`MMapper.Char.Equipment`), so it need not remember.

## Gear that makes a blow miss

The user, 2026-12-31, "Important combat addition of the later years": "Cloaks that let and tunics (there are a few) that i think
might produce different messages and let someone avoid being hit. Also spears that keep attacker at bay. But this existed for ages".

**Tunics.** Three are listed as "Confuses attackers", all worn on the body: ebony (anyone), grey (anti-evil), frayed (anti-good).
MUME's identify on the ebony one: "It confuses attackers and grants a chance of combat elusion." They share one message, in two forms:

    A bulky goblin warrior (x) tries to hit Someone, but his ebony tunic shimmers and shifts him.
    Your ebony tunic shimmers as a mother eagle fails to hit you.

The opening of a fight can be turned aside too ("tries to engage").

**Cloaks.** No cloak with this effect is in our item data, and no such line in the saved logs. The user named "new cloaks for hit
evasion" already on 2026-10-15 (FEAT.38). Missing: a cloak's name and one line of its message. To be found out in [FEAT.945](../backlog/features/FEAT.945.md).

**Murky fog.** "A torrent of murky fog surrounds X as he steps just out of reach." (the user, 2026-12-31). The client does not read it:
[FIX.2487](../backlog/fixes/FIX.2487.md). Two cases in the saved logs, both of 2026, both right after the logger's own bash, so it may
be a bash avoided. What causes it, a cloak perhaps, and the wearer's own line are not known.

**Spears.** A stabbing weapon (`stweapon`) held in ONE hand may strike first at an attacker with a shorter weapon and make the
first attack fail. The chance goes by reach: weapon length, then height (help stabbing weapons).

**Already in the client**, checked 2026-12-31 by running the patterns of `CombatLines.cpp` (indemma-libs 9c8d36e) over the user's
three lines and the saved logs: tunics are a `dodge` with detail `shimmer` (the figure dodges in a silver wash, "Shimmer"),
keeping at bay is a `parry` ("Kept at bay") or a failed one ("Got through"). The lines not read were wrapped or recoloured by a player's own
client. The tunic pattern asks for the word tunic, so a cloak's message would not be read.

**For switching gear:** a body or cloak slot can be chosen for elusion, and a spear is a choice for the opening of a fight with
a shield on, not only for its damage. Neither shows in OB, DB or PB, so a suggestion from numbers alone would miss both.

## What the client has already

- Worn gear with slot and `twoHanded`; containers it has seen a listing of, with their keyword.
- Which weapons go either way (`EquipmentDoll.allows_both_modes`), and `wield X 2` on the doll.
- The skill table, read once per login (`KnownSkills`), with a word such as Excellent for each weapon class.
- Rules reach `$gmcp` lists by index only, so no rule can ask "what do I wield".

## Decision that stands, and the question for later

The user, 2026-10-15 (FEAT.38): "A swap is whatever the player's alias does ... So there is no separate swap mechanism. The
client provides aliases". `$pack` and `$pouch` stay variables. The request of 2026-12-30 reopens this; it is not decided.

1. **Aliases by class (recommended first).** Long names nobody else uses, such as `weapon.slashing` and `weapon.twohanded`,
   built on MUME's keywords and shipped with the client. Players point their short words at them. Keeps the decision.
2. **Read-only values** for the weapon, shield and bag worn, so that `$pack` can fill itself and aliases can test for them.
3. **A command `#weapon ROLE`** that works out the steps (shield off, weapon back where it came from). Reverses the decision.

Skills at login can only suggest: the best class known, never a change of the player's weapon by itself.

To check live before building: `draw tweapon` and `wield tweapon 2` with a mattock and a claymore carried, with a tower
shield on; `get X all` beside a container on the floor.
