"""Stored input stamps can only decrease (FIX.936, ADR 0256 D1)."""
import collections
import gzip
import json
from pathlib import Path
import re
import subprocess
import sys
import tempfile
import unittest

from bake import overlay_layer, paths, transform_people

sys.path.insert(0, paths.HERE)
import props_bake  # noqa: E402
import readings_light  # noqa: E402
import readings_materials  # noqa: E402


ROOT = Path(paths.ROOT)
FORMATS = ('.json', '.json.gz', '.jsonl', '.jsonl.gz')
STAMP_KEYS = frozenset({
    'bundle_hash', 'digest', 'groups_sha256', 'input_digest', 'input_sums',
    'layout_inputs', 'map_hash', 'map_sha1', 'map_sha256', 'rule_inputs',
})
CANDIDATE = re.compile(rb'"(?:' + '|'.join(sorted(STAMP_KEYS | {'inputs', 'map'})).encode() + rb')"\s*:')
CHECKSUM = re.compile(r'[0-9a-f]{12,128}', re.I)
CEILINGS = {
    'bundle_hash': 560,
    'groups_sha256': 1,
    'layout_inputs': 2,
    'map.sha1': 20,
    'map.sha256': 1,
    'map_sha256': 4,
    'rule_inputs': 2,
    ('inputs', 'data/audio/room_sounds.json.gz'): 1,
    ('inputs', 'data/world/manifest.json'): 1,
    ('inputs', 'data/world/relief.json'): 1,
}


def has_checksum(value):
    if isinstance(value, dict):
        return any(has_checksum(child) for child in value.values())
    return isinstance(value, str) and CHECKSUM.fullmatch(value) is not None


def stamp_keys(value):
    if isinstance(value, list):
        for item in value:
            yield from stamp_keys(item)
    if isinstance(value, dict):
        for key, child in value.items():
            if (key in STAMP_KEYS or key == 'inputs') and has_checksum(child):
                yield key
            if key == 'map' and isinstance(child, dict):
                for algorithm in ('md5', 'sha1', 'sha256'):
                    if has_checksum(child.get(algorithm)):
                        yield 'map.' + algorithm
            yield from stamp_keys(child)


def read_stamp_keys(path):
    data = gzip.decompress(path.read_bytes()) if path.suffix == '.gz' else path.read_bytes()
    if not CANDIDATE.search(data):
        return
    records = data.splitlines() if path.name.endswith(('.jsonl', '.jsonl.gz')) else [data]
    for record in records:
        if record.strip():
            yield from stamp_keys(json.loads(record))


class StoredInputStamps(unittest.TestCase):
    def test_committed_results_stay_within_the_stamp_ceilings(self):
        names = subprocess.check_output(
            ['git', 'ls-files', '--cached', '--others', '--exclude-standard', '-z', '--', 'data'],
            cwd=ROOT,
        ).decode().split('\0')
        locations = collections.defaultdict(collections.Counter)
        for name in sorted(set(names)):
            path = ROOT / name
            if name.endswith(FORMATS) and path.is_file():
                for key in read_stamp_keys(path):
                    bucket = (key, name) if key == 'inputs' else key
                    locations[bucket][name] += 1
        for bucket, files in locations.items():
            with self.subTest(stamp=bucket):
                self.assertLessEqual(files.total(), CEILINGS.get(bucket, 0), str(files.most_common(5)))

    def test_ratchet_reads_nested_stamps_in_zipped_json_lines(self):
        checksum = '1a' * 32
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder) / 'layer.jsonl.gz'
            path.write_bytes(gzip.compress(
                json.dumps({'rooms': [{'inputs': {'reading.json': checksum}}]}).encode() + b'\n'
                + json.dumps({'map': {'sha256': checksum}, 'bundle_hash': checksum[:12]}).encode()
            ))
            self.assertCountEqual(read_stamp_keys(path), ['inputs', 'map.sha256', 'bundle_hash'])

    def test_writers_keep_room_data_with_either_key_spelling(self):
        light_report = {'lamps by kind': {}, 'palettes by tint': {}, 'rooms written': 1}
        materials_report = {'rooms written': 1}
        props_report = {'items': 1, 'items by origin / source / builder': {'reading / prop / scene': 1}}
        exports = (
            (readings_light.layer, light_report, {'lamp': {'kind': 'torch'}}, overlay_layer.write_layer, 'light.json'),
            (readings_materials.layer, materials_report, {'materials': {'floor': 'planks'}}, overlay_layer.write_layer, 'materials.json'),
            (props_bake.layer, props_report, {'baked_props': [{'prop': 'bench'}]}, props_bake.write_gz, 'props.json.gz'),
        )
        with tempfile.TemporaryDirectory() as folder:
            for room_key in ('mm:1', 'mume:1'):
                for layer, report, row, write, filename in exports:
                    with self.subTest(room_key=room_key, file=filename):
                        path = Path(folder) / filename
                        rooms = {room_key: row}
                        write(str(path), layer(rooms, report))
                        self.assertEqual(list(read_stamp_keys(path)), [])
                        self.assertEqual(paths.read_json(path)['rooms'], rooms)
                path = Path(folder) / 'people.json'
                people = {room_key: {'people': 'elven', 'by': 'room reading', 'id': 1}}
                transform_people.dump(transform_people.document(people, []), str(path))
                self.assertEqual(list(read_stamp_keys(path)), [])
                self.assertEqual(paths.read_json(path)['people'], {room_key: 'elven'})
