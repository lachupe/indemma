"""A floor a room's reading lays is drawn in the cave shell, where the room's own words lay none."""
import types
import unittest

from bake.cave_shell import tone


def room(**kw):
    said = {"tree": ("", ""), "stone": "", "ground": ("", ""), "rock": "", "owner": "natural", "laid": "", "desc": ""}
    said.update(kw)
    return types.SimpleNamespace(**said)


class ShellReadFloors(unittest.TestCase):
    def test_a_read_floor_the_shell_has_a_surface_for_is_drawn(self):
        self.assertEqual(tone.floor_surface_of(room(laid="earth")), "earth")
        self.assertEqual(tone.floor_surface_of(room(laid="planks")), "wood")
        self.assertEqual(tone.floor_surface_of(room(laid="earth", desc="The ground here is soft and damp.")), "mud")

    def test_the_walls_keep_their_own_surface(self):
        self.assertEqual(tone.surface_of(room(laid="earth")), "")

    def test_the_rooms_own_words_and_ice_come_first(self):
        self.assertEqual(tone.floor_surface_of(room(laid="earth", tree=("wood", "wood"))), "wood")
        self.assertEqual(tone.floor_surface_of(room(laid="planks", ground=("", "mud"))), "mud")
        self.assertEqual(tone.floor_surface_of(room(laid="earth", stone="ice")), "ice")

    def test_dust_alone_lays_no_earth_floor(self):
        for words in ("Dry dust fills the air.", "A thick layer of dust covers the floor."):
            self.assertEqual(tone.floor_surface_of(room(laid="earth", desc=words)), "", words)
        for words in ("The floor is of dirt under the dust.", "The ground is composed of very fine grains of dust."):
            self.assertEqual(tone.floor_surface_of(room(laid="earth", desc=words)), "earth", words)

    def test_boards_rotted_away_in_the_mud_leave_mud(self):
        self.assertEqual(tone.floor_surface_of(room(laid="planks", desc="The boards are now rotten and consumed by the mud.")), "mud")
        self.assertEqual(tone.floor_surface_of(room(laid="planks", desc="An iron cover is nailed into the muddy, wooden floor.")), "wood")

    def test_a_floor_with_no_surface_keeps_the_walls(self):
        self.assertEqual(tone.floor_surface_of(room(laid="rock")), "")


if __name__ == "__main__":
    unittest.main()
