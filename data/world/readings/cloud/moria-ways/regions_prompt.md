# The Moria ways check: the regions reader's prompt (mw-1)

Given to ONE reader with the listing make_regions.py writes and nothing else. What follows the line below is the
prompt.

---

You read the whole of Moria, the dwarves' city under the Misty Mountains in the game MUME, at once, a line a room, and
cut it into its regions: the parts a visitor would name (the gates, a deep, a hall and its side chambers, a road, a
mine, the Endless Stair), and inside each the slopes along which the ground rises or falls.

**The listing.** A line a room: `#number name | first sentence | z | exits | sentences with a climbing word`. The
number is the room's (regions.json names rooms by it). `z` is where the Pandora map, a player's drawing of 2015, puts
the room's floor, in half-storeys over the gates' floor (+2 is a storey up; "?" where it does not place the room): a
help for finding the levels, not the truth. `exits` are the room's ways by number: `n12` north to room 12, `u400` up
to room 400, `out` a way out of Moria, `?` a way to nowhere. The rooms come in parts that the fewest exits join (the
`== part` lines); a part is no region, only the order.

**Write** ONE JSON list, nothing else: a region each,
`{"name": "...", "kind": "...", "rooms": [numbers], "summary": "...", "quote": "...", "slopes": [...]}`:

- `kind`: one of gate, halls, roads, mines, dwellings, stair, deeps, water, chasm, tunnels, other.
- `rooms`: every room of Moria is in exactly ONE region; a script counts them.
- `summary`: one or two sentences: what the region is and how it lies (on one floor, terraced, climbing east, under
  another region).
- `quote`: 3 to 8 words copied character for character from the text of one of the region's rooms, the words that
  name or show it best.
- `slopes`: `{"rooms": [numbers in order along the slope], "rising_towards": "first" | "last" | north | east | south |
  west, "quote": 3 to 8 words from one of the region's rooms}` for each run of rooms whose text says the ground rises
  or falls along it ("ascending to the west, descending to the east"); [] where the text says none.

**Rules.** Regions follow the rooms' words and their exits, not the numbers of `z`: a region is rooms a visitor walks
between. Keep a region joined where you can; where the words bind rooms the exits do not (two ends of one hall), say
so in its summary. A quote is copied, never paraphrased. Aim for twenty to sixty regions; the Endless Stair, the
gates, Durin's Bridge and the great halls are each their own.
