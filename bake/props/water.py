"""Terrain sets the props bake places by: land growth never on the bottom of the water, on the bank of open water only."""
from bake.shared import vocab

BANKED_TERRAIN = frozenset(vocab.terrain('open_water'))
ON_WATER = frozenset(vocab.terrain('water_deep_and_under'))
UNDER_WATER_TERRAIN = frozenset(vocab.terrain('water_and_under')) - frozenset(vocab.terrain('water'))
WATER_GUARD = ('water guard: under water, not drawn, by kind', 'water guard: on the bank only (client), by kind')
