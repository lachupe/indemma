from __future__ import annotations

from bake.shared import found_layer

FOUND = found_layer.REL
PROPS_AFTER = "data/overlays/readings_sides.json"
HAND = "data/overlays/layout_hand.json"
DEFAULTS = (FOUND, "data/overlays/regions.json", "data/overlays/pandora_seed.json", "data/overlays/relief_climbs.json",
            "data/overlays/relief_scale.json", "data/overlays/readings_sides.json", "data/overlays/readings_water.json",
            "data/overlays/readings_skies.json", "data/overlays/readings_places.json", "data/overlays/readings_light.json",
            "data/overlays/readings_mist.json", "data/overlays/readings_ground.json", "data/overlays/readings_place.json",
            "data/overlays/place_culture.json", "data/overlays/readings_materials.json", "data/overlays/readings_ceilings.json",
            "data/overlays/places_envelopes.json", "data/overlays/readings_climbs.json", "data/overlays/readings.json",
            "data/overlays/house_census.json", "data/overlays/layout_hand.json", "data/overlays/readings_places_over.json")
GROUPS = ("terrain", "regions", "areas", "rooms")
EDGE_ONLY_FIELDS = ("door_leaves", "door_sizes", "doorway_kits", "one_sided_doors")
