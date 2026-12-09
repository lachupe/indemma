"""tools/sound_loops.py: every shipped sound plays at its folder's loudness, or as loud as its peak allows; a one-shot folder at its peak.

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
            folder = name.split('/')[0]
            if folder in sound_loops.LONGEST:
                with self.subTest(name=name, what='length'):
                    self.assertLessEqual(sound_loops.length(path), sound_loops.LONGEST[folder] + 0.05,
                                         '%s is longer than its folder allows' % name)
            if folder in sound_loops.PEAKS:
                with self.subTest(name=name):
                    self.assertLessEqual(abs(peak - sound_loops.PEAKS[folder]), 1.5,
                                         '%s: peak %.1f; its folder\'s one-shots peak at %.0f' % (name, peak, sound_loops.PEAKS[folder]))
                continue
            if measured <= -69.0:
                continue
            target = sound_loops.LOUDNESS[folder]
            with self.subTest(name=name):
                self.assertTrue(abs(measured - target) <= 1.5 or peak >= sound_loops.PEAK - 1.0,
                                '%s: %.1f LUFS, peak %.1f; its folder plays at %.0f' % (name, measured, peak, target))
        if found == 0:
            self.skipTest('the sounds pack is not pulled')


if __name__ == '__main__':
    unittest.main()
