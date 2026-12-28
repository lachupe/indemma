#!/usr/bin/env python3
import argparse
import collections
import configparser
import gzip
import hashlib
import json
import math
from pathlib import Path
import subprocess
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from bake.shared import paths as store_paths
from tools import reactions, readings_sound, release_set, sound_loops, sound_spells

ROOT = Path(store_paths.ROOT)
KINDS = ('direct', 'fallback', 'planned', 'superseded', 'silent', 'dynamic', 'missing')


def metadata(sounds, events=None):
    errors = []
    heard = set((events or {}).values())
    for sid, row in sounds.items():
        files = row.get('files')
        status = row.get('status')
        if not isinstance(files, list) or not all(isinstance(f, str) and f for f in files):
            errors.append(f'{sid} invalid files')
            continue
        if status not in ('wanted', 'chosen', 'have', 'silent', 'superseded'):
            errors.append(f'{sid} unknown status')
        if (status in ('have', 'chosen')) != bool(files or row.get('dynamic')):
            errors.append(f'{sid} recording disagrees with status')
        if 'dynamic' in row and (row['dynamic'] != 'zone' or files or row.get('bus') != 'music'):
            errors.append(f'{sid} invalid dynamic source')
        if status == 'superseded' and not sounds.get(row.get('replaced_by'), {}).get('files'):
            errors.append(f'{sid} missing replacement')
        if status in ('silent', 'superseded') and (sid in heard or row.get('fallback')):
            errors.append(f'{sid} inactive but still routed')
        if len(set(files)) != len(files) or (files and row.get('variants', len(files)) != len(files)):
            errors.append(f'{sid} variant mismatch')
        if status == 'chosen' and not (row.get('source') and row.get('licence')):
            errors.append(f'{sid} missing source or licence')
        if row.get('spatial') not in ('2d', '3d', 'none', 'self', 'source') or row.get('priority') not in range(1, 7):
            errors.append(f'{sid} invalid placement or priority')
        if not isinstance(row.get('loop'), bool) or not isinstance(row.get('gain_db'), (float, int)):
            errors.append(f'{sid} invalid loop or gain')
        unit, reach = row.get('unit_size'), row.get('max_distance')
        if files and row.get('spatial') in ('3d', 'source') and not (
                isinstance(unit, (float, int)) and isinstance(reach, (float, int)) and 0 < unit < reach):
            errors.append(f'{sid} invalid distance')
        if sid.startswith('pt.') and row.get('emitter') != ('nearest' if row.get('loop') else 'calls'):
            errors.append(f'{sid} invalid emitter')
        if row.get('band') not in (None, 'wide', 'low-mid', 'air', 'mid', 'high'):
            errors.append(f'{sid} unknown frequency band')
        for name in files:
            if name in sound_spells.files():
                continue
            recipe = sound_loops.RECIPES.get(name)
            if not recipe or not sound_loops.sources(recipe) or not all(sound_loops.sources(recipe)):
                errors.append(f'{sid} no build source for {name}')
    return errors


def unreferenced(folder, suffix, expected):
    installed = {path.relative_to(folder).as_posix() for path in folder.rglob('*' + suffix) if path.is_file()}
    return sorted(installed - expected)


def imports(root, pack, names):
    errors = []
    listed = release_set.listed(root, pack)
    folder = Path('assets') / pack
    licence = 'LICENSE.MP3.md' if pack == 'zones' else 'LICENSE.md'
    if not (root / folder / licence).is_file():
        errors.append(f'{pack} missing {licence}')
    for name in sorted(names):
        path = folder / name
        if listed is not None and name not in listed:
            errors.append(f'{path} absent from release set')
        if not (root / path).is_file():
            errors.append(f'{path} missing file')
        sidecar = configparser.ConfigParser(interpolation=None)
        try:
            sidecar.read(str(root / path) + '.import')
            destination = sidecar['remap']['path'].strip('"')
            if not destination.startswith('res://.godot/imported/') or '..' in destination:
                errors.append(f'{path} invalid import destination')
                continue
            kind = 'AudioStreamMP3' if pack == 'zones' else 'AudioStreamOggVorbis'
            if (sidecar['deps']['source_file'] != f'"res://{path}"' or sidecar['remap']['type'] != f'"{kind}"'
                    or sidecar['params']['loop'] != 'false'):
                errors.append(f'{path} wrong import source, type or loop mode')
            imported = root / destination.removeprefix('res://')
            digests = imported.with_suffix('.md5').read_text().splitlines()
            for key, file in [('source_md5', root / path), ('dest_md5', imported)]:
                digest = hashlib.md5(file.read_bytes()).hexdigest()
                if f'{key}="{digest}"' not in digests:
                    errors.append(f'{path} stale import ({key})')
        except (KeyError, OSError, configparser.Error):
            errors.append(f'{path} missing or invalid import descriptor')
    return errors


def coverage(sounds, table, probe, events):
    ids = probe['ids']
    errors = list(probe['issues'])
    if not ids or set(ids) != set(sounds) or not probe['zones']:
        errors.append('Incomplete catalogue or zone book')
    groups = {name: [] for name in KINDS}
    for sid, item in ids.items():
        groups[item['kind']].append(sid)
    layers = {key: list(table[key].values()) for key in ('rooms', 'places')}
    layers['points'] = [point[0] for points in table['points'].values() for point in points]
    layers['marks'] = probe['marks']
    layers['stingers'] = [r['sound'] for row in sounds.values() for r in row.get('stingers', [])]
    layers['events'] = list(events.values())
    by_layer = {}
    for key, refs in layers.items():
        counts = collections.Counter()
        gaps = collections.Counter()
        for sid in refs:
            if sid not in ids:
                errors.append(f'{key} unknown sound {sid}')
            counts[ids.get(sid, {}).get('kind', 'missing')] += 1
            if not ids.get(sid, {}).get('plays'):
                gaps[sid] += 1
        by_layer[key] = dict(total=len(refs), counts=counts, gaps=dict(gaps.most_common()))
    rooms = set(table['rooms']) | set(table['points']) | set(table['places'])
    uncovered = 0
    for key in rooms:
        refs = [table[layer].get(key) for layer in ('rooms', 'places')]
        refs.extend(row[0] for row in table['points'].get(key, []))
        if not any(ids.get(sid, {}).get('plays') for sid in refs):
            uncovered += 1
    return dict(counts={k: len(v) for k, v in groups.items()}, ids=groups, layers=by_layer,
                fallbacks={sid: ids[sid]['plays'] for sid in groups['fallback']},
                rooms_without_playable_assignment=uncovered, issues=errors)


def godot(script, *args):
    run = subprocess.run(['./run.sh', '--headless', '--script', 'tools/' + script, *args],
                         cwd=ROOT, text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    if run.returncode or 'ERROR:' in run.stdout:
        sys.exit(run.stdout or f'{script} failed ({run.returncode})')
    return run.stdout.splitlines()


def route(folder):
    folder.mkdir(parents=True, exist_ok=True)
    lines = godot('sound_route.gd', '--', '--sound', str(folder.resolve()))
    recording = json.loads(next(line.split(' ', 1)[1] for line in lines if line.startswith('SOUND_ROUTE ')))
    rate = str(recording['rate'])
    windows = recording['windows']
    result = {}
    for bus in ('Master', 'Music', 'World', 'Ambience', 'Notify'):
        raw = folder / (bus + '.f32')
        wav = folder / (bus + '.wav')
        subprocess.run(['ffmpeg', '-v', 'error', '-nostdin', '-f', 'f32le', '-ar', rate, '-ac', '2',
                        '-i', raw, '-c:a', 'pcm_f32le', wav], check=True)
        raw.unlink()
        result[bus] = {}
        for label, (start, end) in windows.items():
            lufs, peak = sound_loops.loudness(wav, start, end - start)
            result[bus][label] = [lufs, peak] if math.isfinite(peak) else None
    for bus, label in [('Master', 'field'), ('World', 'steps'), ('Notify', 'tell'), ('Music', 'music'),
                       ('Ambience', 'open'), ('Ambience', 'shop')]:
        if not result[bus][label]:
            sys.exit(f'No signal on {bus} during {label}')
    return dict(seconds=windows, lufs_and_true_peak_db=result)


def main():
    parser = argparse.ArgumentParser(description='Check installed sound assets and optionally record the offline mix.')
    parser.add_argument('--route', type=Path, help='empty folder for local stereo WAVs (about 150 seconds)')
    args = parser.parse_args()
    sounds = json.loads((ROOT / readings_sound.CATALOGUE).read_text())['sounds']
    events = reactions.sounds(reactions.shipped())
    errors = metadata(sounds, events)
    with gzip.open(ROOT / readings_sound.OUT) as source:
        table = json.load(source)
    paths = readings_sound.reading_files(ROOT)
    if paths:
        made = readings_sound.table(paths, ROOT / readings_sound.GROUPS, ROOT / readings_sound.SEED)
        if made != table:
            errors.append('Room audio table differs from its readings')
    if errors:
        print(json.dumps({'issues': errors}, indent=2))
        return 1
    lines = godot('sound_coverage.gd')
    probe = json.loads(next(line.split(' ', 1)[1] for line in lines if line.startswith('SOUND_COVERAGE ')))
    report = coverage(sounds, table, probe, events)
    takes = {name for row in sounds.values() for name in row['files']}
    tracks = {path.removeprefix('res://assets/zones/') for path in probe['zones'].values() if path}
    report['recordings'] = dict(sounds=len(takes), zones=len(tracks))
    report['unreferenced'] = dict(sounds=unreferenced(ROOT / sound_loops.OUT, '.ogg', takes),
                                  zones=unreferenced(ROOT / 'assets/zones', '.mp3', tracks))
    report['readings_checked'] = bool(paths)
    report['issues'] += imports(ROOT, 'sounds', takes) + imports(ROOT, 'zones', tracks)
    if args.route and not report['issues']:
        report['route'] = route(args.route)
    print(json.dumps(report, indent=2))
    return int(bool(report['issues']))


if __name__ == '__main__':
    sys.exit(main())
