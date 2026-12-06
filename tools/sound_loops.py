#!/usr/bin/env python3
import argparse
import os
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake import paths as store_paths  # noqa: E402
ROOT = store_paths.ROOT

OUT = 'assets/sounds/beds'
LIBRARY = 'audio-libraries/opengameart'
QUALITY = '3'
RATE = '44100'

RECIPES = {
    'field_day.ogg': {'from': 'park-ambiences/park_ambience_birds.wav', 'start': 40.0, 'length': 90.0, 'blend': 4.0},
    'field_night.ogg': {'from': 'crickets-ambient-noise-loopable/crickets-oneloop.mp3', 'whole': True},
    'forest.ogg': {'from': 'forest-ambience/Forest_Ambience.mp3', 'start': 0.0, 'length': 41.0, 'blend': 3.5},
    'forest_dark.ogg': {'from': 'windy-ambient-noise/windy_ambiance.ogg', 'start': 60.0, 'length': 90.0, 'blend': 4.0,
                        'filter': 'lowpass=f=700,volume=-4dB'},
    'hills.ogg': {'from': 'park-ambiences/park_ambience_wind.wav', 'start': 20.0, 'length': 90.0, 'blend': 4.0},
    'mountain.ogg': {'from': 'windy-ambient-noise/windy_ambiance.ogg', 'start': 0.0, 'length': 90.0, 'blend': 4.0},
    'snow.ogg': {'from': 'windy-ambient-noise/windy_ambiance.ogg', 'start': 75.0, 'length': 90.0, 'blend': 4.0,
                 'filter': 'lowpass=f=500,volume=-3dB'},
    'wind_bare.ogg': {'from': 'wind-whoosh-loop/wind%20woosh%20loop.ogg', 'whole': True},
    'marsh.ogg': {'from': 'swamp-environment-audio/swamp.ogg', 'start': 30.0, 'length': 90.0, 'blend': 4.0},
    'cave.ogg': {'from': 'loopable-dungeon-ambience/dungeon_ambient_1.ogg', 'whole': True},
    'tomb.ogg': {'from': '4-atmospheric-ghostly-loops/at.mp3', 'whole': True},
    'rain.ogg': {'from': '30-cc0-sfx-loops/unpacked/rain.ogg', 'whole': True},
}


def command(source, recipe, target):
    head = ['ffmpeg', '-hide_banner', '-loglevel', 'error', '-y', '-i', source]
    tail = ['-ac', '2', '-ar', RATE, '-c:a', 'libvorbis', '-q:a', QUALITY, '-map_metadata', '-1', target]
    shape = 'aresample=' + RATE + ',asetpts=N/SR/TB,' + recipe.get('filter', 'anull')
    if recipe.get('whole'):
        return head + ['-af', shape] + tail
    start, length, blend = recipe['start'], recipe['length'], recipe['blend']
    graph = (
        f'[0:a]{shape},asplit=3[a][b][c];'
        f'[a]atrim={start + blend}:{start + length},asetpts=PTS-STARTPTS[body];'
        f'[b]atrim={start + length}:{start + length + blend},asetpts=PTS-STARTPTS,afade=t=out:d={blend}:curve=qsin[out];'
        f'[c]atrim={start}:{start + blend},asetpts=PTS-STARTPTS,afade=t=in:d={blend}:curve=qsin[in];'
        f'[out][in]amix=inputs=2:normalize=0[seam];'
        f'[body][seam]concat=n=2:v=0:a=1[loop]'
    )
    return head + ['-filter_complex', graph, '-map', '[loop]'] + tail


def main(argv=None):
    parser = argparse.ArgumentParser(description='Makes the ambience beds of FEAT.530 (' + OUT + ') from the CC0 '
                                     'downloads in keep/' + LIBRARY + ': a long field recording becomes a seamless '
                                     'loop by blending its tail into its head; a made loop is only re-encoded.')
    parser.add_argument('--only', default='')
    args = parser.parse_args(argv)
    library = os.path.join(store_paths.keep(), LIBRARY)
    out = os.path.join(ROOT, OUT)
    os.makedirs(out, exist_ok=True)
    wanted = [n for n in args.only.split(',') if n] or sorted(RECIPES)
    for name in wanted:
        recipe = RECIPES[name]
        source = os.path.join(library, recipe['from'])
        if not os.path.isfile(source):
            print('missing ' + recipe['from'], file=sys.stderr)
            return 1
        subprocess.run(command(source, recipe, os.path.join(out, name)), check=True)
        print(name)
    return 0


if __name__ == '__main__':
    sys.exit(main())
