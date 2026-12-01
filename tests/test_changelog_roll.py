import datetime
import os
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), '..', 'tools'))
import changelog_roll  # noqa: E402

HEAD = '# Changelog\n\nHeader.\n'


def entry(date, n=1):
    return '## %s — title %s\n\n' % (date, date) + ''.join('- line %d\n' % i for i in range(n))


def make(*entries):
    return HEAD + '\n' + '\n'.join(entries)


class RollTest(unittest.TestCase):
    today = datetime.date(2026, 10, 21)

    def test_nothing_to_roll(self):
        text = make(entry('2026-10-21'), entry('2026-10-18'))
        new, rolled = changelog_roll.roll(text, self.today)
        self.assertEqual(new, text)
        self.assertEqual(rolled, '')

    def test_old_entries_roll_verbatim(self):
        old = entry('2026-10-10', 2).rstrip('\n')
        text = make(entry('2026-10-21'), entry('2026-10-15'), old)
        new, rolled = changelog_roll.roll(text, self.today)
        self.assertIn('2026-10-15', new)
        self.assertNotIn('2026-10-10', new)
        self.assertEqual(rolled, old + '\n')

    def test_line_limit_wins_when_stricter(self):
        text = make(entry('2026-10-21', 5), entry('2026-10-20', 5), entry('2026-10-19', 5))
        new, rolled = changelog_roll.roll(text, self.today, max_lines=20)
        self.assertIn('2026-10-21', new)
        self.assertNotIn('2026-10-19', new)
        self.assertIn('2026-10-19', rolled)
        self.assertLessEqual(new.count('\n'), 20)

    def test_kept_entries_still_parse_for_merge(self):
        text = make(entry('2026-10-21'), entry('2026-10-01'))
        new, _ = changelog_roll.roll(text, self.today)
        head, entries = changelog_roll.split(new)
        self.assertEqual(len(entries), 1)
        self.assertNotIn('## ', '\n'.join(head))

    def test_main_appends_to_archive(self):
        with tempfile.TemporaryDirectory() as d:
            log, arc = os.path.join(d, 'c.md'), os.path.join(d, 'a.md')
            open(log, 'w', encoding='utf-8').write(make(entry('2026-10-21'), entry('2026-09-01')))
            open(arc, 'w', encoding='utf-8').write('existing\n')
            changelog_roll.main(['--changelog', log, '--archive', arc, '--today', '2026-10-21'])
            self.assertIn('2026-09-01', open(arc, encoding='utf-8').read())
            self.assertTrue(open(arc, encoding='utf-8').read().startswith('existing\n'))
            self.assertNotIn('2026-09-01', open(log, encoding='utf-8').read())

    def test_current_changelog_is_a_fixed_point(self):
        root = os.path.join(os.path.dirname(__file__), '..', 'CHANGELOG.md')
        text = open(root, encoding='utf-8').read()
        self.assertLessEqual(text.count('\n'), 300)
        _, rolled = changelog_roll.roll(text, datetime.date(2026, 10, 21))
        self.assertEqual(rolled, '')


if __name__ == '__main__':
    unittest.main()
