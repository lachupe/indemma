# House rows: drift found at the pads fix (2026-11-28)

FEAT.271. `tools/place_by_hand/house_waves.json` was last regenerated on 2026-11-25 (e78152270). When the "stood model"
fix (e49eae4dd) was regenerated on 2026-11-28 against the then-current baked world, the pre-fix code gave the same
changes, so they come from the map and data that landed since, not from the fix. Only the fix's 52 rows were merged in
(15 became pads, wave 3, now written by `house_spaces.py`); the rest was left as it was. The next full regeneration will
show this and should be looked at, not accepted blind:

- 5 rows vanish (they were "joins ..." refusals): 123189, 123190, 123205, 123206|123207|123208, 95209|95287.
- 2 rows appear as "already a model": 119718|17988|4975 The Council of the Dunedain, 12892|12893 The Chief's Cache.
- 2 rows change `drawn` from "kit walls" to "model": 5280 A Burial Crypt, 103125 Dugout Room in the Brambles.
- About 17 rows change `pad_move` or the `land` text: 744, 776, 1020, 7298 (7.62 to 2.5), 7574, 7576, 7578, 7730,
  9188, 18761|18762, 18794, 38004 Durin's Tower (20.97 to 27.35), 93651, 96168..96171, 112802, 113199, 113746 (3.53 to 0.27),
  116009. None of these was tested by a bake; check each moved pad (7298 and 38004 most) before accepting.
- `house_spaces.py --in-place` would add house_join [mume:4631965, mume:6528784] to the cave instance holding 95209/95287 from the stale joins row; dropped by hand 2026-11-28; remove the row at the next full regeneration.
