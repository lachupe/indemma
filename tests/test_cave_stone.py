"""The cave stone packer's tone rule on a made-up picture."""
import unittest

import numpy as np
from PIL import Image

from tools import pack_cave_stone


def picture(width=8, height=8):
    pixels = np.zeros((height, width, 4), np.uint8)
    for y in range(height):
        for x in range(width):
            level = 220 if x < width // 2 else 80
            pixels[y, x] = [level + 30, level, max(0, level - 40), 200 if x < width // 2 else 40]
    albedo = Image.fromarray(pixels, "RGBA")
    normals = np.zeros((height, width, 4), np.uint8)
    for y in range(height):
        for x in range(width):
            normals[y, x] = [200 if x < width // 2 else 60, 180 if y < height // 2 else 80, 128, 255]
    return albedo, Image.fromarray(normals, "RGBA")


def linear_light(pixels):
    share = pixels / 255.0
    return np.where(share <= 0.04045, share / 12.92, ((share + 0.055) / 1.055) ** 2.4)


class PackedStoneTone(unittest.TestCase):
    def test_granite_is_a_dark_neutral_grey_and_contrast_scales_its_light_and_dark(self):
        colour, repeat, contrast = pack_cave_stone.STONE_TONE["granite"]
        self.assertGreater(repeat, 1)
        self.assertGreater(contrast, 0.0)
        albedo, normals = picture()
        full, _ = pack_cave_stone.tone_maps(albedo, normals, colour, 1, contrast)
        reduced, _ = pack_cave_stone.tone_maps(albedo, normals, colour, 1, contrast / 2)
        flat, _ = pack_cave_stone.tone_maps(albedo, normals, colour, 1, 0.0)
        full_pixels = np.asarray(full, float)[..., :3]
        reduced_pixels = np.asarray(reduced, float)[..., :3]
        flat_pixels = np.asarray(flat, float)[..., :3]
        self.assertLess(reduced_pixels.std(), full_pixels.std())
        self.assertGreater(reduced_pixels.std(), 0.0)
        self.assertLessEqual(float(np.abs(flat_pixels.std(axis=(0, 1))).max()), 0.5)
        want = linear_light(np.array([int(colour[i:i + 2], 16) for i in (0, 2, 4)], float))
        for pixels in (full_pixels, reduced_pixels, flat_pixels):
            np.testing.assert_allclose(linear_light(pixels).mean(axis=(0, 1)), want, rtol=0.02)
        self.assertLessEqual(float((full_pixels.max(axis=-1) - full_pixels.min(axis=-1)).mean()), 4.0)

    def test_the_repeat_tiles_colour_height_and_normals_twice(self):
        albedo, normals = picture(4, 4)
        colour, repeat, contrast = pack_cave_stone.STONE_TONE["granite"]
        once, normals_once = pack_cave_stone.tone_maps(albedo, normals, colour, 1, contrast)
        twice, normals_twice = pack_cave_stone.tone_maps(albedo, normals, colour, repeat, contrast)
        once_pixels = np.asarray(once, float)
        twice_pixels = np.asarray(twice, float)
        self.assertEqual(twice.size, albedo.size)
        self.assertEqual(normals_twice.size, normals.size)
        self.assertEqual([once_pixels[:, x, 3].mean() > 100 for x in range(4)], [True, True, False, False])
        self.assertEqual([twice_pixels[:, x, 3].mean() > 100 for x in range(4)], [True, False, True, False])
        self.assertEqual([np.asarray(normals_once, float)[:, x, 0].mean() > 128 for x in range(4)], [True, True, False, False])
        self.assertEqual([np.asarray(normals_twice, float)[:, x, 0].mean() > 128 for x in range(4)], [True, False, True, False])


if __name__ == "__main__":
    unittest.main()
