# MUME miscellaneous info (old Gray file)

Saved 2026-10-13 from a player-made info file the user pasted. Numbers are not exact,
and parts are old. Kept as reference, not as a spec.

Useful for Indemma:

- **Health bar levels**: the HP words in battle (Healthy, Fine, Hurt, Wounded, Bad,
  Awful, Dying) and their % ranges. Size or mark the bar by these bands.
- Battle message parts: damage words ("barely" … "extremely hard") with HP ranges,
  weapon verbs, body parts, "tickle"/"shatter".
- Skill knowledge words (Awful … Superb) with % ranges (updated 27.10.2025).
- Alignment phrases, HP/mana/move formulas, race and stat bonus tables.
- Great Eagle destinations, tower repop rules, Lorien citizenship items.

The original text follows unchanged.

```
                               MISCELLANEOUS INFO

### WARNING: any numbers in this file are not necessarily exact!       ###
### This is old Gray file with some addons.                            ###




    I. Numeric part.

    Bears

  After meta stats change: Str:+4 Int:-4 Wis:-4 Dex:+3 Con:+3 Wil:-4 Per:+2

    Some about spells

  Max damage through sanctuary = const - (caster's_wis + target's_wil), where const was 49 in M6, and is some higher 
now (like 52-55).
  Armour % = (spell_level + int - 20) * 2
  Spell_level = spell_efficiency_(visible_in_guild) * your_level. Right if neither you nor your opponent have +attack/spellsave 
eq. Otherwise replace your_level to (your_level + your_attackspell/10 + opponent's_spellsave/10). Of course, if his spellsave is 
negative (brd, star sapphire, enruned, copper, etc), damage of your attack spells will be less, as if you were lower level. Note
also that levels after 25 give you 1/10 of actual your_level (i.e. your_level will be 20 on l20, 25 on l25, and 26 on l35).
  Amount of spells that you can store depends on your level, spell level (not spell_level metioned above!), and amount of items 
that increase your attack spell. Usually each legend mage can store 3 colour sprays (lev 13 * 3 = 33 store units), each correctly 
stated - 2 silence (level 17 * 2 = 34 store units), but if he also have staff with opal in it - even 5 earthquakes (level 7 * 5 = 35
store units). Feel free to find it out yourself for each stat set and each spell! Enchant spell makes weapons much better, but it 
also forces weapon to have same alignment as caster has. I.e. darkie can't wield whitie-enchanted weapon, and vice versa. But if 
mage have dispel magic spell - he can dispel enchant of opposite side and reenchant weapon. It is truth for any weapon but staff. Foci
staff can't be dispelled at all.
  Block door can protect door from being open for 9 ticks. Though, it is still possible to bash blocked door or break it with 'break 
door' spell. Not each door can be blocked (usually all wilderness door like "bushes", "thorns" are non-blockable). It is also 
impossible to block bashed/broken door, but still possible to re-block (block door that was blocked before and bashed). It is
MUCH harder to break/bash blocked door if blocker stands near door/behind it.


    Battle messages

  In MUME you do not see exact damage which you inflict to your enemy in hand-to-hand battle, but battle messages will give important 
information about damage to anyone who can decrypt them. Example:
    A robber(1) strongly(2) pierces(3) your right arm(4) and tickles(5) it.
  (1) Mob name, appears as "someone" if opponent was sneaking/invisible, or if you has been blinded.
  (2) Literal indication of damage, can be "barely" (1-2hp)/"lightly" (3-5hp)/"" (6-8hp)/"strongly" (9-11hp)/"hard" (12-14hp)/
"very hard" (15-17hp)/"extremely hard" (over 18hp).
  (3) Opponent's weapon type, can be "slashes"/"pounds"/"cleaves"/"pierces"/"stabs"/"shoots" (accordant to same weapon skill), 
"smites" which means "hits with 2-handed weapon", "whips" - using whip of course (however, it's slashing skill thats needed for),
"strikes" - goes for mages with 2h staves, and "hits" - just hits with no weapon/unarmed for trolls.
  (4) Can be "head"/"body"/"arm"/"hand"/"leg"/"foot".
  (5) Shows relative damage: damage/hps left. Can be "tickle"/""/"shatter". Of course dependant on target's current hps. I.e. 30 
hp smite will be "shatter" if you hit a wolf, but just "tickle" for Old Man Willow; last hit ever on willow will be "shatter" though.


  How good you know skill - literal indication (updated 27.10.2025):
  1 - 15%: Awful
 16 - 30%: Bad
 31 - 45%: Poor
 46 - 60%: Average
 61 - 70%: Fair
 71 - 80%: Good
 81 - 90%: Very good
 91 -100%: Excellent
101%+    : Superb

  Your hit points while in battle - literal indication:
 -5 -  0%: Dying
  1 - 10%: Awful
 11 - 25%: Bad
 26 - 45%: Wounded
 46 - 70%: Hurt
 71 - 99%: Fine
100%: Healthy

  If you do limited reroll:
changing stat to 1 increases distance to reference stats to 14.25,
changing stat to 2 increases distance to reference stats to 33.9,
changing stat to 3 increases distance to reference stats to 56.55,
changing stat to 4 increases distance to reference stats to 80.85,
rounding down. Permissible variation - 0.025.

  Without leadership it's is possible to lead 2 (i.e. group of 3) without delay.
The more leadership skill you have - the more ppl you can lead without delay:
   0% leadership - group of 3
  25% leadership - group of 4
  50% leadership - group of 5
etc up to group of 7. However, it's possible to lead group of 8 with no delay - for clerics with superhigh WIS/WIL: they can prac 
leadership up to 125%. Note also that anyone can be head of group (i.e. anyone can "group"), but anyway one who really leads (i.e. 
one whom others follow) needs leadership skill - if he wanna lead group without delay.

  Your lockpicks are nothing more but your 'pick' skill boost. Plain (non-upgraded) set adds 25% to pick skill, each upgrade (they 
all same) adds 3% more.
Conclusions:
 1) 'Pick' skill is obligatory for all classes. Max (8x) upgraded picks give you 49% pick - and same does 4 pracs in 'pick' for 
thief/defwarrior, like 5-6 for caster/attack warrior.
 2) Don't care about many upgrades (they add too few anyways), but always have plain set - 25% pick worth 2-3 gold! You can always 
buy picks in the Tharbad thieves shop, or ask any dwarf to buy it inside BM; also picks load on certain mobs, like trapper near Tharbad.

  Each armour absorbs some incoming damage, but not more than certain amount of hps (exception - magic armour, which absorbs always 
same part of damage - in percents - non-dependant on how hard hit is). Each weapon does certain damage after certain delay. For example, 
engraved broadsword have damage 9, delay 90% - i.e. 10 dam/round; max-enchanted bastard sword (while wielded one-handed) - damage 13, 
delay 135% - 9.6 dam/round. Also engraved have -5 OB, but +10 PB compared to bastard. It seems that engraved is the best non-artifact 
weapon for slasher-warrior - but it is right for exping on no-absorb mobs only.
  Due to UP_TO (max hps absorbing by the armour) stat bastard sword is definitely better than all other non-artifact slashers. When 
you hit your metal-dressed victim with engraved, you hit him very often, but each hit inflicts like 1-2 damage, because armour absorbs 
all the damage. When you hit him with bastard, no armour except fine/shining can absorb so high damage, and thus your hits do damage.
Same goes for all other types of weapon: seek high dam/round weapon for exping, and just high-damage for pk.


### All next is age-dependant.

  Your hps=race_const+age_const+(race_const2+0.375*CON)*real_level, where race_const is base hps for this race (like 8 for elves, 11 
for men, 10 for bns, etc), race_const2 is level-dependant hp-modifier (like 3 for elves, 2.6 for men, 2.1 for bns...), age_const can
be taken from "help age" (Hit), real_level is your level if it is 25 or less, and 25+(your level-25)/10 if it is more that 25.

  Though, this amount of hps have only chars who didn't pracced anything, and also pure thieves. Mages have 0.75 of this amount, 
clerics have 0.85, warriors have 1.2. If you are not pure class, you will have something average (at example, mage with bob+cure 
ser+rem poison+bless will have 0.77, if he have also some parry/pick/etc - around 0.8). I'll name this amount "class_hps".

  If your char (any class) also pracced some endurance, it will have class_hps*(1+0.24*endu_know), where endu_know is your knowledge 
in endurance (visible in guilds)/100%. It will be pretty correct for warriors, but mages will gain extra hps when praccing endurance 
due to lowering mage level and increasing warrior (like 1 extra hp per prac - endurance is hard skill).

  Your mana=race_const+age_const+3.75*INT+3.5*WIS.
  Your moves=race_const+age_const+1.5*(CON+DEX).
  However, pure casters will have some extra 1-2 mana, and 1-2 less hps/moves; vise versa for pure warriors.

  Never use a weapon if you don't have enough strength to wield it (if you see message "You are too weak to use this weapon effectively").
If your strength is less than needed for this weapon, you will have 5 OB penalty on aggro and 3 OB/2 PB penalty on wimpy for each 1 
lacking STR - for slashing weapons, and also damage penalty - for crushers/two-handers. At example: if you are warrior, and have STR 17 
- use enchanted large warhammer, not heavy morningstar (min 18 STR). Star have higher damage, but if you are not strong enough, you will 
do even less damage wielding it than wielding hammer.

  Each 1 DEX gives you extra 2 natural db (which will exist even if you are naked). However, the more DEX do you have, the less db 
shield spell will give you (with same INT/WIS of course). And also your ob (directly) and db (indirectly - through carrying weight) 
depends on your STR.

  Race bonuses and rege:

           Hp    Hp+   Ma    Ma+   Mo    Mo+
-------------------------------------------------------
Man        --    --    --    --    --    --
Elf        -3   -1.1   --    +2    -5   -2.6
Half-Elf   -1   -0.6   --    +1    -5   -2.2
Dwarf      +2   +1.0   --    -1    +5   -0.3
Hobbit     --   +0.5   --    -3   -10   -2.2
-------------------------------------------------------
Orc (*)   +13   +1.3   --    --    +5   -3.2 
Troll      
Numenorean -2   -0.1   --    +1    --   +1.0
------------------------------------------------------- 
             Str   Int   Wis   Dex   Con   Wil   Per
-------------------------------------------------------
Hits         --    --    --    --    +1    --    --
Hitregen     --    --    --    --  +0.1    --    --
Mana         --    +3    +3    --    --    --    --
Manaregen    --  +0.4  +0.4    --    --  +0.5    --
Move         --    --    --  +1.3  +1.3    --    --
Moveregen    --    --    --  +0.2  +0.9    --    --
DB           --    --    --  +2.0    --    --    --
OB         +0.7    --    --    --    --    --    -- 
-------------------------------------------------------

===============================================================================
    II. Textual part.


    Making foci

  To create focus you must be at least 21 level and very good alignment person (even better than well-meaning). You must collect some
foci ingridients (see STAVES on secured part for info about staff parts), kill Old Man Willow and get blue crystal from his corpse 
(this component needed for all foci-type items). If you wanna make a staff, bring oak branch to the carpenter in Blue Mountains and 
let him make from it carved oak staff. Both components must be blessed; staff must be also enchanted (by owner only!). Then go to the 
Harlond, find Cirdan Shipwright and say him "sail west". Follow him to pier and wait until White Ship arrives (i.e. until midnight). 
Board it and sail to the Eressea. After you arrive, board ferry to Valinor (in same room in Eressea). All foci must be created in 
highest tower (from ferry some up, 12-15 rooms south-west and then up again).
  To create foci staff you must have in inventory carved staff and blue crystal,and "cast 'create focus' staff". To make pale blue 
stone needed topaz (loads on Mormaeg the Spider) and crystal. For sapphire ring you have to have one of rings of power (ruby/iron/
copper/jewelled/banded) and dip it into one of magic pools in Valinor before creating focus. Sun pool will add 5 OB, moon - 5 DB,
star - +10 attack spell and -10 spellsave. However, you may dip ring in the one pool only. You must dip ring in proper time: i.e. 
in sun pool - dyring sunrise, etc. Moon pool located on Eressea (Tower), other two in Valinor (i.e. after ferry). Also make sure you 
are trying to dip RIGHT ring, not just some ardaring. Use keywords 'ironring', 'rubyring', etc.

  To create crystal phial dip adamant into one of pools.
Moon pool: It can be used to shine the light of Elbereth and drain mana from evil.
*bn lost 25 mana

Sun pool: It can be used to shine the light of Elbereth and weaken evil.
Reduces enemys OB for short duration (10sec).
*troll lost 20% ob
*bn lost 37% ob and 20% pb

Star pool: It can be used to shine the light of Elbereth and give blessings.
Bless phial. If casted on self it recharges by time bless drops. When used as group-bless, then recharge time is longer.

  After that you can take sail back to the mortal land, and embed things into your staff (if you did make it). Just go into proper 
shop (where you can buy/sell embedding thing) and type, at example, "embed opal staff". It costs some money. You can embed max 3 
things and all they must be different. In focus staff can be max 2 major gems.

    Great Eagles
 
  With foci you can use 'call eagle' to travel far distances. Locations are:
Bree, Carrock, Dol Guldur, Dunland, Eregion, Fangorn, Fornost, Greenway, Isengard, Lorien, Moria, Ost-in-Edhil, Rivendell, Rohan, 
Shire, Tharbad, Weathertop, the Grey Havens, the Last Bridge, the Old Forest, the Tower Hills.


    Lorien citizenship
  
  Give enough evil items to Ecthelion, or Celeborn, and eventually Ecthelion will say “I will <blah blah> Celeborn about this” something 
like that. Then go to Celeborn and say citizen. Up to L24 xp per item is level dependent as described belowe. Total amount needed for 
citizenship is race and level dependent. Total xp needed for citizenship is roughly 35k. 
Anti-good items can be given to Erestor for just xp + chance of miruvor.

List of items that give xp:
*Black many-tailed whip         7500 + chance of miruvor
*Charred staff                  7500 + chance of miruvor
*Great black scimitar           7500 + chance of miruvor
*Huge black mace                7500 + chance of miruvor
*Huge flaming sword             7500 + chance of miruvor
*Morgul blade                   7500 + chance of miruvor
*Crude orkish horn              6250 + chance of miruvor
*Deep black orb                 5625 + chance of miruvor
*Crown of bones                 5000 + chance of miruvor
*Ashen blade                    4375 + chance of miruvor
*Black amulet                   4375 + chance of miruvor
*Dark curved sword              4375 + chance of miruvor
*Star charm                     4375 + chance of miruvor
*Old length of iron chain	4250 + chance of miruvor
*Darkened orkish axe 		3750 + chance of miruvor
*Defiled dwarven shield         3750 + chance of miruvor
*Pitch-black robe               3750 + chance of miruvor
*Smoky obsidian amulet          3750 + chance of miruvor
*Tarnished copper wristband     3750 + chance of miruvor
*Wightblade			3750 + chance of miruvor
*Twisted crown                  3375 + chance of miruvor
*Black hooded cloak             3125 + chance of miruvor
*Sacrificial knife 		2500 + chance of miruvor
*Fell blade                     1875 + chance of miruvor
*Flute of bone                  1875 + chance of miruvor (works only for Erestor)
*Dark broadsword 		1250
*Mottled cloak 			1000 (1250xp at Erestor)
*Blood-encrusted helm 		 375
*Blood-encrusted breastplate 	 375
*Blackened shield 		 375
*Dark shield 			 375
*Barbed fang  			 375
*Long, wicked knife 		 375
*Black metal shield 		 250
*Spiked metal helmet 		 250
*Red-skull shield 		 250
*Black waraxe 			 250
*Orkish shortbow 		 250
*Nasty orkish fang 		 250

    Hide

  Hide is very powerful skill. If you have max (superb) hide, and hide yourself in proper area - it can take 10-15 rounds of search 
tho for solo enemy without awareness/search pracced. However, spamming hugegroup or maxaware whitie thief with 3 pracs (40%+) in 
search will reveal you pretty quick. Most important is find a good area to hide. Best is forest, hills/mountains are good too. 
You can not hide while someone sees you (unless you are grouped with him), but it does not mean that you can't hide with someone in
room! Sneak on - and you will have a good chance to hide under someone's feets! You can not do any "active" acts while hidden - 
otherwise you will be instantly revealed. Only things that you can do is: "score", "stats" and "inf". Even checking your eq, changing 
linkdrop, "look", "examine", and such non-active command as "who" will reveal you. If you have wounds, bleeding will not reveal you, 
but all in the room will see message "Someone bleeds from open wounds." Stealing will not reveal you too, but it's much easier to 
find you when you are attempting to steal. If you lost link while hidden, reconnecting will not reveal you.
  

    Protection from thieves

  To protect yourself from playerstealers you must know how thieves do their work. Thief with pracced 'steal' skill can see your 
inventory. The larger is item - the harder to steal it. I.e. it's very easy to steal dagger, some harder to steal piece of armour
and very hard to steal large container. Almost same hard is stealing money. Completely impossible to steal money from moneybag and
items from container (even if it's not closed)/from equipment. Thief can steal even if he is not sneaking (but it works better if 
sneaking though); success is dependant on zone too (its easier to steal in forest than in city) and on ratio thief level/victim level.


    Artifacts

  Artifacts are very good and rare items. Main difference between artifacts and other items is that only one person can own each type 
of artifact. I.e. great warsword is very hard to get, but as it is not artifact - there can be any amount of players who can own it 
at the same time. Otherwise, all glow weapons, most legendary darkie weapons, black buckler and some more items are artifacts and will 
not repop while someone already have them.
  All artifacts will decay in the hands of their owner after some random time (usualy 3 or 7 rl days), and will reappear in the load 
spot again (with very low probability though).


    The power of the pipe 

  The pipeweed found all over Shire can be used for something other than quick money. First get a pipe (loads smugglers hideout some 
e s of Waymeet) and fill it with pipeweed (also loads smugglers, get key from 'experienced smuggler', of course loads pipeweed fields 
as well). If you are rich and lazy, you can buy all stuff either in Shire or BM. Hold pipe, rest and 'smoke pipe' (it is very important 
to rest while smoking - otherwise it would not work). You will get a message something like "You feel oddly charged", or "You feel focused". 
This will give you an instant mana boost (6-30 mana is typical), but your manaregen will be slower for like 20 secs rl. The only drawbacks
are you have to wait a few ticks before you can use again, and that on rare occasions you may lose mana instead of gaining. One smoke=one 
pipeweed, and wooden pipe holds max 99 pipeweed. Clay pipe can contain just 14 pipeweed, but it also weights less.
  Pipe also can be used to smoke mauve... Well, not to gain some extra help in fight, but to differ your rest a little. Try it yourself 
and you get the point!


  Your alignment - literal indication:
You are totally corrupted by the Evilness of Morgoth! - Max evil
You are evil, you could be a decent follower of Sauron. - Almost max evil
You find a form of beauty in other's pains. - Very evil
You are a balanced individual with little concern for good or evil. - Corrupt/Decadent (Evil)
You are a well-meaning person, always glad to help your friends. - Undecided/Thoughful/Well-disposed (Neutral/Good)
You are firm believer in the values of Right and Wrong. - Very good
You must have been sent on Arda to free it from the sorrows that weigh upon it. - Max good

  When someone is fighting several enemies at the same time, his parrying bonus is splitting (dodging bonus is not though). This called 
"parrysplitting", and it depends on target's level and total amount of levels hitting the target.

  If you want to type a long message (narrate/tell) in pk area, start search thorough first - it is long enough to type and not been 
stabbed while typing.

  Always have 1-2 gold coins in your wallet (not in the moneybag). You can lose link, but renting in the open place is much expensive 
than in the inn. If you have not enough money for "linklessrenting", you will lose ALL your equipment (including money in moneybag).

  Never enter into town where you are not citizen with unsheathed weapon (you can also simply "remove" it and keep in your inventory), 
never cast any spells inside. If you did this, follow any guard that orders you to do it (one exception - Tharbad) as quickly you can. 
You will be put in jail for a short time, but you will be alive. Unfortunately this rule applies to all Shire area (from Mishel Delving 
zone to some rooms east from Brandywine bridge).

  You can enter Tharbad (via gates, or inside coach) with unsheathed weapon and can cast inside even if you're not citizen. So don't 
buy citizenship (it costs 100 gold for all good-aligned players under lev 15, and even more on higher levels). But if you have attacked 
Tbad citizen by chance and guard orders you to follow him, DON'T DO THAT! It is death trap - you will be instantly slain in jail. Narrate 
for any player-citizen opens Tbad gates, bash gates down, narrate about transfer, but don't follow guards. By the way, guards will forget 
abour your crime after 1 rl month or after your mobdeath.

  Different races have different race bonuses/maluses. More info under "Subraces". Hobbits are best sneakers on Arda, and have even more 
bonuses in sneak when barefoot. Elves are eff vs snow (can walk without losing extra moves on any snow - even on Redhorn), sneak well too 
(but not as well as hobbits), can ride without saddles and immune to diseases. Dwarves have +5 OB bonus when unmounted and with 1H axes. 
Trolls are eff vs hobbits (do 25% more damage), naturally see invisible, and completely unaffected by poisons (but they can't cast any 
spell and have sundeath, don't forget). Orks are eff vs fire/poison, ineff vs light, and ineff vs spell under sun. Both trolls and orcs 
can see in darkness. Black Numenoreans and ineff vs lightning bolt spell. There is also info about eff/ineff vs different terrains in 
"help terrain".

  There are some mobs in MUME who can track and will chase you (if they are aggressive to you). Some advices will help you to get rid 
of them:
  1) run to nearby building with door and close self inside, but beware! some clever mobs (usually humanoid) can open door and even 
close it behind them!
  2) go through water - it's impossible to track on water (but possible to track on ice!)
  3) invis yourself (of course it will not work if mob can see invisible)
  4) run far away - usually mobs stop tracking when victim is farther than certain distance from them. Distance is different for 
different mobs - from few rooms for hill giant to whole zones for patrols in Moria.

  Roots can trap you and prevent you from leaving room, even if you are riding. If you are low level (<10) and can't just kill them, 
there are some tricks that will help you survive:
  Roots have no eyes, so nuke/hit and return - and it will not remember or attack you again.
  Luckily there are few rooms with roots in MUME. And the last advice: don't attack roots in Old Forest while trees are alive - otherwise 
all trees will attack you and you will die pretty quick. Also massive roots assist regular roots, so kill massive first.

  In you are lost in the Old Forest or in hills near it - "tell bombadil help" and Tom Bombadil will come and lead you out. If you are
trapped by roots in Old Forest, Tom will free you from roots also.

  Some mobs on Arda placed behind closed (thugs near GH, at example) or even locked (Zaugurz uruk in NOC) doors. Before entering similar 
rooms always make aliases for open/pick/bash <doorname> (but don't forget - you can't pick while fighting!) - otherwise repop can catch 
you inside, fresh mobs will arrive, door(s) will auto close/lock, and you will have good chance to eat mobdeath. Other good method of 
whacking mobs behind doors is doing it just after repop of this zone.

  No matter what spell mode you on when you cast stored spell - it will be same speed anyway. So if you are gonna cast any stored spell 
might as well make it normal for less mana and more damage.

  Some closed/locked doors on Arda can't be picked/bashed/breaked with magic. That doesn't meant that you can not get inside at all. Some 
on them just need special key which loads on some mob, usually not far from door. Some doors need special mob to open it. At example, all
city gates can be opened by gateguards (if one with key wasn't killed), just "say open" from inside or "call" from outside. Same goes for 
legendhomes with doorwardens (in you are friend of house owner) and jaildoor in NOC. Secret door in NOC area that leads to Mithnaur the Dragon
can be opened by Eoghha if you will give him 20 gold.

  About fleeing. If you flee with swim/climb turned off, you will never pass exit where swim/climb needed. Examples: if you are in water, 
fighting near beach, swim off and flee - and either you will die or flee outta water; if you are fighting in the Necro area on Ledge, 
climb off and flee - and you will never flee down. However, nothing will save trolls from fleeing into sun except mood berserk. Also
you cant never flee into deathtrap.

  Mobs are not affected by his eq. I.e. bn sage hits with dented plain dagger same hard as with brand new black runed dagger.

  There are 6 Oak Trees on Arda (which load oak branches) - 2 near NOC, 1 in the circle of stones in NOC area, 1 in Eregion, near Tall 
Orc and 1 in Dunland (near foresters), 1 in ABR and 1 in Emyn. But at the one time can be popped only 2 of them. Branches decay in few 
hours rl after you get them from tree, so watch out for time.

  Spirit-type undeads are ineff vs wood - so it's much better to pierce/backstab them using starp thorn (to get it butcher some bush
mob located in brushes on road to Rivendell). If it is maxenchanted, even Wight Captain will die in 2 stabs from legend thief.

  Best thief guilds are in the city of Tharbad, but it is evil city, and it's guards don't protect whitie players from Black Numenoreans. 
GH/Bree/Fornost/Rivendell guilds are very poor. But there is one more thief guild in Arda: in the hidden place in Old Fornost. On middle 
levels it would be very good to prac here. To enter it you need to go to the Olly Tavern in Fornost, and give him 2*(your level) silver 
(celeb) coins - he will tell you password for Black Dagger Guild. Then from w gates of Fnost go n 4w open hiddenrock d, call - and
say password after guildmaster's request. You can also get cleric with "break door" spell to get in (door is nobash).

  Darkies have no justice, their mobs do not hunt players who kills same race mobs, it is impossible to lose NOC/Warrens citizenship, but 
if orc player hits Great Goblin or GM he will get wanted. Killing GG resets wanted status.

  Dark Tower, Last Bridge Fortress, ABR camp, Hidden Camp, Vale Tower, Warrens Tower, camp s CA, Lorien Tower and Rohir Tower popped darkie 
or whitie. Zaugurz can pop towers but not all of them.
There are rules of this repop:
1) By default (after MUME reboot) all towers but Rohir pops darkie
2) If there is at least one alive darkie mob (even shadow) left - it pops darkie (same goes for whitie mobs - whitie repop)
3) If there are no mobs left and there are players of both sides inside - it pops same as previous time
4) If there are no mobs left and no darkie (whitie) players inside, but at least one whitie (darkie) in - it pops whitie (darkie)
5) If there are no mobs left and no players inside - it pops neutral


  If you want to use scroll - "recite" it; if you want to use fragile parchment - wear it instead of shield or instead of weapon.

  If you suffer from evil wound inflicted by Morgul blade - as quickly as you can run Rivendell to Elrond or in Lorien to Galadriel, they 
will heal you. But they can not cure more than one person in like 20-30 mins... And also, if you approach Elrond on low hps - he can give 
you infusion which will restore you to full hps.

  To use the palantir, drop it on the ground and type: 'l palantir <dir>', 'l creature <name>'. Most use of it is seek for darkies, though 
you must know names of these who are online atm. Don't you palantir too much (like more than 10 attempts) or you can get 'bane of Sauron'
(-5 wil temporary) or even die!

  You can not wear iron ring while wearing metal armour; though it's finechain compatible.

  You can't flee into instant dt (i.e. room with flag DEATH), though you can flee into room which inflicts huge damage (like in Unqa zone)
or into room where mudlle instakills you seconds later (so-called timed dts).

  Balrog's whip allows wielder to entangle ppl, which works like an instant short bash (very short even). You can spam "entangle <enemy>" 
tho and it works well especially on low defence enemies. Just one drawback is that if you use it on bashed person, it will cancel his bashed 
status. Balrog also uses whip to throw ppl out of room, but I don't know if there is appropriate command players can use for that.

  About huge shovel. It can only be used by trolls, loads on Khuzur. It can dig 50 rooms, never dig up and only dig down once to start the
tunnel each dig takes approx 15 mps and it will decay if nobody is in the tunnel at the next tick. Anyone voided in the tunnels when they 
collapse is treated as if they entered a dt.


  Banded rings are cursed with special curse (remove curse spell doesn't help). When you wear it, you can't remove it for some time (can be 
from some minutes to several hours). While ring 'affects' you, it can produce false visions of three types: '*a Man* begins strange incantations', 
scry and portal, and also prevents you from sleeping. After 'black aura fades for a while' message you can sleep or remove ring again. 

  Any darkie who drags puke-corpse to orkish loremaster gets crude orkish horn (this is VERY rare, may crumle right when ye get it). May have 
many horns at same time (using them increases ob/casts fear). To use: 'blow horn'.

  Since the change with random delayed moods (change mood wimpy, change mood aggresive, etc) some thief skills are acting weird. This happens
because backstab always sets you aggressive and escape sets you wimpy for their duration.  Before after backstab was over, you went back to 
preset mood, Now it can take a while, forcing you to fight at aggressive for some time. This can get you killed if you are not careful. Escape 
does the same thing but doesn't affect it as much.
-------------------------------------------------------------------------------
```
