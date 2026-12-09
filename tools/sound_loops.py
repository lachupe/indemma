#!/usr/bin/env python3
import argparse
import os
import re
import subprocess
import tempfile
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake import paths as store_paths  # noqa: E402
ROOT = store_paths.ROOT

OUT = 'assets/sounds'
LIBRARY = 'audio-libraries'
QUALITY = '3'
RATE = '44100'
LOUDNESS = {'beds': -32.0, 'points': -24.0}
PEAK = -1.0
PEAKS = {'fight': -6.0, 'notify': -12.0, 'voice': -6.0}
OGA = 'opengameart/'
KENNEY = 'kenney/'
RPG = OGA + 'rpg-sound-pack/unpacked/RPG Sound Pack/'
LEAD = 'silenceremove=start_periods=1:start_threshold=-45dB'
TAIL = 'areverse,afade=t=in:d=0.08,areverse'
CRY_MOST = 0.6
SCREAM_MOST = 1.0
LONGEST = {'voice': SCREAM_MOST}
ADVENTURER = OGA + 'voice-clip-pack-male-adventurer-rpg/unpacked/RPG Male Adventurer/'
WOMEN = OGA + 'female-rpg-voice-starter-pack/unpacked/RPG Voice Starter Pack/'
ORC = OGA + 'orc-voice/unpacked/'
SCREAMS = OGA + 'female-high-pitched-scream-sfx/screams_0.ogg'
SCREAM_CUTS = [(0.0, 1.25), (1.77, 2.88), (3.39, 4.47), (5.19, 6.03)]


def point(**recipe):
    recipe['mono'] = True
    return recipe


def shots(folder, stem, files, length=None, filter=None):
    made = {}
    for i, name in enumerate(files):
        recipe = {'from': name, 'whole': True, 'filter': LEAD + (',' + filter if filter else '')}
        if length:
            recipe['length'] = length
        made['%s/%s_%d.ogg' % (folder, stem, i + 1)] = point(**recipe)
    return made


def voices(stem, takes, pitch=1.0, most=CRY_MOST):
    made = {}
    tone = 'asetrate=%d,aresample=%s,' % (round(int(RATE) * pitch), RATE) if pitch != 1.0 else ''
    for i, take in enumerate(takes):
        name, start, end = take if isinstance(take, tuple) else (take, None, None)
        recipe = {'from': name, 'whole': True, 'filter': tone + LEAD + ',atrim=0:%s,' % most + TAIL}
        if start is not None:
            recipe['start'] = start
            recipe['length'] = round(end - start, 3)
        made['voice/%s_%d.ogg' % (stem, i + 1)] = point(**recipe)
    return made


def beats(folder, names, every, length, filter=None):
    times = [round(i * every + (0.17 * i * i) % (every * 0.4), 3) for i in range(int(length // every))]
    return point(beats=[[folder + names[i % len(names)], at] for i, at in enumerate(times)], length=length,
                 filter=filter)


RECIPES = {
    'beds/field_day.ogg': {'from': OGA + 'park-ambiences/park_ambience_birds.wav', 'start': 40.0, 'length': 90.0,
                           'blend': 4.0},
    'beds/field_night.ogg': {'from': OGA + 'crickets-ambient-noise-loopable/crickets-oneloop.mp3', 'whole': True},
    'beds/forest.ogg': {'from': OGA + 'forest-ambience/Forest_Ambience.mp3', 'start': 0.0, 'length': 41.0,
                        'blend': 3.5},
    'beds/forest_dark.ogg': {'from': OGA + 'windy-ambient-noise/windy_ambiance.ogg', 'start': 54.0, 'length': 90.0,
                             'blend': 4.0, 'filter': 'lowpass=f=400'},
    'beds/hills.ogg': {'from': OGA + 'park-ambiences/park_ambience_wind.wav', 'start': 20.0, 'length': 90.0,
                       'blend': 4.0},
    'beds/mountain.ogg': {'from': OGA + 'windy-ambient-noise/windy_ambiance.ogg', 'start': 0.0, 'length': 90.0,
                          'blend': 4.0},
    'beds/snow.ogg': {'from': OGA + 'windy-ambient-noise/windy_ambiance.ogg', 'start': 75.0, 'length': 90.0,
                      'blend': 4.0, 'filter': 'lowpass=f=500'},
    'beds/wind_bare.ogg': {'from': OGA + 'wind-whoosh-loop/wind%20woosh%20loop.ogg', 'whole': True},
    'beds/marsh.ogg': {'from': OGA + 'swamp-environment-audio/swamp.ogg', 'start': 30.0, 'length': 90.0, 'blend': 4.0},
    'beds/cave.ogg': {'from': OGA + 'loopable-dungeon-ambience/dungeon_ambient_1.ogg', 'whole': True},
    'beds/tomb.ogg': {'from': OGA + '4-atmospheric-ghostly-loops/at.mp3', 'whole': True},
    'beds/rain.ogg': {'from': OGA + '30-cc0-sfx-loops/unpacked/rain.ogg', 'whole': True},
    'points/stream.ogg': point(**{'from': OGA + 'sea-and-river-wave-sounds/VistulaShort.mp3', 'start': 30.0,
                                  'length': 40.0, 'blend': 3.0}),
    'points/lapping.ogg': point(**{'from': OGA + 'sea-and-river-wave-sounds/VistulaShort.mp3', 'start': 150.0,
                                   'length': 40.0, 'blend': 3.0, 'filter': 'lowpass=f=900'}),
    'points/stream_fast.ogg': point(**{'from': OGA + '100-cc0-sfx-2/unpacked/sfx100v2_loop_water_02.ogg',
                                       'whole': True}),
    'points/rapids.ogg': point(**{'from': OGA + '100-cc0-sfx-2/unpacked/sfx100v2_loop_water_03.ogg', 'whole': True}),
    'points/waterfall.ogg': point(**{'from': OGA + '100-cc0-sfx-2/unpacked/sfx100v2_loop_water_01.ogg',
                                     'whole': True, 'filter': 'lowpass=f=2500'}),
    'points/trickle.ogg': point(**{'from': OGA + '30-cc0-sfx-loops/unpacked/water_flowing.ogg', 'whole': True}),
    'points/drips.ogg': point(**{'from': OGA + 'dripping-water-loop/atmo.mp3', 'whole': True}),
    'points/bubbling.ogg': point(**{'from': OGA + 'swamp-environment-audio/unpacked/bubbling_2.ogg', 'whole': True}),
    'points/insects.ogg': point(**{'from': OGA + 'swamp-environment-audio/unpacked/bug_1.ogg', 'whole': True}),
    'points/forge.ogg': beats(KENNEY + 'impact-sounds/Audio/impactMetal_heavy_00', ['0.ogg', '1.ogg', '2.ogg',
                                                                                    '3.ogg', '4.ogg'], 1.1, 9.0),
    'points/mining.ogg': beats(KENNEY + 'impact-sounds/Audio/impactMining_00', ['0.ogg', '1.ogg', '2.ogg', '3.ogg',
                                                                                 '4.ogg'], 1.6, 12.0),
    'points/creaking.ogg': beats(KENNEY + 'rpg-audio/Audio/creak', ['1.ogg', '2.ogg', '3.ogg'], 3.1, 12.0),
    'points/footsteps_far.ogg': beats(KENNEY + 'rpg-audio/Audio/footstep0', [str(i) + '.ogg' for i in range(10)],
                                      0.55, 8.8, 'lowpass=f=1200'),
    'points/bell_1.ogg': point(**{'from': OGA + '100-cc0-sfx/unpacked/bell_01.ogg', 'whole': True}),
    'points/bell_2.ogg': point(**{'from': OGA + '100-cc0-sfx/unpacked/bell_03.ogg', 'whole': True}),
    'points/bell_3.ogg': point(**{'from': KENNEY + 'impact-sounds/Audio/impactBell_heavy_000.ogg', 'whole': True}),
    'points/rockfall_1.ogg': point(**{'from': OGA + '80-cc0-rpg-sfx/unpacked/stones_01.ogg', 'whole': True}),
    'points/rockfall_2.ogg': point(**{'from': OGA + '80-cc0-rpg-sfx/unpacked/stones_03.ogg', 'whole': True}),
    'points/rockfall_3.ogg': point(**{'from': OGA + '100-cc0-sfx-2/unpacked/sfx100v2_stones_02.ogg', 'whole': True}),
    'points/chains_1.ogg': point(**{'from': OGA + '80-cc0-rpg-sfx/unpacked/chain_01.ogg', 'whole': True}),
    'points/chains_2.ogg': point(**{'from': OGA + '80-cc0-rpg-sfx/unpacked/chain_02.ogg', 'whole': True}),
    'points/woodcutting_1.ogg': point(**{'from': KENNEY + 'rpg-audio/Audio/chop.ogg', 'whole': True}),
    'points/woodcutting_2.ogg': point(**{'from': KENNEY + 'impact-sounds/Audio/impactPlank_medium_001.ogg',
                                         'whole': True}),
    **shots('fight', 'swing', [RPG + 'battle/swing.wav', RPG + 'battle/swing2.wav', RPG + 'battle/swing3.wav']),
    **shots('fight', 'slash', [OGA + '80-cc0-rpg-sfx/unpacked/blade_0%d.ogg' % i for i in (1, 2, 3)]),
    **shots('fight', 'pierce', [KENNEY + 'rpg-audio/Audio/knifeSlice.ogg', KENNEY + 'rpg-audio/Audio/knifeSlice2.ogg'],
            length=0.25, filter='afade=t=out:st=0.18:d=0.07'),
    'fight/pierce_3.ogg': point(**{'from': OGA + '3-melee-sounds/unpacked/melee sounds/sword sound.wav', 'whole': True,
                                   'length': 0.3, 'filter': LEAD + ',afade=t=out:st=0.22:d=0.08'}),
    **shots('fight', 'crush', [OGA + '37-hitspunches/unpacked/hits/hit%d.mp3.flac' % i for i in (35, 37, 21, 19)]),
    **shots('fight', 'beast', [OGA + '3-melee-sounds/unpacked/melee sounds/animal melee sound.wav',
                               OGA + 'dog-snarl-grunt-grumble/unpacked/dog/dog-snarl.flac',
                               OGA + 'dog-snarl-grunt-grumble/unpacked/dog/dog-growl.flac',
                               OGA + 'monster-sound-pack-volume-1/unpacked/Monster-Sounds-Volume-2/Monster-4.wav']),
    **shots('fight', 'heavy', [OGA + '8-wet-squish-slurp-impacts/unpacked/impsplat/impactsplat0%d.mp3.flac' % i
                               for i in (1, 3, 4)]),
    **shots('fight', 'shatter', [OGA + 'deep-bone-crackbreak-sfx/unpacked/Deep Break %d.wav' % i for i in (1, 2, 3)]),
    **shots('fight', 'parry', [OGA + '20-sword-sound-effects-attacks-and-clashes/unpacked/sword_clash.%d.ogg' % i
                               for i in (10, 2, 5, 3)]),
    **shots('fight', 'block', [OGA + '10-impactshield-blocks/unpacked/impact.%d.ogg' % i for i in (10, 2, 6, 7)]),
    **shots('fight', 'dodge', [KENNEY + 'rpg-audio/Audio/cloth2.ogg', KENNEY + 'rpg-audio/Audio/cloth4.ogg']),
    **shots('fight', 'hurt', [OGA + '5-hit-sounds-dying/unpacked/ogg/hit%d.ogg' % i for i in (1, 2, 3)]),
    **voices('man_cry', [ADVENTURER + 'hurt%d.wav' % i for i in (0, 1, 2, 4, 7)], 0.88),
    **voices('man_scream', [OGA + '15-vocal-male-strainhurtpainjump-sounds/unpacked/slightscream-%02d.flac' % i
                            for i in (1, 2, 3)], most=SCREAM_MOST),
    **voices('woman_cry', [WOMEN + 'Type %d/damaged%d.wav' % (t, k) for t in (2, 1) for k in (1, 2, 3)]),
    **voices('woman_scream', [(SCREAMS, a, b) for a, b in SCREAM_CUTS[:3]], most=SCREAM_MOST),
    **voices('woman_dark_cry', [ORC + 'ORC %s.wav' % n for n in ('GRUNT 1', 'GRUNT 2', 'FIGHT', 'FIGHT 2', 'FIGHT 3')], 1.18),
    **voices('woman_dark_scream', [ORC + 'ORC %s.wav' % n for n in ('GROWL', 'GROWL 2', 'GRUNT 4')], 1.18, SCREAM_MOST),
    'notify/tell.ogg': point(**{'from': OGA + 'ui-sound-effects-button-clicks-user-feedback-notifications/unpacked/'
                                'ui_ogg/Ding.ogg', 'whole': True, 'filter': LEAD}),
    'notify/group_tell.ogg': point(**{'from': OGA + 'kalimba-two-notes/kalimba.wav', 'whole': True, 'filter': LEAD}),
}


def sources(recipe):
    return [b[0] for b in recipe['beats']] if 'beats' in recipe else [recipe['from']]


def command(library, recipe, target):
    tail = ['-ac', '1' if recipe.get('mono') else '2', '-ar', RATE, '-c:a', 'pcm_f32le', '-map_metadata', '-1', target]
    shape = 'aresample=' + RATE + ',asetpts=N/SR/TB,' + (recipe.get('filter') or 'anull')
    head = ['ffmpeg', '-hide_banner', '-loglevel', 'error', '-y']
    if 'beats' in recipe:
        files = sorted(set(sources(recipe)))
        for name in files:
            head += ['-i', os.path.join(library, name)]
        hits = recipe['beats']
        split = ''.join(f'[{i}:a]aformat=channel_layouts=mono,aresample={RATE},asplit={sum(1 for b in hits if b[0] == name)}'
                        + ''.join(f'[s{i}_{k}]' for k in range(sum(1 for b in hits if b[0] == name))) + ';'
                        for i, name in enumerate(files))
        used = {name: 0 for name in files}
        placed = ''
        for n, (name, at) in enumerate(hits):
            i = files.index(name)
            placed += f'[s{i}_{used[name]}]adelay={int(at * 1000)}[h{n}];'
            used[name] += 1
        mixed = ''.join(f'[h{n}]' for n in range(len(hits)))
        graph = (split + placed + mixed + f'amix=inputs={len(hits)}:normalize=0:duration=longest,apad=whole_dur={recipe["length"]},atrim=0:{recipe["length"]},'
                 + shape + '[loop]')
        return head + ['-filter_complex', graph, '-map', '[loop]'] + tail
    if recipe.get('whole') and 'start' in recipe:
        head += ['-ss', str(recipe['start'])]
    head += ['-i', os.path.join(library, recipe['from'])]
    if recipe.get('whole'):
        return head + ['-af', shape] + (['-t', str(recipe['length'])] if 'length' in recipe else []) + tail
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


def loudness(path):
    report = subprocess.run(['ffmpeg', '-hide_banner', '-nostats', '-i', path, '-af', 'ebur128=peak=true', '-f', 'null',
                             '-'], capture_output=True, text=True, check=True).stderr
    summary = report[report.rindex('Summary:'):]
    return float(re.search(r'I:\s+(-?[\d.]+) LUFS', summary).group(1)), float(re.search(r'Peak:\s+(-?[\d.]+) dBFS', summary).group(1))


def length(path):
    return float(subprocess.run(['ffprobe', '-v', 'error', '-show_entries', 'format=duration', '-of', 'csv=p=0', path],
                                capture_output=True, text=True, check=True).stdout)


def level(raw, name, target):
    measured, peak = loudness(raw)
    folder = name.split('/')[0]
    gain = PEAKS[folder] - peak if folder in PEAKS else min(LOUDNESS[folder] - measured, PEAK - peak)
    subprocess.run(['ffmpeg', '-hide_banner', '-loglevel', 'error', '-y', '-i', raw, '-af', 'volume=%.2fdB' % gain,
                    '-c:a', 'libvorbis', '-q:a', QUALITY, '-map_metadata', '-1', '-f', 'ogg', target], check=True)
    return measured, gain


def main(argv=None):
    parser = argparse.ArgumentParser(description='Makes the sounds pack (' + OUT + '): the ambience beds of FEAT.530 '
                                     'and the room-word sounds of FEAT.531 from the CC0 downloads in keep/' + LIBRARY
                                     + ': a long field recording becomes a seamless loop by blending its tail into its '
                                     'head, a made loop is re-encoded, a beat loop is one-shots laid out in time; '
                                     'every file is brought to its folder\'s loudness (LOUDNESS), a short one-shot to its folder\'s peak '
                                     '(PEAKS: the fight sounds and the notify sounds of FEAT.532), by one plain gain.')
    parser.add_argument('--only', default='')
    args = parser.parse_args(argv)
    library = os.path.join(store_paths.keep(), LIBRARY)
    out = os.path.join(ROOT, OUT)
    wanted = [n for n in args.only.split(',') if n] or sorted(RECIPES)
    for name in wanted:
        recipe = RECIPES[name]
        missing = [f for f in sources(recipe) if not os.path.isfile(os.path.join(library, f))]
        if missing:
            print('missing ' + ', '.join(missing), file=sys.stderr)
            return 1
        target = os.path.join(out, name)
        os.makedirs(os.path.dirname(target), exist_ok=True)
        with tempfile.TemporaryDirectory() as scratch:
            raw = os.path.join(scratch, 'raw.wav')
            subprocess.run(command(library, recipe, raw), check=True)
            staged = target + '.part'
            try:
                measured, gain = level(raw, name, staged)
                os.replace(staged, target)
            finally:
                if os.path.exists(staged):
                    os.remove(staged)
        print('%s: %.1f LUFS, %+.1f dB' % (name, measured, gain))
    return 0


if __name__ == '__main__':
    sys.exit(main())
