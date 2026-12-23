#!/usr/bin/env python3
"""Installs the FEAT.17 wall art (the murals of 2026-10-17) into the game: each picture of the picture library a
JPEG under assets/murals/ in its shape's proportions (wall, plaque and dome 768 px square; tall 2:3, frieze 3:1, centre 3:2, cut
to that from the middle of the picture), each wall picture a flat panel scene beside it (a QuadMesh with the picture, its
front at +Z) entered in data/props/imported_pieces.json as `mural_<name>`, so the `mural` kind (data/props/rules.json)
draws it as any pack piece is drawn, through the room's palette; the dome pictures are textures only (the ceilings of
data/props/murals.json); the Meshy relief and statue models are copied under assets/murals/models/, their textures scaled to 1024 px.

    tools/murals/install.py [NAME ...]   (from the repository's root; re-running rewrites the same files; NAMEs only those)

The pictures live outside git (IMAGES_STORE, storage/images beside the main checkout); a framed one is taken from
CROPS, the copy with its white frame cut off (storage/feat17-murals-2026-10-17/textures/).
"""
import json, os, struct, sys

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
from bake.shared.paths import ROOT  # noqa: E402
sys.path.insert(0, os.path.join(ROOT, "tools"))
from bake.shared import paths as store_paths  # noqa: E402

IMAGES = store_paths.store("images")
STORAGE = store_paths.storage()
CROPS = os.path.join(STORAGE, "feat17-murals-2026-10-17", "textures")
MESHY = store_paths.store("meshy")
OUT = os.path.join(ROOT, "assets", "murals")
PIECES = os.path.join(ROOT, "data", "props", "imported_pieces.json")
SIZE = 768
KIT = "feat17-murals"
HUNG_TOP = 3.05

ART = {
    "noldor-frieze": ("elven/murals/noldor-frieze", "wall", "an elven fresco of robed Noldor among silver-leaved trees (E2)"),
    "sea-fresco": ("elven/murals/sea-fresco-b", "wall", "an elven fresco of swan-ships on a dusk sea (E1)"),
    "lorien-forest": ("elven/murals/lorien-forest", "wall", "an elven mural of silver-barked, gold-leaved trees (E3a)"),
    "mirkwood-forest": ("elven/murals/mirkwood-forest", "wall", "an elven mural of beech and oak woodland (E3b)"),
    "leaf-arch-frieze": ("elven/murals/leaf-arch-frieze", "wall", "an elven carved frieze of leaf arches and a vine band (R7)"),
    "osse-temple": ("elven/murals/osse-temple-1773", "wall", "Osse's Temple's frescoes of gentle ripples and storm swells (1773, P1)"),
    "mirdain-court": ("elven/murals/mirdain-court-13355", "wall", "the Court of the Mirdain's engraved panels (13355, P3)"),
    "arnor-battle": ("men/murals/arnor-battle", "wall", "a fresco of Dunedain of Arnor against orcs and hillmen (M1)"),
    "arnor-kings": ("men/murals/arnor-kings", "wall", "a fresco of star-browed kings of Arnor (M2)"),
    "dunland-cave-painting": ("men/murals/dunland-cave-painting", "wall", "a Dunland cave painting in coal and red argillite (M3)"),
    "early-men-frieze": ("men/murals/early-men-frieze-5120", "wall", "a frieze of early Men hunting and making fire (5120, R5)"),
    "fornost-citadel-frieze": ("men/murals/fornost-citadel-frieze", "wall", "a frieze of the Citadel of Fornost (79993, R6)"),
    "weathertop-entombment": ("men/murals/weathertop-entombment-5122", "wall", "grave paintings of a lord's entombment (5122, P9)"),
    "burial-mound-battle": ("men/murals/burial-mound-battle-17279", "wall", "the burial mound's battle fresco (17279, P10)"),
    "celepharn-hall": ("men/murals/celepharn-hall-80001", "wall", "carved scenes of the Dunedain lords (80001, L1)"),
    "forge-relief": ("dwarven/murals/forge-relief-b", "wall", "a dwarven relief of smiths at the anvil (D1)"),
    "durin-mosaic": ("dwarven/murals/durin-mosaic", "wall", "a dwarven mosaic with crown, hammer and seven stars (D2)"),
    "dwarven-host": ("dwarven/murals/dwarven-host", "wall", "a dwarven fresco of a host marching from a gate (D3)"),
    "rune-band": ("dwarven/murals/rune-band", "wall", "a dwarven band of rune-like strokes (R3)"),
    "king-relief": ("dwarven/murals/king-relief", "wall", "a dwarven relief of a king with his foot on an orc (37979, R1)"),
    "aule-weeping": ("dwarven/murals/aule-weeping-37460", "wall", "Aule weeping before the Seven Fathers (37460, P4)"),
    "hall-of-flame-wyrm": ("dwarven/murals/hall-of-flame-wyrm-96670", "wall", "a smoke-stained painting of a wyrm felled by dwarves (96670, P11)"),
    "graven-throne-arch": ("dwarven/murals/graven-throne-arch-96694", "wall", "jade engraved with dwarves mining and forging (96694, L3)"),
    "sage-plaque": ("dwarven/murals/sage-plaque-15298", "plaque", "the sage's golden plaque of rune-like marks (15298, S1)"),
    "red-eye-daub": ("orcish/murals/red-eye-daub-b", "wall", "an orcish Red Eye daubed in blood red and soot (O1)"),
    "soot-scrawls": ("orcish/murals/soot-scrawls", "wall", "orcish soot and chalk scrawls (O2)"),
    "defaced-dwarven-relief": ("orcish/murals/defaced-dwarven-relief", "wall", "a dwarven relief with its faces hacked off (O3)"),
    "troll-soot-rock": ("troll/murals/soot-rock", "wall", "soot-blackened red-brown rock with charcoal marks (T1, BBT)"),
    "troll-gouged-figures": ("troll/murals/gouged-figures", "wall", "huge crude figures gouged into rock (T2)"),
    "troll-crude-murals": ("troll/murals/crude-murals", "wall", "crude dark red troll murals (T3)"),
    "muranog-hangings": ("evil/murals/muranog-hangings-37989", "wall", "sable and purple hangings (37989, L2)"),
    "sky-dome": ("elven/murals/sky-dome-13371", "dome", "the Stately Concourse's sky dome (13371, P2)"),
    "vault-of-glory-dome": ("dwarven/murals/vault-of-glory-37451", "dome", "the Vault of Glory's dome mosaic (37451, P5)"),
    "nagrorh-dome": ("evil/murals/nagrorh-dome-2085", "dome", "Nagrorh's dome of gold and silver stones (2085, P12)"),
    "durin-stars-dome": ("dwarven/murals/durin-stars-dome-37765", "dome", "Durin's seven silver stars on black (37765, P13)"),
    "aule-fathers-ceiling": ("dwarven/murals/aule-fathers-relief-37460", "dome", "Aule shaping the Seven Fathers (37460 ceiling, R2)"),
    "bm-ceiling-painted-sky": ("dwarven/murals/bm-ceiling-painted-sky", "dome", "Trader's Way's painted sky, Blue Mountains (FEAT.420)"),
    "bm-ceiling-tracery": ("dwarven/murals/bm-ceiling-tracery", "dome", "Kizdin Crafts' carved interlace ceiling, Blue Mountains (FEAT.420)"),
    "bm-aule-seven-fathers": ("dwarven/murals/bm-aule-seven-fathers", "wall", "Aule guarding the sleeping Seven Fathers, Shrine of Aule, Blue Mountains (FEAT.285 M1)"),
    "bm-relief-weaving-spinning": ("dwarven/murals/bm-relief-weaving-spinning", "wall", "a granite relief of dwarves spinning and weaving, Blue Mountains (FEAT.285 M2)"),
    "bm-relief-tanning-cobbling": ("dwarven/murals/bm-relief-tanning-cobbling", "wall", "a granite relief of tanners and a cobbler, Blue Mountains (FEAT.285 M3)"),
    "bm-relief-smithing-mining": ("dwarven/murals/bm-relief-smithing-mining", "wall", "a granite relief of miners and smiths, Blue Mountains (FEAT.285 M4)"),
    "bm-traders-way-meadow": ("dwarven/murals/bm-traders-way-meadow", "wall", "Trader's Way's painted outdoor scene, Blue Mountains (FEAT.285 M5)"),
    "bm-uzbadul-gem-lord": ("dwarven/murals/bm-uzbadul-gem-lord", "wall", "a stone-inlay dwarf lord with ruby eyes, Felak Uzbadul (FEAT.285 M6)"),
    "east-temple-alloy-band": ("evil/murals/east-temple-alloy-band", "wall", "a band of a bluish alloy where wall meets ceiling, the east priest's temple (5620)"),
    "east-temple-bell-window": ("evil/murals/east-temple-bell-window", "wall", "a window of the bell-tower, looking out on the gloomy hills (5625)"),
    "east-temple-blue-veins": ("evil/murals/east-temple-blue-veins", "wall", "the crypt's polished west wall, its mineral veins glowing a weak blue (5608)"),
    "east-temple-burial-relief": ("evil/murals/east-temple-relief-burial", "wall", "reliefs of burial rites and darker rituals, the east priest's temple (5616)"),
    "east-temple-sun-dome": ("evil/murals/east-temple-dome-sun", "dome", "the Domed Chamber's low dome of a sun with rays and two ribbons (103161)"),
    "east-temple-louver-dome": ("evil/murals/east-temple-dome-louver", "dome", "the main hall's smoke-dark dome with its louver (119746)"),
    "east-temple-entrance-dome": ("evil/murals/east-temple-dome-entrance", "dome", "the Entrance Hall's great dome (5704)"),
    "dw-tall-durin-portrait": ("dwarven/murals/dw-tall-durin-portrait", "tall", "an oil portrait of Durin the Deathless crowned with seven stars (102661)"),
    "dw-frieze-defaced-fresco": ("dwarven/murals/dw-frieze-defaced-fresco", "frieze", "a faded dwarven fresco band of smiths, miners, a king and a feast, gouged by orcs"),
    "dw-centre-golden-pictures": ("dwarven/murals/dw-centre-golden-pictures", "centre", "a gold-leaf painting of a dwarven king's life on dark stone"),
    "angmar-frieze-angular-runes": ("evil/murals/angmar-frieze-angular-runes", "frieze", "evil: rows of cruel angular marks of a long forgotten tongue running round the stone"),
    "angmar-frieze-phantasms": ("evil/murals/angmar-frieze-phantasms", "frieze", "evil: a row of ghasts, spirits and phantasms leaning out and glaring down, their eyes glittering semi-precious gems"),
    "angmar-frieze-winged-warriors": ("evil/murals/angmar-frieze-winged-warriors", "frieze", "evil: black stone from an evil hold of Angmar, cold bone white, dull gold and dried-blood red on black, of winged"),
    "arnor-centre-annuminas": ("men/murals/arnor-centre-annuminas", "centre", "mannish: Arnor painted on stone plaster, noble and solemn, deep blue, silver, white and dark red, of the white city of"),
    "arnor-centre-black-ship": ("men/murals/arnor-centre-black-ship", "centre", "mannish: the Dunedain, rich deep colours, dark blue, crimson, silver and gold, noble and solemn, of a great black ship"),
    "arnor-centre-frozen-shipwreck": ("men/murals/arnor-centre-frozen-shipwreck", "centre", "mannish: Arnor painted on stone plaster, noble and solemn, deep blue, silver, white and dark red, of a shipwreck upon"),
    "arnor-centre-meneltarma": ("men/murals/arnor-centre-meneltarma", "centre", "mannish: the Dunedain, rich deep colours, dark blue, crimson, silver and gold, noble and solemn, of Numenor in its"),
    "arnor-centre-numenor-map": ("men/murals/arnor-centre-numenor-map", "centre", "mannish: Arnor, crisp noble figures, slightly weathered edges, of a carved overview map of a star-shaped island with"),
    "arnor-frieze-elendils-ships": ("men/murals/arnor-frieze-elendils-ships", "frieze", "mannish: Arnor painted on stone plaster, noble and solemn, deep blue, silver, white and dark red, of a row of tall"),
    "arnor-frieze-fornost-rebuilding": ("men/murals/arnor-frieze-fornost-rebuilding", "frieze", "mannish: the Dunedain, rich deep colours, dark blue, crimson, silver and gold, noble and solemn, of the renovation of"),
    "arnor-frieze-scroll-cornice": ("men/murals/arnor-frieze-scroll-cornice", "frieze", "mannish: Arnor, crisp noble figures, slightly weathered edges, of a cornice of intricate stone scrolling: curling"),
    "arnor-frieze-tree-and-stars": ("men/murals/arnor-frieze-tree-and-stars", "frieze", "mannish: Arnor painted on stone plaster, noble and solemn, deep blue, silver, white and dark red, of a heraldic band"),
    "arnor-tall-amon-sul-palantir": ("men/murals/arnor-tall-amon-sul-palantir", "tall", "mannish: Arnor painted on stone plaster, noble and solemn, deep blue, silver, white and dark red, of a great round"),
    "arnor-tall-elendil-narsil": ("men/murals/arnor-tall-elendil-narsil", "tall", "mannish: Arnor painted on stone plaster, noble and solemn, deep blue, silver, white and dark red, of Elendil the Tall,"),
    "arnor-tall-numenor-downfall": ("men/murals/arnor-tall-numenor-downfall", "tall", "mannish: Arnor painted on stone plaster, noble and solemn, deep blue, silver, white and dark red, of the sorrow of"),
    "arnor-tall-numenor-ships-flee": ("men/murals/arnor-tall-numenor-ships-flee", "tall", "mannish: Arnor painted on stone plaster, noble and solemn, deep blue, silver, white and dark red, of the sorrow of"),
    "arnor-tall-portrait-isildur": ("men/murals/arnor-tall-portrait-isildur", "tall", "mannish: Eriador, a dark warm background, rich clothing colours and candle-warm skin tones, of a royal figure: a stern"),
    "arnor-tall-ranger-guard": ("men/murals/arnor-tall-ranger-guard", "tall", "mannish: Arnor painted on stone plaster, noble and solemn, deep blue, silver, white and dark red, of a Ranger of the"),
    "barrow-centre-black-striped-meadow": ("evil/murals/barrow-centre-black-striped-meadow", "centre", "evil: broad vertical black stripes that cover most of it, the bright scenery showing only in the gaps between the"),
    "barrow-frieze-black-striped-forest": ("evil/murals/barrow-frieze-black-striped-forest", "frieze", "evil: broad vertical black stripes that cover most of it, the bright scenery showing only in the gaps between the"),
    "beorning-centre-bear-carving": ("men/murals/beorning-centre-bear-carving", "centre", "mannish: a great bear standing up, a man turning into a bear, hunters, bees and honeycombs around them"),
    "bree-centre-bree-village": ("men/murals/bree-centre-bree-village", "centre", "bree: a village of about forty stone houses on the west side of a rounded hill at evening, warm light in round"),
    "bree-frieze-east-road-travellers": ("men/murals/bree-frieze-east-road-travellers", "frieze", "bree: travellers along a dusty road: a group of dwarves with hoods and packs, two hobbits on ponies, a merchant's"),
    "bree-frieze-folk-flowers": ("men/murals/bree-frieze-folk-flowers", "frieze", "bree: a painted folk ornament band on cream plaster: big round red and blue flowers, curling leaves, barley ears"),
    "bree-frieze-harvest-fields": ("men/murals/bree-frieze-harvest-fields", "frieze", "bree: men and women of Bree reaping golden wheat with sickles, binding sheaves and loading a hay cart pulled by a"),
    "bree-tall-prancing-pony": ("men/murals/bree-tall-prancing-pony", "tall", "bree: a fat white pony rearing on its hind legs on a dark green ground, a garland of hops, barley ears and red"),
    "cave-centre-great-bear": ("cave/murals/cave-centre-great-bear", "centre", "cave: a cave wall, the bumps and cracks of the stone visible everywhere under the paint, red and yellow ochre,"),
    "cave-centre-sun-moon-hunt": ("cave/murals/cave-centre-sun-moon-hunt", "centre", "cave: a cave wall, the bumps and cracks of the stone visible everywhere under the paint, red and yellow ochre,"),
    "cave-frieze-bow-hunters": ("cave/murals/cave-frieze-bow-hunters", "frieze", "cave: a cave wall, the bumps and cracks of the stone visible everywhere under the paint, red and yellow ochre,"),
    "cave-frieze-running-deer": ("cave/murals/cave-frieze-running-deer", "frieze", "cave: a cave wall, the bumps and cracks of the stone visible everywhere under the paint, red and yellow ochre,"),
    "cave-tall-ochre-dragon": ("cave/murals/cave-tall-ochre-dragon", "tall", "cave: a cave wall, the bumps and cracks of the stone visible everywhere under the paint, red and yellow ochre,"),
    "dunland-centre-crude-map": ("men/murals/dunland-centre-crude-map", "centre", "dunlending: a crude map: hills drawn as humps, rivers as wavy lines, woods as dots, a hut and a horse here and there,"),
    "dunland-centre-hill-fort": ("men/murals/dunland-centre-hill-fort", "centre", "dunlending: bold spirals and stylised animals, of a stylised hill-fort on a green hill: a ring of wooden palisade, round"),
    "dunland-centre-horse-raid": ("men/murals/dunland-centre-horse-raid", "centre", "dunlending: bold spirals and stylised animals, of stylised hill-men leading away a herd of horses at night under a"),
    "dunland-frieze-boar-hunt": ("men/murals/dunland-frieze-boar-hunt", "frieze", "dunlending: bold spirals and stylised animals, of stylised hunters with spears and lean hounds chasing a large bristling"),
    "dunland-frieze-herdsmen": ("men/murals/dunland-frieze-herdsmen", "frieze", "dunlending: bold spirals and stylised animals, of a long line of stylised herdsmen with crooks driving shaggy goats and"),
    "dunland-frieze-tomb-runes": ("men/murals/dunland-frieze-tomb-runes", "frieze", "dunlending: bold spirals and stylised animals, of strange worn rune-like marks among painted figures of hunters and"),
    "dunland-tall-red-handprints": ("men/murals/dunland-tall-red-handprints", "tall", "dunlending: a cave wall, the bumps and cracks of the stone visible everywhere under the paint, red and yellow ochre,"),
    "dunland-tall-spear-warrior": ("men/murals/dunland-tall-spear-warrior", "tall", "dunlending: bold spirals and stylised animals, of a tall stylised hill-man warrior with long dark hair and beard, a long"),
    "dunland-tall-stag-and-sun": ("men/murals/dunland-tall-stag-and-sun", "tall", "dunlending: bold spirals and stylised animals, of a stylised red stag with great branching antlers standing on a hill,"),
    "dw-centre-mine-workings": ("dwarven/murals/dw-centre-mine-workings", "centre", "dwarven: a busy dwarven mine: galleries and wooden ladders cut into a great rock face, dwarves with picks and"),
    "dw-centre-relief-mourning": ("dwarven/murals/dw-centre-relief-mourning", "centre", "dwarven: an ancient battlefield after a victory: dwarves in mail standing and kneeling in grief around the bodies of"),
    "dw-centre-silver-lace-heart": ("dwarven/murals/dw-centre-silver-lace-heart", "centre", "dwarven: a central carving where swirling lines of inlaid silver converge from all sides onto a round carved medallion"),
    "dw-frieze-axe-head-blocks": ("dwarven/murals/dw-frieze-axe-head-blocks", "frieze", "dwarven: faint gold and silver inlay in the chisel lines, cool stone greys and warm lamplight ochre, of a wall of"),
    "dw-frieze-hasty-lament": ("dwarven/murals/dw-frieze-hasty-lament", "frieze", "dwarven: tragic scenes: a few dwarves defending a doorway against a host of orcs, a dwarf lord lying dead, mourners"),
    "dw-frieze-mosaic-industry": ("dwarven/murals/dw-frieze-mosaic-industry", "frieze", "dwarven: semi-precious stones and gold tesserae in dark tunnel stone, battered and chipped, many stones fallen out, of"),
    "dw-frieze-relief-craftsmen": ("dwarven/murals/dw-frieze-relief-craftsmen", "frieze", "dwarven: faint gold and silver inlay in the chisel lines, cool stone greys and warm lamplight ochre, of a procession"),
    "dw-frieze-relief-great-battle": ("dwarven/murals/dw-frieze-relief-great-battle", "frieze", "dwarven: faint gold and silver inlay in the chisel lines, cool stone greys and warm lamplight ochre, of a great"),
    "dw-frieze-relief-masks": ("dwarven/murals/dw-frieze-relief-masks", "frieze", "dwarven: faint gold and silver inlay in the chisel lines, cool stone greys and warm lamplight ochre, of a row of many"),
    "dw-frieze-relief-worn": ("dwarven/murals/dw-frieze-relief-worn", "frieze", "dwarven: grey dust and old cobwebs, chipped edges, of a dwarven procession with a king, banners and pack ponies, the"),
    "dw-frieze-silver-lace": ("dwarven/murals/dw-frieze-silver-lace", "frieze", "dwarven: intricate lace-like patterns that dance and swirl, interlacing curls, knots and spirals running along the"),
    "dw-tall-dwarf-family": ("dwarven/murals/dw-tall-dwarf-family", "tall", "dwarven: a family portrait of three dwarves: a proud father with a braided brown beard and a leather apron, his wife"),
    "dw-tall-hero-tapestry": ("dwarven/murals/dw-tall-hero-tapestry", "tall", "dwarven: one dwarf hero shown again and again: in the middle standing tall in mail with an axe and a red cloak, small"),
    "dw-tall-history-crown-of-stars": ("dwarven/murals/dw-tall-history-crown-of-stars", "tall", "dwarven: faint gold and silver inlay in the chisel lines, cool stone greys and warm lamplight ochre, of a scene of"),
    "dw-tall-history-delving": ("dwarven/murals/dw-tall-history-delving", "tall", "dwarven: faint gold and silver inlay in the chisel lines, cool stone greys and warm lamplight ochre, of a scene of"),
    "dw-tall-history-durin-awakes": ("dwarven/murals/dw-tall-history-durin-awakes", "tall", "dwarven: faint gold and silver inlay in the chisel lines, cool stone greys and warm lamplight ochre, of a scene of"),
    "dw-tall-mosaic-hero": ("dwarven/murals/dw-tall-mosaic-hero", "tall", "dwarven: polished black and dark grey stones with a few red rubies, laid with great delicacy in pale stone, of a dwarf"),
    "dw-tall-mosaic-lord": ("dwarven/murals/dw-tall-mosaic-lord", "tall", "dwarven: polished semi-precious stones, garnet, jasper, lapis, onyx, amber and gold tesserae set in dark stone,"),
    "dw-tall-pillar-knotwork": ("dwarven/murals/dw-tall-pillar-knotwork", "tall", "dwarven: faint gold and silver inlay in the chisel lines, cool stone greys and warm lamplight ochre, of a sturdy stone"),
    "dw-tall-relief-axe-hero": ("dwarven/murals/dw-tall-relief-axe-hero", "tall", "dwarven: faint gold and silver inlay in the chisel lines, cool stone greys and warm lamplight ochre, of a dwarf"),
    "dw-tall-relief-hammer-hero": ("dwarven/murals/dw-tall-relief-hammer-hero", "tall", "dwarven: faint gold and silver inlay in the chisel lines, cool stone greys and warm lamplight ochre, of a dwarf"),
    "elf-centre-beleriand": ("elven/murals/elf-centre-beleriand", "centre", "elven: fair Beleriand before it sank under the sea: wide green woods of beech and oak, a broad river winding to the"),
    "elf-centre-grey-havens": ("elven/murals/elf-centre-grey-havens", "centre", "elven: the Grey Havens at dusk: white elven ships with swan-shaped prows resting in a calm harbour, white towers on"),
    "elf-centre-hithlum": ("elven/murals/elf-centre-hithlum", "centre", "elven: the realm of Hithlum: misty grey-blue plains below a ring of dark mountains, pale lakes, elven lords riding"),
    "elf-centre-mirdain-patterns": ("elven/murals/elf-centre-mirdain-patterns", "centre", "elven: Eregion, silver-bright cut lines, of large etched patterns of mural size: interlacing curves, holly leaves,"),
    "elf-centre-mirkwood-river": ("elven/murals/elf-centre-mirkwood-river", "centre", "elven_wood: the woods of Mirkwood: dark tall trees overhanging a black river, pale white moths, a glimpse of a green"),
    "elf-centre-phial-forging": ("elven/murals/elf-centre-phial-forging", "centre", "elven_wood: elven smiths forging a crystal phial that shines white and pierces the darkness around it; the mural around"),
    "elf-centre-rivendell-valley": ("elven/murals/elf-centre-rivendell-valley", "centre", "elven: a hidden elven valley at dusk: graceful elven houses with arches and balconies among trees, many slender"),
    "elf-centre-wyrm-victory": ("elven/murals/elf-centre-wyrm-victory", "centre", "elven: a victory over a wyrm: elven warriors with spears and bows standing over a great slain dragon"),
    "elf-frieze-battle-orcs": ("elven/murals/elf-frieze-battle-orcs", "frieze", "elven: a battle: elves in bright mail with long spears and shining shields charging a host of dark orcs"),
    "elf-frieze-carved-runes": ("elven/murals/elf-frieze-carved-runes", "frieze", "elven: a band of deep flowing marks like elvish script in tight rows, as around a doorway"),
    "elf-frieze-defaced-rune-band": ("elven/murals/elf-frieze-defaced-rune-band", "frieze", "elven_wood: faint wood-elven carving on grey stone, of intricate faint marks like elvish script and leaf ornament,"),
    "elf-frieze-defaced-ships": ("elven/murals/elf-frieze-defaced-ships", "frieze", "elven: silver leaf, of four great ships in a row, each with a white tree on every sail; most of the carving has been"),
    "elf-frieze-flower-moulding": ("elven/murals/elf-frieze-flower-moulding", "frieze", "elven: silver leaf, of a low moulding of small carved flowers in an unbroken row, their petals touched with silver"),
    "elf-frieze-red-motifs": ("elven/murals/elf-frieze-red-motifs", "frieze", "elven: a band of painted motifs: holly leaves, eight-rayed stars, flowing tendrils and small birds"),
    "elf-tall-laurelin": ("elven/murals/elf-tall-laurelin", "tall", "elven: Laurelin, the golden tree of Valinor, with young pale green leaves edged with gold and clusters of yellow"),
    "elf-tall-luthien-dancing": ("elven/murals/elf-tall-luthien-dancing", "tall", "elven: Luthien, an elf-maiden with long dark hair in a blue-grey gown, dancing barefoot in a glade of white hemlock"),
    "elf-tall-pillar-runes": ("elven/murals/elf-tall-pillar-runes", "tall", "elven: silver leaf, of a decaying pillar with a floral etching of twining stems, leaves and small flowers whose"),
    "elf-tall-portrait-elf-lady": ("elven/murals/elf-tall-portrait-elf-lady", "tall", "elven: a portrait of an ancient elf lady with long silver-gold hair, a white gown and a star-shaped jewel at her"),
    "elf-tall-portrait-elf-lord": ("elven/murals/elf-tall-portrait-elf-lord", "tall", "elven: a portrait of a great elf lord of old, tall and fair, long dark hair under a silver circlet, robes of deep"),
    "elf-tall-red-dove": ("elven/murals/elf-tall-red-dove", "tall", "elven: one large red dove with outstretched wings flying against a pale sky, every feather drawn"),
    "elf-tall-relief-orome": ("elven/murals/elf-tall-relief-orome", "tall", "elven: the great hunter of the Valar on a white horse blowing a great horn, hounds running before him through a"),
    "elf-tall-telperion": ("elven/murals/elf-tall-telperion", "tall", "elven: Telperion, the silver tree of Valinor, tall and slender with dark green leaves silver beneath, dew of silver"),
    "evil-centre-fell-beast-lord": ("evil/murals/evil-centre-fell-beast-lord", "centre", "evil: a grand man in black armour riding a winged fell beast, commanding a great host in battle below him"),
    "evil-tall-ungoliant-laurelin": ("evil/murals/evil-tall-ungoliant-laurelin", "tall", "evil: a vast spider of darkness, a shapeless shadow with many legs, creeping toward a tall tree shining with golden"),
    "goblin-frieze-glowing-runes": ("evil/murals/goblin-frieze-glowing-runes", "frieze", "evil: rows of arcane marks and sigils filling the rock"),
    "hills-tall-foreign-carving-a": ("cave/murals/hills-tall-foreign-carving-a", "tall", "cave: weathered carved figures and ornament in an unknown foreign style: a tall stiff figure with a staff, spirals"),
    "hills-tall-foreign-carving-b": ("cave/murals/hills-tall-foreign-carving-b", "tall", "cave: weathered carved figures and small etched signs in an unknown ancient style: a ring of small figures round a"),
    "khazad-centre-dimrill-dale": ("dwarven/murals/khazad-centre-dimrill-dale", "centre", "dwarven: Khazad-dum, polished black and grey stone with gold leaf, silver and deep green, of a deep dale between three"),
    "khazad-centre-dwarrowdelf-glory": ("dwarven/murals/khazad-centre-dwarrowdelf-glory", "centre", "dwarven: Khazad-dum, polished black and grey stone with gold leaf, silver and deep green, of a vast underground hall"),
    "lhun-centre-golden-square-cross": ("other/murals/lhun-centre-golden-square-cross", "centre", "other: gold fixed on a grey stone wall, burnished and glinting, of a square cross of gold with arms of equal length,"),
    "lhun-centre-valley-scenes": ("other/murals/lhun-centre-valley-scenes", "centre", "other: great care long ago, of the valley of the river Lhun: a wide river below blue mountains, elves and dwarves"),
    "lhun-frieze-stories-of-old": ("other/murals/lhun-frieze-stories-of-old", "frieze", "other: great care long ago, of stories from the past side by side: a host of elves walking west under stars, dwarves"),
    "man-centre-adventurers": ("men/murals/man-centre-adventurers", "centre", "house: Men in Eriador, warm earthy colours, ochre, moss green, brick red and sky blue, careful loving brushwork, of"),
    "man-centre-angmar-storms-city": ("men/murals/man-centre-angmar-storms-city", "centre", "mannish: the Dunedain, rich deep colours, dark blue, crimson, silver and gold, noble and solemn, of the hordes of"),
    "man-centre-battle-charge": ("men/murals/man-centre-battle-charge", "centre", "mannish: the Dunedain, rich deep colours, dark blue, crimson, silver and gold, noble and solemn, of a great battle of"),
    "man-centre-farm-cattle": ("men/murals/man-centre-farm-cattle", "centre", "house: Men in Eriador, warm earthy colours, ochre, moss green, brick red and sky blue, careful loving brushwork, of"),
    "man-centre-folk-under-clouds": ("men/murals/man-centre-folk-under-clouds", "centre", "house: Men in Eriador, warm earthy colours, ochre, moss green, brick red and sky blue, careful loving brushwork, of"),
    "man-centre-mahogany-pony": ("men/murals/man-centre-mahogany-pony", "centre", "house: a large mural of a sturdy pony with a flowing mane, grass under its hooves"),
    "man-centre-mountains-under-stars": ("men/murals/man-centre-mountains-under-stars", "centre", "house: Men in Eriador, warm earthy colours, ochre, moss green, brick red and sky blue, careful loving brushwork, of"),
    "man-centre-rabbits": ("men/murals/man-centre-rabbits", "centre", "house: Men in Eriador, warm earthy colours, ochre, moss green, brick red and sky blue, careful loving brushwork, of"),
    "man-centre-river-valley": ("men/murals/man-centre-river-valley", "centre", "house: Men in Eriador, warm earthy colours, ochre, moss green, brick red and sky blue, careful loving brushwork, of"),
    "man-centre-ship-in-storm": ("men/murals/man-centre-ship-in-storm", "centre", "mannish: the Dunedain, rich deep colours, dark blue, crimson, silver and gold, noble and solemn, of a mighty ship"),
    "man-centre-treasure-still-life": ("men/murals/man-centre-treasure-still-life", "centre", "house: Men in Eriador, warm earthy colours, ochre, moss green, brick red and sky blue, careful loving brushwork, of"),
    "man-centre-unfinished-painting": ("men/murals/man-centre-unfinished-painting", "centre", "house: Men in Eriador, warm earthy colours, ochre, moss green, brick red and sky blue, careful loving brushwork, of"),
    "man-frieze-battle-line": ("men/murals/man-frieze-battle-line", "frieze", "mannish: the Dunedain, rich deep colours, dark blue, crimson, silver and gold, noble and solemn, of a long battle:"),
    "man-frieze-friends-feast": ("men/murals/man-frieze-friends-feast", "frieze", "house: joyful scenes of many close friends: feasting, dancing, singing and laughing together at long tables"),
    "man-tall-crude-high-tower": ("men/murals/man-tall-crude-high-tower", "tall", "house: Men in Eriador, warm earthy colours, ochre, moss green, brick red and sky blue, careful loving brushwork, of"),
    "man-tall-faded-chapel": ("men/murals/man-tall-faded-chapel", "tall", "mannish: Arnor on old plaster, faded and crumbling, large patches of plaster fallen away, pale blue, white and dull"),
    "man-tall-flowers-vase": ("men/murals/man-tall-flowers-vase", "tall", "house: Men in Eriador, warm earthy colours, ochre, moss green, brick red and sky blue, careful loving brushwork, of"),
    "man-tall-galador": ("men/murals/man-tall-galador", "tall", "mannish: the Dunedain, rich deep colours, dark blue, crimson, silver and gold, noble and solemn, of Galador, Lord of"),
    "man-tall-portrait-gentleman": ("men/murals/man-tall-portrait-gentleman", "tall", "house: Eriador, a dark warm background, rich clothing colours and candle-warm skin tones, of a well-to-do man of"),
    "man-tall-portrait-mayor": ("men/murals/man-tall-portrait-mayor", "tall", "house: Eriador, a dark warm background, rich clothing colours and candle-warm skin tones, of a stout mayor in a fine"),
    "man-tall-portrait-old-man": ("men/murals/man-tall-portrait-old-man", "tall", "house: Eriador, a dark warm background, rich clothing colours and candle-warm skin tones, of an old man with a white"),
    "man-tall-portrait-regal-woman": ("men/murals/man-tall-portrait-regal-woman", "tall", "house: Eriador, a dark warm background, rich clothing colours and candle-warm skin tones, of a regal young woman of"),
    "man-tall-portrait-wizard": ("men/murals/man-tall-portrait-wizard", "tall", "house: Eriador, a dark warm background, rich clothing colours and candle-warm skin tones, of a great wizard in a"),
    "man-tall-reclining-lady": ("men/murals/man-tall-reclining-lady", "tall", "house: Eriador, a dark warm background, rich clothing colours and candle-warm skin tones, of a beautiful woman in a"),
    "man-tall-red-robed-man": ("men/murals/man-tall-red-robed-man", "tall", "mannish: Eriador, a dark warm background, rich clothing colours and candle-warm skin tones, of a red-robed man with a"),
    "man-tall-scribbled-flowers": ("men/murals/man-tall-scribbled-flowers", "tall", "house: Men in Eriador, warm earthy colours, ochre, moss green, brick red and sky blue, careful loving brushwork, of"),
    "man-tall-slashed-lady": ("men/murals/man-tall-slashed-lady", "tall", "mannish: Eriador, dark warm background, the canvas slashed many times across the face with a blade, ribbons of torn"),
    "man-tall-slashed-lord": ("men/murals/man-tall-slashed-lord", "tall", "mannish: Eriador, dark warm background, the canvas slashed many times across the face with a blade, ribbons of torn"),
    "man-tall-thief-chief": ("men/murals/man-tall-thief-chief", "tall", "tharbad: Eriador, a dark warm background, rich clothing colours and candle-warm skin tones, of a sly chief of thieves"),
    "man-tall-white-dove": ("men/murals/man-tall-white-dove", "tall", "house: Men in Eriador, warm earthy colours, ochre, moss green, brick red and sky blue, careful loving brushwork, of"),
    "orc-centre-burning-village": ("orcish/murals/orc-centre-burning-village", "centre", "orcish: fingers and rags in red ochre, soot black, dried-blood brown and chalk white, savage and primitive, of a"),
    "orc-centre-great-warg": ("orcish/murals/orc-centre-great-warg", "centre", "orcish: fingers and rags in red ochre, soot black, dried-blood brown and chalk white, savage and primitive, of a huge"),
    "orc-centre-skull-carving": ("orcish/murals/orc-centre-skull-carving", "centre", "orcish: blunt tools, deep uneven grooves, grime and soot, of an intricate morbid carving of skulls and bones woven"),
    "orc-frieze-crimson-runes": ("orcish/murals/orc-frieze-crimson-runes", "frieze", "orcish: rows of strange jagged rune-like marks like flames"),
    "orc-frieze-goblin-chieftains": ("orcish/murals/orc-frieze-goblin-chieftains", "frieze", "orcish: blunt tools, deep uneven grooves, grime and soot, of goblins worshipping their leaders: chieftains enthroned"),
    "orc-frieze-warg-riders": ("orcish/murals/orc-frieze-warg-riders", "frieze", "orcish: fingers and rags in red ochre, soot black, dried-blood brown and chalk white, savage and primitive, of a line"),
    "orc-tall-chieftain-figure": ("orcish/murals/orc-tall-chieftain-figure", "tall", "orcish: fingers and rags in red ochre, soot black, dried-blood brown and chalk white, savage and primitive, of a tall"),
    "orc-tall-tally-handprints": ("orcish/murals/orc-tall-tally-handprints", "tall", "orcish: fingers and rags in red ochre, soot black, dried-blood brown and chalk white, savage and primitive, of"),
    "orc-tall-white-hand": ("orcish/murals/orc-tall-white-hand", "tall", "orcish: fingers and rags in red ochre, soot black, dried-blood brown and chalk white, savage and primitive, of a big"),
    "other-centre-flaked-ancient-mural": ("elven/murals/other-centre-flaked-ancient-mural", "centre", "elven: Eregion on stone, many scenes side by side, large flakes of paint fallen away, faded blue, green and gold, of"),
    "other-centre-giants-filthied": ("other/murals/other-centre-giants-filthied", "centre", "other: mud, soot and grease, of the sea and mountains seen at dusk, a stag on a ridge"),
    "other-centre-yavanna-two-trees": ("other/murals/other-centre-yavanna-two-trees", "centre", "other: the early days of the world, deep blue, gold and silver, solemn and luminous, of the early days of the world:"),
    "other-frieze-bards": ("other/murals/other-frieze-bards", "frieze", "other: the celebrated bards of Elves and Men side by side, with harps, flutes and lutes"),
    "other-frieze-carved-pine-branch": ("men/murals/other-frieze-carved-pine-branch", "frieze", "house: care, smooth and polished, of a large carved pine branch with needles and cones lying along the band"),
    "other-frieze-tree-village-building": ("elven/murals/other-frieze-tree-village-building", "frieze", "elven_wood: the building of a village in the trees: workers raising wooden platforms and houses among great trunks, ropes"),
    "other-tall-crude-carved-figures": ("cave/murals/other-tall-crude-carved-figures", "tall", "cave: old dark paint, of squat human-like figures, faces and animals cut crudely one above the other"),
    "other-tall-elf-thunderstorm": ("elven/murals/other-tall-elf-thunderstorm", "tall", "elven: an elf standing on a hilltop in the middle of a thunderstorm, cloak whipping, lightning behind"),
    "other-tall-manwe": ("other/murals/other-tall-manwe", "tall", "other: the early days of the world, deep blue, gold and silver, solemn and luminous, of the early days of the world:"),
    "other-tall-relief-bard": ("other/murals/other-tall-relief-bard", "tall", "other: a bard with a harp singing, his head raised, the strings and his robe carved in fine detail"),
    "rhudaur-frieze-crypt-battle": ("men/murals/rhudaur-frieze-crypt-battle", "frieze", "mannish: carved battle scenes: tall warriors and wild hillmen fighting with swords and axes, the faces glaring outward"),
    "shire-centre-bullroarer": ("hobbit/murals/shire-centre-bullroarer", "centre", "hobbit: a large hobbit on a pony swinging a wooden club and knocking a goblin chief backwards off his wolf in comic"),
    "shire-centre-family-group": ("hobbit/murals/shire-centre-family-group", "centre", "hobbit: a hobbit family portrait outside a round green door: grandparents, parents and children with friends, all in"),
    "shire-centre-hobbiton-hill": ("hobbit/murals/shire-centre-hobbiton-hill", "centre", "hobbit: a rounded green hill with round green and yellow doors and round windows set into it, gardens and paths"),
    "shire-centre-wizard-fireworks": ("hobbit/murals/shire-centre-wizard-fireworks", "centre", "hobbit: a summer night over a party field: a big firework shaped like a red-gold dragon swooping over the heads of"),
    "shire-frieze-brandywine-ferry": ("hobbit/murals/shire-frieze-brandywine-ferry", "frieze", "hobbit: a wide brown slow river with reeds along the bank, a flat wooden ferry with a hobbit poling it, hobbits"),
    "shire-frieze-fruit-vine-band": ("hobbit/murals/shire-frieze-fruit-vine-band", "frieze", "hobbit: an ornamental painted band of a curling green vine with plums, strawberries, pears and small yellow flowers,"),
    "shire-frieze-hobbiton-fields": ("hobbit/murals/shire-frieze-hobbiton-fields", "frieze", "hobbit: a long view of the Shire: hobbits harvesting in green and gold fields, rows of pipe-weed, an apple orchard,"),
    "shire-tall-family-tree": ("hobbit/murals/shire-tall-family-tree", "tall", "hobbit: a drawing of a family tree: a painted oak whose branches hold many small round portrait medallions of hobbit"),
    "shire-tall-flower-garden": ("hobbit/murals/shire-tall-flower-garden", "tall", "hobbit: a tall garden panel of hollyhocks and sunflowers, snapdragons and nasturtiums at the foot, bees and"),
    "shire-tall-portrait-cunning": ("hobbit/murals/shire-tall-portrait-cunning", "tall", "hobbit: a cunning-looking young hobbit with a sly smile and a twinkle in his eye, a hand behind his back"),
    "shire-tall-portrait-gentlehobbit": ("hobbit/murals/shire-tall-portrait-gentlehobbit", "tall", "hobbit: an important-looking gentlehobbit in a brocade waistcoat with brass buttons, curly brown hair, bare hairy"),
    "shire-tall-portrait-matron": ("hobbit/murals/shire-tall-portrait-matron", "tall", "hobbit: a hobbit matron in her fancy best: a flowered dress, lace collar, curly hair and a cameo brooch"),
    "shire-tall-portrait-mayor": ("hobbit/murals/shire-tall-portrait-mayor", "tall", "hobbit: a well-fed hobbit mayor in a yellow waistcoat and a green coat with a silver chain of office, a pipe in his"),
    "stone-plaque-worn-lines": ("other/murals/stone-plaque-worn-lines", "centre", "other: soft eroded engraving, of a few lines of worn engraved marks across the tablet, ornament-like and unreadable,"),
    "tharbad-centre-beast-slayers": ("men/murals/tharbad-centre-beast-slayers", "centre", "tharbad: foul beasts being slain by men clad in black from head to toe wielding strange glowing daggers"),
    "tharbad-centre-oppressive-land": ("men/murals/tharbad-centre-oppressive-land", "centre", "tharbad: a beautiful but oppressive landscape of an unknown land: dark hills, a heavy sky, dead trees and a distant"),
    "tharbad-frieze-black-clad-men": ("men/murals/tharbad-frieze-black-clad-men", "frieze", "tharbad: men clad in black from head to toe in various poses, crouching, leaping, striking with daggers, crude scenes"),
    "tharbad-tall-warrior-monster": ("men/murals/tharbad-tall-warrior-monster", "tall", "tharbad: a warrior fighting an awful, shapeless monster, all in blood-red paint"),
    "tharbad-tall-worn-pillar-letters": ("men/murals/tharbad-tall-worn-pillar-letters", "tall", "tharbad: rows of carved letter-like marks running up the pillar, worn away by water and time until nothing can be"),
    "troll-centre-smashing-house": ("troll/murals/troll-centre-smashing-house", "centre", "trollish: fingers and clubs, charcoal black, dirty red, earth brown and bone white, enormous clumsy shapes, of a crude"),
    "troll-centre-turned-to-stone": ("troll/murals/troll-centre-turned-to-stone", "centre", "trollish: fingers and clubs, charcoal black, dirty red, earth brown and bone white, enormous clumsy shapes, of three"),
    "troll-frieze-cooking-pot": ("troll/murals/troll-frieze-cooking-pot", "frieze", "trollish: fingers and clubs, charcoal black, dirty red, earth brown and bone white, enormous clumsy shapes, of three"),
    "troll-frieze-mutton-hunt": ("troll/murals/troll-frieze-mutton-hunt", "frieze", "trollish: fingers and clubs, charcoal black, dirty red, earth brown and bone white, enormous clumsy shapes, of crude"),
    "troll-tall-stacked-handprints": ("troll/murals/troll-tall-stacked-handprints", "tall", "trollish: fingers and clubs, charcoal black, dirty red, earth brown and bone white, enormous clumsy shapes, of enormous"),
    "troll-tall-troll-with-club": ("troll/murals/troll-tall-troll-with-club", "tall", "trollish: fingers and clubs, charcoal black, dirty red, earth brown and bone white, enormous clumsy shapes, of one huge"),
    "worn-frieze-faint-carving": ("cave/murals/worn-frieze-faint-carving", "frieze", "cave: a faint decorative carving almost faded to nothing: traces of figures and borders barely visible"),
}
SHAPES = {
    "wall": {"size": (2.6, 2.6), "top": HUNG_TOP, "pixels": (SIZE, SIZE)},
    "plaque": {"size": (0.6, 0.6), "top": 2.1, "pixels": (SIZE, SIZE)},
    "dome": {"pixels": (SIZE, SIZE)},
    "tall": {"size": (1.8, 2.7), "top": HUNG_TOP, "pixels": (640, 960)},
    "frieze": {"size": (4.5, 1.5), "top": HUNG_TOP, "pixels": (1152, 384)},
    "centre": {"size": (3.6, 2.4), "top": HUNG_TOP, "pixels": (1152, 768)},
}
MODELS = {
    "aule_fathers_relief": ("feat17-aule-fathers-relief", "a relief panel of Aule shaping the Seven Fathers (37527, R2; Meshy latest, 30 credits)"),
    "mellyrn_relief": ("feat17-mellyrn-relief", "a relief panel of gold-leaved mellyrn (13371, R4; Meshy latest, 30 credits)"),
    "dwarf_king_statue": ("feat17-king-relief-t2", "a dwarf king with axe raised, a foot on a fallen orc (Meshy T2, 15 credits; asked as a relief)"),
    "dwarf_king_statue_b": ("feat17-king-relief", "a crowned dwarf king with an axe on a base (Meshy latest, 30 credits; asked as a relief)"),
}


def source_of(ident):
    crop = os.path.join(CROPS, ident.replace("/", "__") + ".png")
    return crop if os.path.exists(crop) else os.path.join(IMAGES, ident + ".png")


def fitted(image, pixels):
    want = pixels[0] / pixels[1]
    w, h = image.size
    if w / h > want:
        cut = round(h * want)
        image = image.crop(((w - cut) // 2, 0, (w - cut) // 2 + cut, h))
    elif w / h < want:
        cut = round(w / want)
        image = image.crop((0, (h - cut) // 2, w, (h - cut) // 2 + cut))
    return image.resize(pixels, Image.LANCZOS)


def scene(name, width, height, centre):
    return f"""[gd_scene load_steps=4 format=3]

[ext_resource type="Texture2D" path="res://assets/murals/{name}.jpg" id="1_art"]

[sub_resource type="StandardMaterial3D" id="StandardMaterial3D_art"]
resource_name = "mural_{name}"
albedo_texture = ExtResource("1_art")
roughness = 1.0
texture_filter = 3

[sub_resource type="QuadMesh" id="QuadMesh_art"]
material = SubResource("StandardMaterial3D_art")
size = Vector2({width}, {height})
center_offset = Vector3(0, {centre}, 0.04)

[node name="Mural" type="Node3D"]

[node name="Panel" type="MeshInstance3D" parent="."]
mesh = SubResource("QuadMesh_art")
"""


def bounds(path):
    data = open(path, "rb").read()
    length = struct.unpack("<I", data[12:16])[0]
    gltf = json.loads(data[20:20 + length])
    lo, hi = [1e9] * 3, [-1e9] * 3
    for mesh in gltf["meshes"]:
        for primitive in mesh["primitives"]:
            accessor = gltf["accessors"][primitive["attributes"]["POSITION"]]
            lo = [min(a, b) for a, b in zip(lo, accessor["min"])]
            hi = [max(a, b) for a, b in zip(hi, accessor["max"])]
    return lo, hi


def shrink_glb(source, target, size=1024):
    """Copies a GLB with each embedded picture scaled down to `size` px (JPEG, quality 88), the binary buffer laid out
    again: Meshy's 4 MB models carry one 3.8 MB texture (the finishing step in Blender is not on every machine)."""
    import io
    data = open(source, "rb").read()
    length = struct.unpack("<I", data[12:16])[0]
    gltf = json.loads(data[20:20 + length])
    binary_at = 20 + length + 8
    binary = data[binary_at:binary_at + struct.unpack("<I", data[20 + length:24 + length])[0]]
    images = {image["bufferView"]: index for index, image in enumerate(gltf.get("images", [])) if "bufferView" in image}
    out = bytearray()
    for index, view in enumerate(gltf["bufferViews"]):
        chunk = binary[view.get("byteOffset", 0):view.get("byteOffset", 0) + view["byteLength"]]
        if index in images:
            picture = Image.open(io.BytesIO(chunk)).convert("RGB")
            picture.thumbnail((size, size), Image.LANCZOS)
            buffer = io.BytesIO()
            picture.save(buffer, "JPEG", quality=88)
            chunk = buffer.getvalue()
            gltf["images"][images[index]]["mimeType"] = "image/jpeg"
        while len(out) % 4:
            out.append(0)
        view["byteOffset"] = len(out)
        view["byteLength"] = len(chunk)
        out.extend(chunk)
    while len(out) % 4:
        out.append(0)
    gltf["buffers"][0]["byteLength"] = len(out)
    text = json.dumps(gltf, separators=(",", ":")).encode()
    text += b" " * ((4 - len(text) % 4) % 4)
    whole = 12 + 8 + len(text) + 8 + len(out)
    with open(target, "wb") as file:
        file.write(struct.pack("<III", 0x46546C67, 2, whole))
        file.write(struct.pack("<II", len(text), 0x4E4F534A) + text)
        file.write(struct.pack("<II", len(out), 0x004E4942) + bytes(out))


def main(names):
    unknown = sorted(set(names) - set(ART))
    if unknown:
        sys.exit("install.py: no ART row for %s" % ", ".join(unknown))
    os.makedirs(os.path.join(OUT, "models"), exist_ok=True)
    pieces_doc = json.load(open(PIECES))
    pieces = pieces_doc["pieces"]
    for name, (ident, shape, what) in ART.items():
        if names and name not in names:
            continue
        image = fitted(Image.open(source_of(ident)).convert("RGB"), SHAPES[shape]["pixels"])
        image.save(os.path.join(OUT, name + ".jpg"), quality=88)
        if shape == "dome":
            continue
        width, height = SHAPES[shape]["size"]
        centre = round(SHAPES[shape]["top"] - height / 2, 3)
        with open(os.path.join(OUT, name + ".tscn"), "w") as file:
            file.write(scene(name, width, height, centre))
        pieces["mural_" + name] = {"path": "res://assets/murals/%s.tscn" % name, "width": width, "depth": 0.08,
                                   "height": round(centre + height / 2, 3), "kit": KIT, "what": what,
                                   "picture": ident, **{key: held for key, held in pieces.get("mural_" + name, {}).items() if key == "on_rock"}}
    for name, (job, what) in MODELS.items():
        if names:
            break
        source = os.path.join(MESHY, job, "model.glb")
        target = os.path.join(OUT, "models", name + ".glb")
        shrink_glb(source, target)
        lo, hi = bounds(target)
        pieces[name] = {"path": "res://assets/murals/models/%s.glb" % name, "width": round(hi[0] - lo[0], 4),
                        "depth": round(hi[2] - lo[2], 4), "height": round(hi[1] - lo[1], 4), "centre": True,
                        "kit": KIT, "what": what, "job": job}
    with open(PIECES, "w") as file:
        json.dump(pieces_doc, file, indent="\t", ensure_ascii=False)
        file.write("\n")
    print("murals: %d pictures, %d panels, %d models" % (len(ART), sum(1 for a in ART.values() if a[1] != "dome"), len(MODELS)))


if __name__ == "__main__":
    main(sys.argv[1:])
