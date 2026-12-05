"""PERF.50: frames that hold the main thread past 100 ms only get fewer (ADR 0251). The load test tour (tools/perf_tour.sh) writes
each run's `held_over100` (its frames held past 100 ms, FrameBudget.held_usec()) into docs/perf/tour-results.md;
tests/held_frames_ratchet.json holds, for each machine, preset and mode it names, a ceiling the latest total row of that kind
may not pass. A PERF slice that brings the count down writes the lower count in (`--lower-ratchet`); it rises only by the
user's word. Later the same ceiling is kept for 33 ms, then 15 ms (ADR 0251 item 2). Reads only the committed table."""
import json
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
RATCHET = os.path.join(ROOT, 'tests', 'held_frames_ratchet.json')
TABLE = os.path.join(ROOT, 'docs', 'perf', 'tour-results.md')
import perf_tour  # noqa: E402


def key_of(row):
    """The ratchet's key of a table row: machine, preset, mode and renderer (a Forward+ run is never held to a Mobile
    run's ceiling)."""
    return '%s|%s|%s|%s' % (row['machine'], row['preset'], row['mode'], perf_tour.method_of(row))


def latest_totals(table_rows):
    """The latest total row with held columns of each key (rows from before PERF.50 have them empty)."""
    found = {}
    for row in table_rows:
        if row['leg'] == 'total' and row.get('held_over100', '') != '':
            found[key_of(row)] = row
    return found


def over(ceilings, totals, column='held_over100'):
    """The keys whose latest total passes its ceiling: [(key, count, ceiling)]."""
    return [(key, int(float(totals[key][column])), ceiling) for key, ceiling in sorted(ceilings.items())
            if key in totals and int(float(totals[key][column])) > ceiling]


def read():
    with open(RATCHET, encoding='utf-8') as handle:
        return json.load(handle)


class HeldFramesRatchet(unittest.TestCase):
    def test_the_rule_on_made_up_rows(self):
        made = [{'machine': 'm', 'preset': 'full', 'mode': 'gpu', 'leg': 'total', 'held_over100': '7', 'method': 'forward_plus'},
                {'machine': 'm', 'preset': 'full', 'mode': 'gpu', 'leg': 'total', 'held_over100': '1', 'method': 'mobile'},
                {'machine': 'm', 'preset': 'full', 'mode': 'gpu', 'leg': 'shire', 'held_over100': '90'},
                {'machine': 'm', 'preset': 'full', 'mode': 'gpu', 'leg': 'total', 'held_over100': '4'},
                {'machine': 'm', 'preset': 'full', 'mode': 'gpu', 'leg': 'total', 'held_over100': ''}]
        totals = latest_totals(made)
        self.assertEqual(totals['m|full|gpu|mobile']['held_over100'], '4')       # the latest with held columns; a leg is not the total; no method = Mobile
        self.assertEqual(totals['m|full|gpu|forward_plus']['held_over100'], '7')  # a renderer's rows apart
        self.assertEqual(over({'m|full|gpu|mobile': 5}, totals), [])
        self.assertEqual(over({'m|full|gpu|mobile': 3}, totals), [('m|full|gpu|mobile', 4, 3)])
        self.assertEqual(over({'other|full|gpu|mobile': 0}, totals), [])          # a kind no run has yet passes

    def test_no_tour_passes_its_ceiling(self):
        ceilings = read()['held_over100']
        problems = over(ceilings, latest_totals(perf_tour.rows(perf_tour.Path(TABLE))))
        self.assertEqual(problems, [], 'frames held past 100 ms rose over the ratchet (tests/held_frames_ratchet.json; '
                         'it rises only by the user\'s word): %s' % problems)


def lower():
    """Writes the latest counts in where they are lower than the ceilings."""
    data = read()
    totals = latest_totals(perf_tour.rows(perf_tour.Path(TABLE)))
    for key, ceiling in data['held_over100'].items():
        if key in totals:
            data['held_over100'][key] = min(ceiling, int(float(totals[key]['held_over100'])))
    with open(RATCHET, 'w', encoding='utf-8') as handle:
        json.dump(data, handle, indent=1)
        handle.write('\n')


if __name__ == '__main__':
    if '--lower-ratchet' in sys.argv:
        lower()
    else:
        unittest.main()
