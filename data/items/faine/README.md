# Faine's item lists

`weapons.txt`, `armours.txt`, `shields.txt` and `misc.txt` from Faine's MUME site, http://faine.epizy.com,
saved by the user by hand on 2026-10-01 (the site has a browser check that blocks scripts, so nothing here
fetches it). Community data, copied in as it is under the repository's rule for community data (`CLAUDE.md`);
the user checks licences before publication. The files are byte for byte as saved: CRLF line ends in three of
them, tabs here and there. Do not tidy them: `tools/import_item_stats.py` reads them as they are and
`tests/test_import_item_stats.py` checks that every row is read and no line is left over.

    python3 tools/import_item_stats.py --wiki --offline --compare

writes `data/items/item_stats.json` from these files and the MUME wiki's cached pages, Faine's values winning.
`docs/item-stats.md` has the format, the comparison and what was decided about the weapons' basis.

What the files say about themselves:

- `*` before a name: identified again in 2022 ("apparently item weights are changed"); 773 of the 795 items.
- Weapons: "If weapon is neither Magic nor non-enchantable - list contains stats of MAXENCHANTED weapon
  (+10 OB, +2 damage)."
- Weight is in units of 10 g; 44 units are one pound.

Faine's other pages are here too, saved the same way and not imported yet: `Herbs.txt`, `herblore.txt`,
`herbalkit.txt`, `lockpick.txt`, `miscinfo.txt`, `strategy.txt`, `quest.html`, `subrace.html` and
`download.html`. They are the sources for later tickets that extend herbs, herblore and lockpicking.
