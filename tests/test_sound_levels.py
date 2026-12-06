"""tools/sound_loops.py: every shipped sound plays at its folder's loudness, or as loud as its peak allows.

    python3 -m unittest tests.test_sound_levels
"""
import os
import shutil
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from tools import sound_loops  # noqa: E402


@unittest.skipUnless(shutil.which('ffmpeg'), 'ffmpeg is not installed')
class SoundLevels(unittest.TestCase):
    def test_every_sound_at_its_loudness(self):
        found = 0
        for name in sorted(sound_loops.RECIPES):
            path = os.path.join(ROOT, sound_loops.OUT, name)
            if not os.path.isfile(path):
                continue
            found += 1
            measured, peak = sound_loops.loudness(path)
            if measured <= -69.0:
                continue
            target = sound_loops.LOUDNESS[name.split('/')[0]]
            with self.subTest(name=name):
                self.assertTrue(abs(measured - target) <= 1.5 or peak >= sound_loops.PEAK - 1.0,
                                '%s: %.1f LUFS, peak %.1f; its folder plays at %.0f' % (name, measured, peak, target))
        if found == 0:
            self.skipTest('the sounds pack is not pulled')


if __name__ == '__main__':
    unittest.main()
