# 0490 — Walls wear their builders' kit, one dressing a complex; a proven cave, passage or mine is cut or natural rock
Status: accepted
Date: 2026-12-22 (merge; the decisions date from 2026-11-12 to 2026-12-22)   Decided by: the user
Tags: kits, walls, culture, caves, blue-mountains, tests   Tickets: FIX.476, FIX.537, FIX.803, FIX.816, FIX.1407, FEAT.285
Replaces: 0056, 0104, 0166, 0218, 0229

## Evidence
- 2026-11-12: "If there is a strong indication of room or ruins or building origins - use proper kit."
- 2026-11-15: "Blue mountains is one complex, more or less. It shouldn't change dressing that easily. Only if the room descriptions, room type (cave, crevice maybe) strongly suggest that the change is needed."
- 2026-12-02: "If the rooms are read and peoven to be caves - dress them as caves, though in BM likely hewn, very straight lines, rough but flat floor and rough ceiling. Manual overrides may correct that".
- 2026-12-03, on halls keeping the dwarven kit while passages and mines become cut rock: "yes, agree".
- 2026-12-22, on Moria: "It's a mix, i guess. Some rooms are dwarven halls for sure, some are caverns. We need to read the whole description and use terrain data to decide".

## Decision
1. **The builder's kit.** A room with a strong sign of its builders gets that people's wall kit. Every people with a kit gets it everywhere, and ruins get the kit's state variant. Weak rows stay plain and are listed, never dropped. (from 0056) Which people built a room is decided once, by `place.people` (0231).
2. **One dressing a complex.** The kit is chosen per connected place. A room deviates only on strong evidence: its type (cave, crevice) or clear words, never a passing word. (from 0104) A room whose people differ from the complex's keeps the complex's stone and masonry but wears its own people's kit (0231, the Coordinator).
3. **A proven cave.** A room of a complex whose own words or type prove it a cave is dressed as a cave, never in the built kit. Where the complex's people cut their stone it is cut rock: `hewn`, straight walls, the cut ceiling, nothing grown on the floor. (from 0218)
4. **Hall, passage, mine.** In a place that states its walls (a complex, or a region's `masonry`; for Moria see 11), a tunnel or cavern that is a hall keeps the kit. One that is a passage or a mine is cut rock where its readings say hewn rock or its words say it was dug, drawn rough or finished by `MasonryRule.drawer()`. A place that states nothing asks the same of every tunnel and cavern. Indoor rooms are outside this rule. (from 0229)
5. **Which is which.** A room is a passage or mine when its name names a passage and no chamber, is a corridor's (a hallway, a passageway, a gallery) or names a mine; any other is a hall. A road or an avenue is not a passage (said of Moria's, its people's built ways; a named one, Durin's Way, is drawn finished). (from 0229)
6. **The hand wins.** A hand's masonry on the room beats all of this: `natural` keeps the mountain's own rock, `hewn` keeps it cut rock. (from 0218, 0229)
7. **No share limit.** No count or share of a complex's rooms is limited; a test holds every room to its rule. (from 0218)
8. **One owner.** A room's masonry and the hall-or-passage split have one owner, `MasonryRule` (registry row `room.masonry`). The bake's Python reads the record and decides neither. (from 0218, 0229)

**The Blue Mountains halls** (from 0166)

9. The Dwarven Halls are one complex, culture dwarven. Gabil Felak's eight rooms (60-64, 67, 68, 73) and the pool Zaram Durinul (66) are stated natural by hand and wear rough natural rock.
10. Every other walled room of the halls wears the dwarven kit; rules 3 and 4 came later and govern its caves, passages and mines. One whose own words say it is unfinished (walls scarred by picks) wears the kit's cut stone (`dwarven_cut`), never rubble.

**Moria** (0456, which revises 0229 and 0150 in part and stands as its own record)

11. No single rule covers Moria. Each room is a dwarven hall or a cavern by its whole description together with its terrain; neither a default for the place nor the room's name decides alone, so rules 4 and 5 do not decide alone there. A hand's masonry still wins. Until FIX.1407 lands the game draws Moria by 0229's code (rules 4 and 5). Open: what decides when description and terrain disagree. 0229 notes that the terrain does not tell halls, roads and tunnels apart there.

## Why
A patchwork of kits breaks one place into pieces. (0104) A limit on how many rooms are caves is not a rule about any room; the words decide and a hand corrects. (0218) The dwarves' halls are built; the ways and mines between them are rock they cut. (0229)

## Consequences
The other share and count ratchets are replaced by their rules (FIX.804, done). (0218)
0150 (Moria's kit) stays as its own record, revised in part by 0456.

## Replaces
| ADR | Carried | Dropped, and why |
|---|---|---|
| 0056 | 1 | Its list of sources for the builder (provenance, words, place-culture row): 0231 orders them. |
| 0104 | 2 | Nothing. |
| 0166 | 9, 10 | Nothing; limited by 0218 and 0229 for caves, passages and mines. |
| 0218 | 3, 6, 7, 8 | Nothing. |
| 0229 | 4, 5, 6, 8 | For Moria, the name-based split as the final answer: 0456 (rule 11). Where the word lists moved from and to: done, in docs/contracts/facts.json. |
