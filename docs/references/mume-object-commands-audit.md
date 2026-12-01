# MUME help audit: commands that act on objects (for the Indemma client)

Source: the `keep/mume-help/` archive beside the repo on the arch machine (997 files, read-only). Abbreviations come from `command_list.txt` ("The part of a command's name within parentheses can be left out"), e.g. `g(et)`. A command with no abbreviation shown there is written without parentheses. "World?" = W if it changes the world or the character (a client must not send it without the player's click), R if it only reads. File names in the last column are the help files read.

Notes on sources: `sacrifice`, `junk`, `turn`, `lift`, `press`, `sit on` have no help file and are not in the command list. Several files are empty (0 bytes): `label`, `keep`, `unkeep`, `milk`, `edit`, `blow`, `watch`, `cut`, `chop`, `tools`. Several names are aliases that just print another topic: `take`=`get`; `close/lock/unlock/doors/latches`=`open`; `quaff/taste/sip/potions`=`eat`; `torch/lantern/snuff`=`light`; `cup/skin/waterskin`=`container` (so `skin` is NOT a butchering verb in the help; it only prints the container text); `tie`=`rope`; `drag_corpse`=`drag`; `sleep/rest/stand/wake`: `rest`/`stand`/`wake`/`sit` print the shared position text, `sleep` has its own.

## 1. Table of commands that act on objects

| # | Command (shortest form) | Syntax from the help | What it does | Applies to | Restrictions stated in the help | World? | Help file |
|---|---|---|---|---|---|---|---|
| 1 | `g(et)`, `tak(e)` | `get apple`; `get all.apple`; `get all`; `get all all`; `get bread sack`; `get all.bread sack`; `get sword all.sack`; `get all corpse`; `get all 2.corpse`; `get all all.corpse`; `get 2 copper` | Picks things up from the ground or out of containers; loots corpses; money as `<amount> <unit>` | any loose item, contents of containers, corpses, money, keys on a keyring (`get ironkey keyring`), a tied rope, torches from a campfire (`get torch fire`), a fishing net (`get net`) | burden raises movement cost; `take off <x>` is an alias for `remove` | W | get.txt, take.txt, loot.txt, keyrings.txt, rope.txt, light.txt, fishing.txt |
| 2 | `dro(p)` | `drop bottle`; `drop all`; `drop all.sack`; `drop 2 silver`; `drop <someone>` / `drop everyone` (stop followers) | Puts a carried item on the ground | carried items, money; also followers | `put down <x>` is an alias for drop | W | drop.txt, put.txt |
| 3 | `p(ut)` | `put the dagger in the bag`; `put all in bag`; `put all.bread bag`; `put sword room.sack`; `put 3 gold sack`; `put 2.sword inv.sack` ("in" is optional) | Puts objects into a container | containers (sack, bag, quiver via keywords, keyring, moneybag), money | `put on` = `wear`; `put down` = `drop`; first argument can only be in inventory, the container may be worn, carried or in the room | W | put.txt, specifying_objects.txt, keyrings.txt, moneybag.txt |
| 4 | `giv(e)` | `give bread beggar`; `give 47 copper to bilbo`; `give note pigeon` | Hands an object or money to another character | any carried item, money; NPCs, players, pigeon, innkeeper (repay debt) | Instant command; "does not improve alignment" | W | give.txt, pigeon.txt, offer.txt |
| 5 | `o(pen)` | `open stone`; `open gate south`; `open exit n`; `open chest`; `open 2.chest`; `open mound` | Opens a door, gate, hatch or container | doors / exits (by exact name or `exit <dir>`), containers, burial mounds | needs a key to lock/unlock only; hidden exits must be addressed by exact name; "Other exits can be addressed as simply `exit`" | W | open.txt, doors.txt, bury.txt |
| 6 | `cl(ose)` | `close <door/container>` (same forms as open) | Closes a door or container | same as open | same as open | W | close.txt |
| 7 | `loc(k)` | `lock <door/container>` | Locks a door or container | doors, containers | "if you have an appropriate key"; keys may sit on a keyring that is held or worn | W | lock.txt, keyrings.txt |
| 8 | `un(lock)` | `unlock <door/container>` | Unlocks; also "Latches can be unlatched using the unlock command" | doors, containers, latches | needs the appropriate key | W | unlock.txt, latches.txt |
| 9 | `pi(ck)` | `pick door north`; `pick oakdoor`; `pick hiddensafe`; also `pick apple` | Picks a lock; also plucks fruit/plants | locked doors/containers; fruit and other plants | Thief skill, Delayed command; "Not all locks can be picked"; picking an unlocked lock may lock it; lockpicks (in inventory, equipment or on a worn keyring) improve chances | W | pick.txt, lockpicks.txt |
| 10 | `kn(ock)` | `knock <doorname> [<direction>]` | Knocks on a door | doors, hatches, trapdoors "etc." | direction optional if the door name is unique in the room | W (visible to others) | knock.txt |
| 11 | `l(ook)` | `look`; `look at nazgul`; `look in bag`; `look south`; `look 2.map`; `look in 2.corpse`; `look inv.2.sword`; `look around` | Studies room, objects, characters, containers | everything; `look in` for containers | `look <container>` shows the description, not the contents; `look in` gives the concise (grouped) list; `look around` searches surrounding rooms for light/smoke; `look up` on a climb exit tells how hard the climb is; `look board`, `look in crossbow` ("It is loaded with a bolt.") | R | look.txt, climb.txt, unload.txt, boards.txt |
| 12 | `exa(mine)` | `examine <thing>`; `exa pouch` | Extra details; for containers lists every object separately (not grouped) | room, objects, characters, containers, corpses | none stated; on characters may show their equipment | R | examine.txt, loot.txt |
| 13 | `rea(d)` | `read 25` (board message number); `read note`; `read next`; `read last`; `read thread <n>` | Reads board messages, books, notes | bulletin boards, books, notes, mail | "you might have to hold it in your hands" (books/notes) | R (marks message seen) | read.txt, boards.txt, write.txt |
| 14 | `vi(ew)` | `view` in place of `read` | Sends the output of boards, mails, books and maps to the viewer | boards, mail, books, maps | none | R | view.txt |
| 15 | `wea(r)` | `wear all`; `wear belt`; `wear baldric back`; positions: about anywhere asbelt belt feet hands held neck wield across arms back body finger head legs shield wrists | Puts on clothes/armour/other wearables | armour, clothes, belts, lanterns on belt (`wear lantern belt`), keyrings (wrist/belt) | with an explicit position only one object; ill-fitting or worn-out gear can be mended or resized in a shop; `put on` = `wear` | W | wear.txt |
| 16 | `rem(ove)` | `remove dagger`; `remove all.leather`; `remove black finger`; `remove from feet`; `remove all.pouch belt`; `take off <x>` | Takes off worn/wielded/held equipment | equipment; also deletes your own board message (`remove 1046`) | board: only your own messages (unless Ainur) | W | remove.txt, take.txt |
| 17 | `wi(eld)` | `wield sword`; `wield 2.mace`; `wield claymore 2` (two-handed mode); `wield 1` | Wields a weapon (1- or 2-handed) | weapons, staves (`wield staff 2`), mining tools, picks | "Be careful about wielding weapons in a town if you are not a citizen!" (guards, JUSTICE) | W | wield.txt, staff.txt, mine.txt |
| 18 | `hol(d)` | `hold lantern`; `hold rope`; `hold whetstone`; `hold rod`; `hold die`; `hold pan` | Holds an item (tries shield slot, then wield slot) | torches, lanterns, staves, rope, whetstone, fishing rod/net, dice, pan, pen, notes, pipe, instruments | uses a free hand slot; "Hold" the spell `cast 'hold'` is unrelated | W | hold.txt, objects.txt, rope.txt, whetstone.txt, fishing.txt, dice.txt, cook.txt, write.txt, pipe.txt, instruments.txt |
| 19 | `dra(w)` | `draw sheath`; `draw harness`; `draw <bow>`; `draw <weapon>` | Draws a weapon from a sheath/harness/baldric/scabbard (or a bow worn on the back) | weapons in sheaths, bows | must wear a sheath for the sheath form; auto-sheathes the wielded weapon if a sheath is free | W | draw.txt, sheaths.txt |
| 20 | `she(athe)` | `sheathe harness` | Puts the wielded weapon into a sheath | wielded weapons | needs a sheath; weapon-type names: scabbard, harness (clubs/hammers/axes), baldric (spears/swords), certain boots (knives) | W | sheathe.txt, wield.txt |
| 21 | `eat` | `eat loaf` | Eats food | food | Instant command; "Most food will decompose" | W | eat.txt, food.txt |
| 22 | `ta(ste)` | `taste mushroom` | Tastes (instant, partial consume) | food | Instant command | W (consumes) | taste.txt, eat.txt |
| 23 | `dr(ink)`, `qua(ff)` | `drink cup`; `drink potion`; `quaff` is an alias | Drinks from a drink container, a potion, or from a water source in the room | drink containers, potions, fountains/wells (client data) | Instant; "You can always drink a potion, even if you are otherwise not thirsty"; alcohol makes you drunk | W | drink.txt, eat.txt, potions.txt |
| 24 | `sip` | `sip skin` | Small drink (no abbreviation shown) | drink containers | Instant | W | eat.txt |
| 25 | `fi(ll)` | `fill lantern` | Fills a lantern with oil from a dark coloured flask or other source | lanterns | "If you want to fill a water skin, use the pour command" | W | fill.txt, lantern.txt |
| 26 | `po(ur)` | `pour <source> <destination>`; `pour <source> out`; `pour water cup`; `pour fountain skin` | Transfers a liquid; `out` empties the source | drink containers, water sources (fountain), skins | "works if there is a water source in the room"; "If you want to fill a lantern with oil, use the fill command" | W | pour.txt, container.txt |
| 27 | `emp(ty)` | `empty sack`; `empty barrel`; `empty quiver`; `empty skin` | Empties a container (item containers dump contents on the ground) | sacks, barrels, quivers, liquid containers | none stated | W | empty.txt, container.txt |
| 28 | `lig(ht)` | `light lantern` | Lights a light source (also one on the ground) | torches, lanterns | "turn on and off a light source on the ground"; a lantern can be held or worn on the belt; refill when out of oil; held/worn lights relight on login after renting | W | light.txt |
| 29 | `snuf(f)` | `snuff lantern` | Puts a light out | lit light sources | same file as light | W | snuff.txt, light.txt |
| 30 | `cov(er)`, `dim` (synonym) | `cover ruby` | Temporarily blocks light of a light source | light sources | requires an argument (name of the light); not a toggle | W | cover.txt |
| 31 | `unc(over)` | `uncover ruby` | Reverses cover | light sources | requires an argument | W | uncover.txt |
| 32 | `pul(l)` | `pull lever` | Tries to pull a thing | "things you can try to push and pull" in "some places" (levers); the help names no others | none stated | W | pull.txt |
| 33 | `pus(h)` | `push stone` | Tries to push a thing | same as pull ("stone" in the example) | none stated | W | push.txt |
| 34 | `us(e)` | `use <object>`; `use <object> <target>`; `use flute`; `use net`; `use whetstone`; `use <focus> <target>` | General activation of a held (or ground) item | instruments, fishing net, whetstone, focus items, other usable items | "In general, objects that you can use must be held before usage"; some instruments work on the ground | W | use.txt, instruments.txt, fishing.txt, whetstone.txt, dip.txt |
| 35 | `whet` | `whet` | Sharpens a wielded weapon with a whetstone | weapons | whetstone worn on belt or held; weapon wielded; costs movement points | W | whetstone.txt |
| 36 | `sea(rch)` | `search <dir>`; `search`; `search <effort>`; `search board <text>` | Finds hidden exits, hidden objects, hidden people, board posts | room, exits, boards | Thief skill, Delayed; exits need at least one practice session; efforts: quickly fast normally carefully thoroughly | W (finds, tells group) | search.txt |
| 37 | `rev(eal)` | `reveal <object>`; `reveal <character>`; `reveal all`; `reveal <effort>` | Retrieves an object you know is hidden, no skill check | hidden objects/characters | "You must know what to look for" | W | reveal.txt |
| 38 | `h(ide)` | `hide <effort>`; `hide <object>` | Hides yourself, or an object in the room | objects (some cannot be hidden) | Thief skill; hidden objects do not survive reboots | W | hide.txt |
| 39 | `cast 'break door'` | `cast 'break door' <door name>` | Breaks a door for several hours | doors | Cleric level 17, 50 mana, standing | W | break_door.txt |
| 40 | `cast 'block door'` | `cast 'block door' <door name>` | Blocks a door for hours; countered by beating or break door | doors | Magic User level 9, 30 mana | W | block_door.txt |
| 41 | `cli(mb)` | `climb [<direction>\|on\|off\|safe\|always]`; `climb up` | Toggles climbing mode; confirms a hard climb | climb exits, cliffs; ropes help | Ranger skill, toggle, movement command; unsafe climb must be confirmed with `climb <dir>` | W | climb.txt, rope.txt |
| 42 | `tie` | `hold rope`, then `tie rope [<direction>]` | Ties a rope from a cliff top | rope | rope must be held; pick it up again with `get` (not recoverable from below) | W | tie.txt, rope.txt |
| 43 | `en(ter)` | `enter`; `enter oakdoor`; `enter door east`; `enter coach`; `enter 3.coach`; `enter portal` | Enters an indoors room, door, coach, portal | doors, coaches, portals | Instant command; outdoors plain `enter` tries a nearby indoors room | W | enter.txt, coaches.txt, portal.txt |
| 44 | `leav(e)` | `leave`; `leave <direction>` | Uses the nearest exit to the outside; leaves a ferry or coach | rooms, ferries, coaches | Instant command | W | leave.txt, coaches.txt, ferry.txt |
| 45 | `boa(rd)` | `board` | Starts a ferry trip | ferries | "use the board command"; some ferries need passage fee; `board` also exists as the bulletin board command (see boards: "For help on the board command, see help ferry") | W | ferry.txt, boards.txt |
| 46 | `sit`, `r(est)`, `sl(eep)`, `st(and)`, `wa(ke)` | `rest`; `sleep`; `wake`; `stand`; `sit` | Changes position; no object argument in the help | self; benefit from benches, beds, straw pallets, comfortable bed, campfire | "Resting on benches, beds, straw pallets, and other such provide a minor boost to regeneration"; sleeping next to a campfire or a comfortable bed: minor boost; the help gives NO `sit on <furniture>` syntax | W | sit.txt, rest.txt, sleep.txt, stand.txt, wake.txt, comfortable.txt, campfire.txt |
| 47 | `ri(de)` | `ride horse`; `ride`; `ride behind gandalf` | Mounts a rideable mobile | mounts | skill; "Only certain mobiles may be ridden"; the one who rides first controls the horse; some areas forbid riding; very short people on large animals have trouble | W | ride.txt, mounts.txt |
| 48 | `le(ad)` | `lead horse`; `lead` | Leads a mount (dismounts if riding) | mounts | cannot lead a mount someone else leads/rides | W | lead.txt |
| 49 | `dism(ount)` | `dismount` | Gets down and leaves the mount behind | mounts | Instant command | W | dismount.txt |
| 50 | `ab(andon)` | `abandon` | Makes a led mount stop following | mounts | Instant command; others cannot lead it away | W | abandon.txt |
| 51 | `sad(dle)` | `saddle mount` | Saddles a mount | mounts | you need a saddle (buy one); not for the Elves' benefit | W | saddle.txt |
| 52 | `uns(addle)` | `unsaddle mount`; `unsaddle mount all`; `unsaddle horse all.sword` | Removes the saddle; makes the mount drop carried things | mounts | none stated | W | unsaddle.txt, saddle.txt |
| 53 | `ren(t)`, `trade` | `rent <pet>` (at stables); `trade ticket` | Rents a mount at a stable and gets it back with the ticket | mounts/pets | must lead or ride it; in a stable | W | stables.txt, rent.txt |
| 54 | `but(cher)` | `butcher corpse`; `butcher pig`; `butcher deer-corpse`; `butcher 2.corpse` | Produces food/hides from an animal corpse | corpses | Delayed command; need a butchering tool (knife) wielded or worn on belt; a butchered or scalped corpse is identifiable; Orcs/Trolls can make "food" from player corpses | W | butcher.txt, loot.txt |
| 55 | `sca(lp)` | `scalp corpse` | Scalps a corpse (evil races) | corpses of higher-level players | Delayed; evil races; needs an appropriate tool | W | scalp.txt |
| 56 | `bury` | `bury corpse`; then `open mound` | Builds a mound over a corpse | corpses, mounds | Delayed command; mound disappears over time; searching may yield remains of possessions | W | bury.txt |
| 57 | `bur(n)` | `burn corpse`; `burn 2.corpse`; `burn all.corpse` | Burns corpses; destroys them and their equipment | corpses | Delayed; room lit and warm during the fire; seen from adjacent rooms | W (destructive) | burn.txt, pyre.txt |
| 58 | `drag` | `drag corpse`; `drag 2.corpse`; `drag` (stop) | Toggles dragging a corpse (or some objects) along when you move | corpses, "some objects" | Toggle command; costs more movement points; moving again too soon stops the drag | W | drag.txt, drag_corpse.txt |
| 59 | `ha(ng)` | `hang corpse`; `cut corpse`; `cut down corpse` | Hangs a humanoid corpse in a tree | humanoid corpses | Delayed; only in a forest; `cut` has no help file of its own (empty) | W | hang.txt |
| 60 | `dec(apitate)` | `decapitate 2.corpse` | Puts a corpse's head on a pole in the ground | humanoid corpses | Delayed; Bears, Black Numenoreans, Orcs, Trolls; weaker races need a knife | W | decapitate.txt |
| 61 | `drai(n)` | `drain corpse` | Fills a skin or any drink container with blood | corpses + drink containers | Delayed; Orcs and Trolls | W | drain.txt |
| 62 | `ban(dage)` | `bandage <victim>`; `bandage` (self) | First aid on wounds | characters (not objects) | Ranger skill, Delayed; can damage the victim if unskilled; no bandage item named in the help | W | bandage.txt |
| 63 | `rec(ite)` | `recite <scroll> [<target>]`; `recite black-scroll trix` | Reads a magical scroll, with optional target | scrolls; target object, character or self | Delayed command | W | recite.txt, scrolls.txt |
| 64 | `coo(k)` | `cook meat`; `boil casserole` | Cooks raw meat with a pan, or a casserole recipe | raw meat, pan, casserole | hold a pan, meat in inventory, a fire or fireplace in the room; salt cures; humanoid meat does not cook well | W | cook.txt |
| 65 | `cam(p)` | `camp`; `get torch fire` | Makes a campfire; crude torch from a lit campfire | campfire | seen from far away; cooking needs a held pan | W | camp.txt, campfire.txt |
| 66 | `fish` | `hold rod` then `fish`; `use net` then `get net` | Fishes | fishing pole, fishing net | pole or net must be held; at rivers/lakes | W | fishing.txt |
| 67 | `min(e)` | `wield pick`; `mine` | Digs for ore | mining tool (pick, mattock) wielded | certain races better | W | mine.txt |
| 68 | `smo(ke)` | `smoke` (pipe held, pipe-weed put in) | Smokes a pipe | pipes | hold the pipe; put pipe-weed into it first (`put`) | W | smoke.txt, pipe.txt |
| 69 | `thro(w)` | `hold die`; `throw die`; "Throwing other objects works similar to dropping them." | Rolls dice / throws | dice, other objects | die must be held | W | throw.txt, dice.txt |
| 70 | `loa(d)` / `unloa(d)` | `load 2.crossbow`; `load`; `unload` | Loads a bolt into / recovers it from a crossbow | crossbows | crossbow wielded for the bare form | W | load.txt, unload.txt |
| 71 | `sh(oot)` / `reco(ver)` | `shoot`; `shoot <victim>`; `recover`; `recover all` | Fires a missile weapon; gathers missiles | bows, crossbows, slings; quiver, bolt case, slingstone pouch | recover needs a worn quiver/bolt case/pouch | W | shoot.txt, recover.txt |
| 72 | `poi(son)` | `poison [<weapon>]` (envenom) | Coats a weapon with poison | weapons, arrows | Thief skill; hold a vial in one hand, wield the weapon in the other | W | envenom.txt |
| 73 | `mi(x)` | `mix`; `mix venom` | Mixes the contents of a herbal kit | herbal kit | Delayed | W | mix.txt |
| 74 | `cru(sh)` | (no syntax in the files read) | Herb preparation | herbs | not read; see herblores.txt (not opened) | W | (see gaps) |
| 75 | `mil(k)` | (help file empty) | milk | animals | undocumented | W | milk.txt (empty) |
| 76 | `buy` (`bu(y)`) | `buy [<1..20>\|<one...twenty> of] <keyword>\|<number>`; `buy horse Shadowfax` | Buys from a shop (or pet shop) | shop goods, pets, mounts | in a shop; stables/pet-shops allow buy too | W | buy.txt |
| 77 | `se(ll)` | `sell [<number>.\|all.]<keyword>`; `sell all.metal` | Sells carried items | any carried item | in a shop | W | sell.txt |
| 78 | `li(st)` | `list { <keywords> or <number> }`; `list worn on legs`; `list weapons that slash`; `list edible`; `list containers` | Lists shop stock and prices | shop stock | in a shop | R | list.txt, buy.txt |
| 79 | `v(alue)` | `value <name>` | Asks what a shopkeeper would pay | carried items | in a shop | R | value.txt |
| 80 | `show` | `show { <keywords> or <number> }`; `show 43` | Considers an item in the shop's stock | shop stock | in a shop | R | show.txt |
| 81 | `dye` | `dye <keyword> <colour>`; `dye shirt black` | Dyes an item | clothes/armour | in shops | W | dye.txt |
| 82 | `resize` | `resize <name>`; `resize 1.breastplate` | Instantly resizes an item to fit | armour | in shops, instant | W | resize.txt, mend.txt |
| 83 | (shop mending) | shopkeeper mends worn-out gear; no typed verb in the file | Repairs equipment for a fee (pay in advance, items done in about 2 minutes RL) | worn/damaged equipment | must be in the shop room; not visible (sneaking, hidden) = no item back | W | mend.txt |
| 84 | `comp(are)` | `compare <object\|number> <object\|number>`; `compare sword spear`; `compare eq.greaves inv.greaves` | Compares two objects (also shop stock) | any two objects | Instant command | R | compare.txt |
| 85 | `con(sider)` | `consider <character>\|<object>`; `consider longsword` | Weight and some details of an object | objects | Instant command | R | consider.txt |
| 86 | `of(fer)` | `offer` | At an innkeeper: price of storing carried items; shows confiscated-equipment debt | innkeeper | pay by giving the exact amount | R | offer.txt |
| 87 | `embe(d)` | `embed bar in staff` | Embeds items into staves, helmets, amulets, rings | staff, helmet, amulet, ring + bar/gem | only artisans (armourer, weaponsmith, jeweller) | W | embed.txt |
| 88 | `disma(ntle)` | `dismantle opal staff` | Removes and destroys an embedded item | embedded equipment | artisans only | W | dismantle.txt |
| 89 | `merge` (listed in command list as `mer(ge)`) | `merge bejewelled in staff` | Merges an old shield into an old staff | legacy staves | irreversible; old staves only | W | staff.txt |
| 90 | `cast 'identify'` | `cast 'identify' <object>` | Reveals properties of an object | objects | Magic User level 18, 90 mana; stats are spoilers | R | identify.txt |
| 91 | `mar(k)` / `unm(ark)` | `mark <number>`; `unmark <number>`; `mark last` | Marks a board message to remember | bulletin boards (not objects in general) | boards | R (own state) | mark.txt, unmark.txt |
| 92 | `wr(ite)` | `write <subject>` (board); `write note` (needs blank paper and a held quill pen); `write <title> @recipient` | Writes a note or message | notes, boards, mail | hold the pen; blank paper | W | write.txt, mailbox.txt |
| 93 | `ste(al)` | `steal gold drunk` | Steals gold/items from a mobile | NPC inventories | Thief skill, Delayed; "not possible to steal from players"; wanted if seen | W | steal.txt |
| 94 | `or(der)` | `order <pet> <command>` | Orders a pet or charmed follower | pets | cannot order narrate, yell, shout, tell, sing, pray, beep | W | order.txt |
| 95 | `trai(n)` / `send` | `train pigeon`; `give note pigeon`; `send bilbo` | Pigeon mail with a note | pigeon | pet shop pigeon | W | pigeon.txt |
| 96 | `fli(p)` | `flip coin` | Tosses a coin | coin | none | W | flip.txt, dice.txt |
| 97 | `tip` | `tip hobbit`; `tip sword orc` | Social: tips a hat, helmet or weapon | worn hat/helm/weapon | social | W | tip.txt |
| 98 | chessboard verbs | `setup`; `move e2 e4` or `move e2-e4`; `place Q c8`; `clear`; `takeback` | Plays chess on a chessboard fixture | chessboard | in inns and bars; look at the board to see pieces | W | chessboards.txt |
| 99 | `wat(ch)` | (help file empty) | (undocumented) | | | R | watch.txt (empty) |
| 100 | `ke(ep)` / `unk(eep)`, `lab(el)` | (empty help for keep/unkeep); `label orc target`, `label remove target` | `keep` unclear; `label` (documented under `labels.txt`) names a character; not an object command | characters/mobs | labels max 16 letters; only letters | W (own state) | keep.txt (empty), unkeep.txt (empty), labels.txt |

Specifying which object (applies to every row): `specifying_objects.txt`: keyword, `2.sword`, `-1.orc`, `last.sack`, hyphen-joined keywords `shining-shirt`, `all`, `all.<keyword>`, location prefixes `equipment.`/`inventory.`/`room.` (abbreviable, e.g. `inv.sack`, `room.2.sack`). "Some commands will allow you to use an object that is either worn, in your inventory, or in your room. In that case, all three locations are searched, in that order." `look` may group objects ("There are two swords here.") so numbering follows `examine` order, not `look` order.

## 2. Levers, plugs and similar

Everything the help says (all of it, verbatim sources `pull.txt` and `push.txt`, identical text in both):

> In some places there are things you can try to push and pull.
> Example:
> > pull lever
> > push stone

- Verbs the help documents for such things: `pull` (abbreviation `pul(l)`) and `push` (`pus(h)`), nothing else. Example objects named: `lever` and `stone`.
- The help names NO plug, button, handle, wheel, chain, crank or bell, and no verbs `turn`, `lift`, `press`, `twist`, `move` for such things. (`move` appears only as a chess command on a chessboard in `chessboards.txt`.) A search of all 997 files for lever/plug/button/handle/wheel/crank/chain/bell found `lever` only in `pull.txt`/`push.txt`; the other hits are unrelated (boats, rope, colour codes, spells).
- Success messages: none in the help. The files give no result text for pull/push, no statement that a door opens, and no restriction.
- Related door-opening ways the help does state:
  - `open.txt`/`doors.txt`/`latches.txt`: "Note: Latches can be unlatched using the unlock command." and hidden exits "have to be addressed by their exact name"; after `search <dir>` "Once you have become aware of a hidden exit, you can interact with it as any normal exit." (`search.txt`: `> search down` then `> open <secret>`).
  - `gates.txt`: gates in fortified towns are opened by the gatekeeper: `call` (outside, citizens) or say `open` / `open <doorname>`; `bribe 5 gold` at the gatekeeper; "Gates may also be found in less civilised parts of Arda. These will open only if the inhabitants of the area behind the gate are friendly towards you."
  - `knock.txt`: `knock <doorname> [<direction>]` for doors, hatches, trapdoors.
  - `block_door.txt` / `break_door.txt`: spells; "repeated beating at the door" counters a blocked door.
- Conclusion for the client: a lever/plug/stone can only be offered as `pull <word>` and `push <word>` (both), taking the object's keyword from MMapper, with no way to predict which one works. Report whatever MUME answers; there is no known success line to match on.

## 3. Mapping to the client

Existing tables (`src/runtime/hud/subject_verbs.gd`): CONTAINER = look_in, examine, open, close, unlock, pick, lock, get_all (+ get_item per looked-into item); CORPSE = butcher; FIXTURE_VERBS = read, drink, look_in, open, close (+ `fill` from `fixture_verbs.gd`); plain thing = examine, get; mount = lead, ride. `data/items/fixtures.json` kinds: notice board (read), chessboard (none), container, water source (drink, fill), fixture (none).

Proposed lists, in order. "have" = already exists, "NEW" = not in the tables.

**Thing on the floor (plain item)**: Examine (have), Get (have), then by kind: Wear / Wield / Hold (NEW, by category), Eat or Drink (NEW; fixture water source has Drink), Light (NEW), Read (have for fixtures only; NEW for floor notes/scrolls), Throw/Drop do not apply on floor.

**Container in room (chest, sack, rack, ...)**: Look in (have), Examine (have), Open (have), Close (have), Unlock (have), Pick the lock (have), Lock (have), Get everything (have), Get <item> (have), Put in... (NEW: `put <carried item> <container>`; needs an inventory picker), Empty (NEW: `empty <container>`, dumps on the ground).

**Door / exit**: Open, Close, Unlock, Lock, Pick the lock (`open.txt`; NEW to a door card if the door card does not already reuse the container verbs; the help addresses a door by exact name or `exit <dir>`), Knock (NEW), Search (NEW: `search <dir>` for a suspected hidden exit), Enter `<doorname> [dir]` (NEW), Climb (NEW; for climb exits: `look <dir>` shows difficulty, `climb <dir>` confirms).

**Lever / plug / stone / button / handle / wheel (unknown kind)**: Examine (have), Pull (NEW), Push (NEW). Never auto-send; show both buttons with a neutral hint "result unknown".

**Light source (torch, lantern; floor or carried)**: Light (NEW), Snuff (NEW), Cover/Uncover (NEW, optional), Hold / Wear on belt (NEW), Fill (have for fixtures; NEW for lanterns: `fill lantern`, needs an oil source).

**Drink container (cup, flagon, skin) carried**: Drink (have for fixtures; NEW for carried), Sip (NEW), Fill from a water source (have: `fill <container> <source>` in fixture_verbs; note the help says water goes with `pour <source> <dest>`, see gaps), Pour out / Empty (NEW).

**Water source in room (fountain, well, spring)**: Drink (have), Fill (have), Pour into carried container (NEW wording of the same: `pour fountain skin`).

**Food carried**: Eat (NEW), Taste (NEW).

**Potion carried**: Drink / Quaff (NEW).

**Scroll carried**: Recite (NEW, with optional target; a Delayed command), Read (NEW wording for notes and books).

**Weapon carried**: Wield (NEW), Wield two-handed (NEW), Draw / Sheathe (NEW), Examine, Drop (NEW), Compare (NEW), Whet (NEW; only if a whetstone is held or on belt).

**Armour / clothes carried**: Wear (NEW; with position when ambiguous), Remove (NEW, for worn pieces), Drop (NEW), Compare (NEW).

**Key / keyring**: Put on keyring / Get from keyring (NEW; `put key keyring`, `get ironkey keyring`), Look in keyring (NEW), Hold or Wear keyring (NEW).

**Corpse**: Look in, Examine, Get everything, Get <item> (have), Butcher (have), plus NEW: Drag, Bury, Burn, Hang (forest only), Drain / Scalp / Decapitate (only for races named in the help; show for the player's race). Mark Bury, Burn and Drag as world-changing (Burn destroys the equipment inside).

**Boat / ferry / coach**: Enter, Leave, Board (NEW; ferry: `board`; coach: `enter coach`, `leave`). Small boat: no verb, "keep it in your inventory" (`boating.txt`).

**Mount**: Lead, Ride (have), Saddle (NEW), Unsaddle (NEW), Dismount (NEW, when riding), Abandon (NEW, when leading), Ride behind <player> (NEW).

**Furniture (bed, bench, chair, pallet)**: only Rest / Sleep / Sit / Stand / Wake (NEW) with no object argument; "Resting on benches, beds, straw pallets..." gives a regeneration bonus. A thing card may offer Rest and Sleep when such furniture is in the room, but the verb does not name the furniture.

**Tools / special**: Use (NEW: instruments `use flute`, nets `use net`, focus `use <item> <target>`), Fish (NEW, rod held), Mine (NEW, pick wielded), Cook (NEW, pan + fire), Smoke (NEW, pipe held), Load / Unload (NEW, crossbow), Throw (NEW, held die), Poison weapon (NEW).

**Inventory item right-click (any carried thing)**: Examine (have), Drop (NEW), Put in... (NEW), Give to... (NEW, picks a nearby character), Compare with... (NEW), Consider (NEW), Wear / Wield / Hold / Remove by kind (NEW), Eat / Drink / Recite by kind (NEW).

**Shop-only (card must check the room has a shop)**: Buy, Sell, Value, Show/Consider, Dye, Resize (all NEW; all in `buy.txt`).

## 4. Gaps and unconfirmed points

- Levers etc.: the help only has `pull lever` and `push stone` (see section 2). Nothing on plugs, buttons, handles or wheels; nothing on `turn`, `lift`, `press`, `move`, `twist`; no success wording. Not confirmable from the help.
- `sit`, `rest`, `sleep`, `stand`, `wake`: help text has no `on <furniture>` form; whether the game accepts one is not confirmable. Same for `sit` having a file of its own: `sit.txt` is the shared position text.
- `junk`, `sacrifice`: no files, not in the command list. Do not offer them.
- Empty help files: `milk`, `label` (only `labels.txt` has text), `keep`, `unkeep`, `cut`, `chop`, `blow`, `watch`, `edit`, `tools`. Their syntax cannot be quoted.
- `cru(sh)`, `herblores`, `forage`, `shake`, `pat`, `dip` (not an object command; ceremony) and similar: read only in part or not at all; `crush` was not opened. Marked as unconfirmed in row 74.
- `fill` versus `pour`: `fill.txt` says `fill lantern` and "If you want to fill a water skin, use the pour command"; the client's `fill <container> <source>` (fixture_verbs.gd) is NOT documented in the help files read. The documented form for water is `pour fountain skin` (`pour.txt`). Confirm in the game or in MMapper before relying on `fill <container> <source>` for water.
- `drink` from a fountain: `drink.txt` gives examples for `cup` and `potion` only; drinking directly from a fountain is not documented there (the client already offers it; unconfirmed from the help).
- `read` on non-board objects: "you might have to hold it in your hands" (vague about which objects). `read` of scroll is `recite`.
- `hold` and `wield` capacity: no help text on free hands or two-handed limits beyond "wield 2" and "shield position then wield position".
- `sheathe`, `draw` for non-weapons: weapons only.
- `use`: no list of what is usable; "In general ... must be held".
- `throw`: only dice are described; "Throwing other objects works similar to dropping them".
- `bandage`: no bandage item mentioned.
- `trade` (stables ticket) and `dye`, `show`, `resize`, `send`, `train` are described in help topics but are not in `command_list.txt` (abbreviation unknown). `board` appears in the command list as `boa(rd)`, but its own help is "see help ferry".
- `skin`: the file named `skin.txt` is the container text, not a butchering verb; there is no help for "skinning" as a command (`scalp` and `butcher` cover it).
- `take off` is an alias for `remove`; a client must not map a "Take" menu entry to `take off`.
- `get` with money and with `all`: client must be careful, since `get all` takes everything including corpses.
- Success and failure messages are almost never given in the help (only: `drop Clint` → "Clint stops following you."; `load` → "You load a bolt into your crossbow."; `unload` → "You recover a bolt from a crossbow."; `look in crossbow` → "It is loaded with a bolt."; `wear baldric back` → "You put a leather baldric on your back."; `wear baldric across` → "You put a leather baldric across your shoulder."; `ride` etc. none). Client reactions must key on MMapper state, not on help wording.
