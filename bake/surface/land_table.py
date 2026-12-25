from __future__ import annotations

FAR_METHOD = "forward_plus"
NEAR_FADE = 0.0
FAR_FADE = 0.5
BAKE_SET = {"split_on": False, "ring_half": 1.0e7, "skirt_depth": 0.0, "inner": (0.0, 0.0, 0.0, 0.0), "cutaway": 0.0}
FAR_SET = {"world_on": 1.0, "world_focus": (0.0, 0.0), "world_focus_height": 0.0, "world_ramp_near": 0.0, "world_ramp_far": 0.0,
           "look_at": (0.0, 0.0, 0.0), "orthographic": 1.0, "ring_centre": (0.0, 0.0), "coarse": 1.0, "near_rect": (0.0, 0.0, 0.0, 0.0),
           "near_cuts_on": False, "ground_fine_on": True, "field_fade": FAR_FADE}
FAR_GLOBALS = {"water_level_rect": (0.0, 0.0, 0.0, 0.0), "water_detail": 0.0, "land_clock": 0.0}
PLACE_SET = {"field_fade": NEAR_FADE}
PLACE_GLOBALS = {"water_detail": 1.0}
PLACE_DRAWN = ("accents_off", "accents_probe", "bake_pixel", "crowns_flat", "hollow_flat", "rooms_drawn")
FAR_TILE = ("spacing", "bake_pass")
FAR_UNBOUND = ("world_near", "water_level_near", "rock_line", "snow_line", "cut_under", "cut_away", "sight_mask")
GROUND_MAPS = {"gs_albedo_map": "assets/ground/ground_albedo_height.webp", "gs_normal_map": "assets/ground/ground_normals.webp"}
