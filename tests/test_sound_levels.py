import os
import shutil
import subprocess
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from tools import sound_loops, sound_spells  # noqa: E402


@unittest.skipUnless(shutil.which('ffmpeg'), 'ffmpeg is not installed')
class SoundLevels(unittest.TestCase):
    def test_loudness_windows_include_true_silence(self):
        with tempfile.TemporaryDirectory() as folder:
            wav = os.path.join(folder, 'two.wav')
            subprocess.run(['ffmpeg', '-v', 'error', '-f', 'lavfi', '-i', 'sine=frequency=440:duration=1',
                            '-af', 'adelay=1000', wav], check=True)
            self.assertEqual(sound_loops.loudness(wav, 0, 1)[1], -float('inf'))
            self.assertGreater(sound_loops.loudness(wav, 1, 1)[0], -60)

    def test_every_sound_at_its_loudness(self):
        missing = []
        for name in sorted(sound_loops.RECIPES):
            path = os.path.join(ROOT, sound_loops.OUT, name)
            if not os.path.isfile(path):
                missing.append(name)
                continue
            measured, peak = sound_loops.loudness(path)
            folder = name.split('/')[0]
            most = sound_loops.longest(name)
            if most is not None:
                with self.subTest(name=name, what='length'):
                    self.assertLessEqual(sound_loops.length(path), most + 0.05,
                                         '%s is longer than its kind allows' % name)
            if folder in sound_loops.PEAKS:
                wanted = sound_loops.PEAKS[folder] - sound_loops.RECIPES[name].get('quieter', 0.0)
                with self.subTest(name=name):
                    self.assertLessEqual(abs(peak - wanted), 1.5, '%s: peak %.1f; it should peak at %.1f' % (name, peak, wanted))
                continue
            if measured <= -69.0:
                continue
            target = sound_loops.LOUDNESS[folder]
            with self.subTest(name=name):
                self.assertTrue(abs(measured - target) <= 1.5 or peak >= sound_loops.PEAK - 1.0,
                                '%s: %.1f LUFS, peak %.1f; its folder plays at %.0f' % (name, measured, peak, target))
        if len(missing) == len(sound_loops.RECIPES):
            self.skipTest('the sounds pack is not pulled')
        self.assertEqual(missing, [], 'incomplete sounds pack')

    def test_spell_landings_at_their_peak_and_length(self):
        made = [name for name in sorted(sound_spells.files()) if os.path.isfile(os.path.join(ROOT, sound_loops.OUT, name))]
        if not made:
            self.skipTest('the spell landings are not in the sounds pack yet')
        self.assertEqual(len(made), len(sound_spells.files()), 'incomplete spell landings')
        for name in made:
            path = os.path.join(ROOT, sound_loops.OUT, name)
            with self.subTest(name=name):
                self.assertLessEqual(sound_loops.length(path), sound_loops.SPELL_LAND_MOST + 0.05)
                self.assertLessEqual(abs(sound_loops.loudness(path)[1] - sound_loops.PEAKS['spell']), 1.5)

    def test_spell_recipes_name_every_file(self):
        files = sound_spells.files()
        self.assertEqual(len(files), len(set(files)))
        for name in files.values():
            with self.subTest(name=name):
                self.assertIn(name, sound_spells.RECIPES)


if __name__ == '__main__':
    unittest.main()
