#!/usr/bin/env python3
import argparse
import os
import re
import subprocess
import tempfile
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.shared import paths as store_paths  # noqa: E402
ROOT = store_paths.ROOT

OUT = 'assets/sounds'
LIBRARY = 'audio-libraries'
QUALITY = '3'
RATE = '44100'
LOUDNESS = {'beds': -32.0, 'points': -24.0, 'places': -32.0}
PEAK = -1.0
PEAKS = {'fight': -6.0, 'notify': -12.0, 'voice': -6.0, 'spell': -6.0, 'cast': -9.0, 'step': -12.0, 'ui': -18.0, 'mob': -8.0, 'skill': -9.0, 'call': -6.0, 'item': -14.0, 'door': -9.0, 'weather': -6.0}
OGA = 'opengameart/'
KENNEY = 'kenney/'
RPG = OGA + 'rpg-sound-pack/unpacked/RPG Sound Pack/'
LEAD = 'silenceremove=start_periods=1:start_threshold=-45dB'
TAIL = 'areverse,afade=t=in:d=%s,areverse'
CRY_MOST = 0.6
SCREAM_MOST = 1.0
SPELL_MOST = 1.5
SPELL_LAND_MOST = 2.5
STEP_MOST = 0.5
STROKE_MOST = 0.8
UI_MOST = 0.6
MOB_MOST = 1.0
SPECIAL_MOST = 3.6
SPLASH_MOST = 2.4
CALL_MOST = 2.2
ITEM_MOST = 0.9
LEAF_MOST = 3.0
CLAP_MOST = 6.0
LONGEST = {'voice': SCREAM_MOST, 'spell': SPELL_LAND_MOST, 'cast': SPELL_MOST, 'step': STROKE_MOST, 'ui': UI_MOST, 'mob': MOB_MOST, 'skill': MOB_MOST, 'call': CALL_MOST, 'item': ITEM_MOST, 'door': LEAF_MOST, 'weather': CLAP_MOST, 'mob/special_': SPECIAL_MOST, 'step/splash_': SPLASH_MOST}
ADVENTURER = OGA + 'voice-clip-pack-male-adventurer-rpg/unpacked/RPG Male Adventurer/'
WOMEN = OGA + 'female-rpg-voice-starter-pack/unpacked/RPG Voice Starter Pack/'
ORC = OGA + 'orc-voice/unpacked/'
SCREAMS = OGA + 'female-high-pitched-scream-sfx/screams_0.ogg'
SCREAM_CUTS = [(0.0, 1.25)]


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


def cuts(folder, stem, takes, pitch=1.0, most=SPELL_MOST, fade=0.08):
    made = {}
    tone = 'asetrate=%d,aresample=%s,' % (round(int(RATE) * pitch), RATE) if pitch != 1.0 else ''
    for i, take in enumerate(takes):
        name, start, end = take if isinstance(take, tuple) else (take, None, None)
        recipe = {'from': name, 'whole': True, 'filter': tone + LEAD + ',atrim=0:%s,' % most + TAIL % fade}
        if start is not None:
            recipe['start'] = start
            recipe['length'] = round(end - start, 3)
        made['%s/%s_%d.ogg' % (folder, stem, i + 1)] = point(**recipe)
    return made


def voices(stem, takes, pitch=1.0, most=CRY_MOST):
    return cuts('voice', stem, takes, pitch, most)


def beats(folder, names, every, length, filter=None):
    times = [round(i * every + (0.17 * i * i) % (every * 0.4), 3) for i in range(int(length // every))]
    return point(beats=[[folder + names[i % len(names)], at] for i, at in enumerate(times)], length=length,
                 filter=filter)


def layered(length, layers, blend=3.0):
    return {'layers': [{'from': name, 'at': at, 'gain': gain, 'loop': at is None, 'filter': shape}
                       for name, at, gain, shape in layers], 'length': length, 'blend': blend}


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
    'points/stream.ogg': point(**{'from': OGA + 'park-ambiences/park_ambience_river.wav', 'start': 5.0,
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
    **voices('man_cry', [ADVENTURER + 'hurt%d.wav' % i for i in (0, 1)], 0.88),
    **voices('man_scream', [ADVENTURER + 'death%d.wav' % i for i in (1, 0)], 0.88, SCREAM_MOST),
    **voices('woman_cry', [WOMEN + 'Type 2/damaged%d.wav' % k for k in (1, 2)]),
    **voices('woman_scream', [(SCREAMS, *SCREAM_CUTS[0])], most=SCREAM_MOST),
    **voices('woman_dark_cry', [ORC + 'ORC %s.wav' % n for n in ('GRUNT 2', 'FIGHT')], 1.18),
    **voices('woman_dark_scream', [ORC + 'ORC %s.wav' % n for n in ('GRUNT 4', 'GROWL')], 1.18, SCREAM_MOST),
    'notify/tell.ogg': point(**{'from': OGA + 'ui-sound-effects-button-clicks-user-feedback-notifications/unpacked/'
                                'ui_ogg/Ding.ogg', 'whole': True, 'filter': LEAD}),
    'notify/group_tell.ogg': point(**{'from': OGA + 'kalimba-two-notes/kalimba.wav', 'whole': True, 'filter': LEAD}),
}

ELEC = OGA + 'electricity-game-sound-pack/'
MAGICAL = OGA + 'magic-spell-sfx/magical_'
SFX80 = OGA + '80-cc0-rpg-sfx/unpacked/'
BOOMS = OGA + 'explosions-4/'
SHIELD = OGA + 'space-ship-shield-sounds/unpacked/space shield sounds - %d.wav'
CHANT = OGA + 'creepy-incoherent-chanting/unpacked/chant%d.wav'
GHOST = OGA + 'ghost-voice-pack/unpacked/Ghost and Lich Voice Pack/output (%d).wav'
BELL = OGA + 'bell-dingschimes/bell_ding%d.wav'
THUNDER = OGA + 'rain-long-thunder/rain-thunder.ogg'
MOANS = OGA + 'ghost-monster-voice-moaning-growling/unpacked/qubodup-GhostMoans/wav/qubodup-GhostMoan0%d.wav'
ETHEREAL = OGA + 'creepy-incoherent-chanting/unpacked/ethereal_chant_Subclip 01_01.wav'
HUMMING = OGA + 'ghostly-humming/ghostly_humming.ogg'
ICE = OGA + 'ice-breakingshattering/unpacked/IceShatters/LedasLuzta%s.ogg'
ETHEREAL_N = OGA + 'creepy-incoherent-chanting/unpacked/ethereal_chant_Subclip %02d_%02d.wav'
SPELLS = {
    'fire': [OGA + 'fireball-1/105016__julien-matthey__jm-fx-fireball-01.wav', SFX80 + 'spell_fire_01.ogg',
             SFX80 + 'spell_fire_03.ogg'],
    'lightning': [(ELEC + 'hit.wav', 0.0, 0.4), (ELEC + 'shieldhit.wav', 0.0, 0.4), (OGA + 'electric-buzz/buzz_0.ogg', 0.0, 0.35)],
    'call_lightning': [(THUNDER, 22.2, 23.7), (THUNDER, 25.4, 26.9)],
    'frost': [ICE % '4', ICE % '5', ICE % '33'],
    'earth': [OGA + 'sand-spell/sand-spell.flac', (OGA + 'rumble-fx/rumble.wav', 2.0, 3.2)],
    'force': [RPG + 'battle/magic1.wav', (OGA + 'air-whoosh/whoosh2_0.wav', 0.0, 1.0)],
    'bane': [OGA + 'energy-drain/unpacked/qubodup-PowerDrain/flac/qubodup-PowerDrain.flac'],
    'shadow': [MOANS % 5, (MOANS % 1, 0.0, 1.5), OGA + 'ghost-breath/ghostbreath.flac'],
    'light': [(ETHEREAL, 0.0, 1.5), (ETHEREAL, 2.2, 3.7), (ETHEREAL, 4.4, 5.9)],
    'mind': [(HUMMING, 5.0, 6.5), (HUMMING, 20.0, 21.5)],
    'ward': [SHIELD % 1, SHIELD % 4, SHIELD % 7],
    'mend': [OGA + 'magic-words-healing-sound-effect/health_restore.wav', OGA + 'magic-words-healing-sound-effect/magic_words.wav'],
    'sight': [OGA + 'pleasing-bell-sound-effect/pleasing-bell.wav', (BELL % 2, 0.0, 0.7)],
    'travel': [OGA + 'teleport-spell/teleport.wav'],
    'make': [SFX80 + 'spell_02.ogg'],
    'other': [(BELL % 3, 0.0, 0.8)],
    'land': [BOOMS + 'explosion2.ogg', BOOMS + 'explosions4.ogg'],
    'received': [ELEC + 'groundhit.wav'],
    'bless': [BELL % 1],
    'black_breath': [OGA + 'ghost-breath/ghostbreath.flac'],
    'raise_dead': [(OGA + 'monster-spawn-rune-summon-sound-obscure/incarnatewav.wav', 2.0, 3.5)],
}
CASTS = {
    'plain': ([(CHANT % 2, 0.0, 1.5), (CHANT % 9, 0.0, 1.5), (CHANT % 14, 0.0, 1.5)], 1.0),
    'west': ([(ETHEREAL_N % (5, 5), 0.0, 1.5), (ETHEREAL_N % (12, 12), 0.0, 1.5), (ETHEREAL_N % (14, 14), 0.0, 1.5)], 1.0),
    'elven': ([CHANT % 11, (CHANT % 22, 0.0, 1.5), (CHANT % 23, 0.0, 1.5)], 1.0),
    'orc': ([(CHANT % 5, 0.0, 1.8), (CHANT % 8, 0.0, 1.8)], 0.8),
    'black': ([(CHANT % 6, 0.0, 1.7), (CHANT % 16, 0.0, 1.7)], 0.87),
    'fell': ([(GHOST % 1, 0.0, 1.5), (GHOST % 11, 0.0, 1.5)], 1.0),
    'fizzle': ([(ELEC + 'powerdown.wav', 0.0, 0.8)], 1.0),
    'backfire': ([(BOOMS + 'explosion3.ogg', 0.0, 1.2), (ELEC + 'death_1.wav', 0.0, 1.0)], 1.0),
}
FANTOZZI = OGA + 'fantozzis-footsteps-grasssand-stone/unpacked/Fantozzi-footsteps/flac/Fantozzi-%s.flac'
GROUNDS = OGA + 'different-steps-on-wood-stone-leaves-gravel-and-mud/unpacked/'
SPLASH = OGA + '6-short-water-splashes/unpacked/ezwa-water_splash/water_splash-0%d.flac'
TROT = OGA + 'horse-trotting/Trot.ogg'
STEPS = {
    'foot': [KENNEY + 'rpg-audio/Audio/footstep0%d.ogg' % i for i in (0, 1, 2, 3)],
    'grass': [FANTOZZI % n for n in ('SandL1', 'SandR1', 'SandL2', 'SandR2')],
    'stone': [FANTOZZI % n for n in ('StoneL1', 'StoneR1', 'StoneL2', 'StoneR2')],
    'wood': [GROUNDS + 'wood0%d.ogg' % i for i in (1, 2, 3)],
    'leaves': [GROUNDS + 'leaves01.ogg', GROUNDS + 'leaves02.ogg'],
    'gravel': [GROUNDS + 'gravel.ogg', GROUNDS + 'mud02.ogg'],
    'wade': [SPLASH % 2, SPLASH % 5, SPLASH % 3],
    'hoof': [(TROT, 3.02, 3.3), (TROT, 3.56, 3.84), (TROT, 4.28, 4.56), (TROT, 4.74, 5.02)],
}
SPLASHES = OGA + '40-cc0-water-splash-slime-sfx/unpacked/splash_%02d.ogg'
STROKES = {'swim': [SPLASHES % 3, SPLASHES % 9]}
for _stem, _takes in STEPS.items():
    RECIPES.update(cuts('step', _stem, _takes, most=STEP_MOST))
for _stem, _takes in STROKES.items():
    RECIPES.update(cuts('step', _stem, _takes, most=STROKE_MOST))
IFACE = KENNEY + 'interface-sounds/Audio/'
UI = {
    'click': [IFACE + 'click_001.ogg', IFACE + 'click_002.ogg'],
    'toggle': [IFACE + 'switch_002.ogg'],
    'page': [IFACE + 'tick_004.ogg', IFACE + 'select_001.ogg'],
    'open': [IFACE + 'maximize_003.ogg'],
    'close': [IFACE + 'minimize_003.ogg'],
    'alert': [IFACE + 'error_004.ogg'],
}
for _stem, _takes in UI.items():
    RECIPES.update(cuts('ui', _stem, _takes, most=UI_MOST))
CREATURE = OGA + '80-cc0-creature-sfx/unpacked/%s.ogg'
NPC = RPG + 'NPC/%s.wav'
DOGS = OGA + 'dog-sounds/unpacked/Dog/%s.wav'
RAT = OGA + 'squeaky-rat/unpacked/qubodupSqueakyRat/qubodupSqueakyRat%s.flac'
MOBS = {
    'undead_attack': [NPC % 'shade/shade1', NPC % 'shade/shade5'],
    'undead_hurt': [NPC % 'shade/shade10', MOANS % 3],
    'undead_death': [OGA + 'undead-moans/unpacked/undead-1.ogg', OGA + 'undead-moans/unpacked/undead-3.ogg'],
    'beast_attack': [CREATURE % 'roar_01', CREATURE % 'monster_01'],
    'beast_hurt': [CREATURE % 'hurt_01'],
    'beast_death': [NPC % 'gutteral beast/mnstr5', CREATURE % 'hurt_05'],
    'wolf_attack': [OGA + 'dog-snarl-grunt-grumble/unpacked/dog/dog-snarl.flac', CREATURE % 'barking_01'],
    'wolf_hurt': [DOGS % 'Sad Dog', OGA + 'dog-growl/dog-growl.ogg'],
    'wolf_death': [CREATURE % 'howl'],
    'bear_attack': [OGA + 'bear-growls/unpacked/ogg/bear_01.ogg', OGA + 'bear-growls/unpacked/ogg/bear_02.ogg'],
    'boar_attack': [OGA + 'boar-0/boar_0.ogg'],
    'rat_attack': [RAT % 'Attack'],
    'rat_hurt': [RAT % 'Pain'],
    'rat_death': [RAT % 'Death'],
    'bat_attack': [OGA + 'bat-screeches/unpacked/ogg/bat_01.ogg', OGA + 'bat-screeches/unpacked/ogg/bat_02.ogg'],
    'bird_attack': [OGA + 'crow-caw/crow_caw.wav'],
    'insect_attack': [CREATURE % 'bug_01', OGA + 'insect-sounds/unpacked/insect0.ogg'],
    'insect_hurt': [CREATURE % 'bug_02', OGA + 'insect-sounds/unpacked/insect2.ogg'],
    'insect_death': [CREATURE % 'bug_04'],
    'orc_attack': [ORC + 'ORC FIGHT 2.wav', ORC + 'ORC FIGHT 3.wav'],
    'orc_hurt': [ORC + 'ORC GRUNT 1.wav', ORC + 'ORC GRUNT 3.wav'],
    'orc_death': [ORC + 'ORC DIES.wav'],
    'troll_attack': [CREATURE % 'troll_01', NPC % 'ogre/ogre1'],
    'troll_hurt': [CREATURE % 'troll_02', NPC % 'ogre/ogre3'],
    'troll_death': [CREATURE % 'troll_03', NPC % 'ogre/ogre5'],
    'person_attack': [ADVENTURER + 'attack0.wav', ADVENTURER + 'attack4.wav'],
    'person_hurt': [ADVENTURER + 'hurt3.wav', ADVENTURER + 'hurt5.wav'],
    'person_death': [ADVENTURER + 'death0.wav'],
}
for _stem, _takes in MOBS.items():
    RECIPES.update(cuts('mob', _stem, _takes, most=MOB_MOST))
RPG_AUDIO = KENNEY + 'rpg-audio/Audio/%s.ogg'
IMPACT = KENNEY + 'impact-sounds/Audio/impact%s.ogg'
MEDIEVAL = OGA + 'medieval-sound-effects-weapon-textures/unpacked/%s.wav'
RECIPES.update(cuts('fight', 'shoot', [(MEDIEVAL % 'English Longbow Shoot', 1.15, 1.95),
                                       (MEDIEVAL % 'Scythian Recurve Shoot', 3.35, 3.78),
                                       (MEDIEVAL % 'Scythian Recurve Shoot', 1.85, 2.35)], most=0.9))
SKILLS = {
    'bash_dodged': [RPG + 'battle/swing2.wav', RPG + 'battle/swing3.wav'],
    'backstab': [RPG_AUDIO % 'drawKnife2'],
    'rescue': [ADVENTURER + 'attackbig3.wav'],
    'flee': [RPG_AUDIO % 'cloth1', RPG_AUDIO % 'dropLeather'],
    'shoot_draw': [MEDIEVAL % 'English Longbow Nock Arrow', MEDIEVAL % 'Scythian Recurve Nock Arrow'],
    'shoot_load': [MEDIEVAL % 'Crossbow Place Bolt'],
    'use': [RPG_AUDIO % 'cloth3', RPG_AUDIO % 'handleSmallLeather'],
    'pick': [RPG_AUDIO % 'metalClick'],
}
BASH_TUMBLE = (('Punch_heavy_000', 0.0), ('Plate_heavy_000', 0.02), ('Soft_heavy_001', 0.3), ('Wood_heavy_002', 0.52),
               ('Soft_heavy_004', 0.7))
for _take, _first in enumerate(('Punch_heavy_000', 'Punch_heavy_003')):
    RECIPES['skill/bash_%d.ogg' % (_take + 1)] = point(beats=[[IMPACT % (_first if _at == 0.0 else _name), _at]
                                                             for _name, _at in BASH_TUMBLE], length=MOB_MOST)
for _stem, _takes in SKILLS.items():
    RECIPES.update(cuts('skill', _stem, _takes, most=MOB_MOST))
for _stem, _takes in SPELLS.items():
    RECIPES.update(cuts('spell', _stem, _takes))
FOREST_BIRDS = OGA + 'forest-bird-sounds/unpacked/Forest Birds/Forest Birds %d.wav'
BIRD_AIR = OGA + 'ambient-bird-sounds/birds-isaiah658_0.ogg'
GULL = OGA + 'solo-seagull-sound-effects/Seagull%%20Ambient%%20%d.wav'
DOG = OGA + 'dog-sounds/unpacked/Dog/%s.wav'
SWAMP = OGA + 'swamp-environment-audio/unpacked/%s.ogg'
CALLS = {
    'bird_forest': [FOREST_BIRDS % n for n in (1, 3, 5, 6, 8, 10)],
    'bird_field': [OGA + 'bird-chirping-sounds/birdchirping071414.wav', (BIRD_AIR, 4.0, 7.0), (BIRD_AIR, 15.0, 18.0)],
    'sheep': [OGA + 'sheep-baa/sheep_baa.flac'],
    'crow': [OGA + 'crow-caw/crow_caw.wav'],
    'gull': [GULL % n for n in (3, 4, 6)],
    'dog_far': [DOG % 'Dog Bark', DOG % 'Dog Bark 3'],
    'crickets': [(OGA + 'crickets-ambient-noise-loopable/crickets_1.mp3', 0.0, 4.0)],
    'cicada': [SWAMP % 'cicada_1'],
    'marsh_bug': [(SWAMP % 'bug_2', 0.0, 4.0)],
}
FAR_CALL_MOST = 7.0
for _stem, _takes in CALLS.items():
    for _i, _take in enumerate(_takes):
        _name, _start, _end = _take if isinstance(_take, tuple) else (_take, None, None)
        _recipe = {'from': _name, 'whole': True, 'filter': 'afade=t=in:d=0.05,atrim=0:%s,' % FAR_CALL_MOST + 'areverse,afade=t=in:d=0.3,areverse'}
        if _start is not None:
            _recipe.update(start=_start, length=round(_end - _start, 3))
        RECIPES['points/%s_%d.ogg' % (_stem, _i + 1)] = point(**_recipe)
RECIPES.update(cuts('call', 'elbereth', ['made/elbereth_cry.wav'], most=CALL_MOST))
for _stem, (_takes, _pitch) in CASTS.items():
    RECIPES.update(cuts('cast', _stem, _takes, _pitch))


CROWD = OGA + 'crowd-shoutingspeaking-ambience/crowd_shouting_0.ogg'
HEARTH = OGA + 'fireplace-sound-loop/fire.wav'
SHOP = OGA + '68-workshop-sounds/unpacked/workshop/workshop - %s.wav'
VOICES = OGA + 'background-voices/unpacked/%s.mp3'
DOG = OGA + 'dog-snarl-grunt-grumble/unpacked/dog/dog-%s.flac'
CHAIN = OGA + '80-cc0-rpg-sfx/unpacked/chain_0%d.ogg'
SWAMP = OGA + 'swamp-environment-audio/unpacked/%s.ogg'
PLACES = {
    'street': layered(24.0, [(CROWD, None, -34.0, 'asetrate=37485,lowpass=f=450,highpass=f=120'),
                             (RPG_AUDIO % 'footstep03', 3.0, -30.0, 'lowpass=f=1200'),
                             (RPG_AUDIO % 'footstep05', 3.6, -31.0, 'lowpass=f=1200'),
                             (RPG_AUDIO % 'doorClose_2', 9.0, -28.0, 'lowpass=f=900'),
                             (RPG_AUDIO % 'creak2', 16.5, -28.0, 'lowpass=f=900'),
                             (RPG_AUDIO % 'footstep07', 20.5, -31.0, 'lowpass=f=1200')]),
    'inn': layered(24.0, [(CROWD, None, -18.0, 'lowpass=f=1500,highpass=f=150'), (HEARTH, None, 12.0, ''),
                          (RPG_AUDIO % 'metalPot1', 4.5, -24.0, ''), (RPG_AUDIO % 'metalPot3', 13.0, -26.0, ''),
                          (RPG_AUDIO % 'handleCoins', 19.0, -26.0, '')]),
    'shop': layered(24.0, [(HEARTH, None, 4.0, 'lowpass=f=2500'), (RPG_AUDIO % 'handleCoins2', 3.5, -16.0, ''),
                           (RPG_AUDIO % 'bookFlip2', 9.0, -16.0, ''), (RPG_AUDIO % 'cloth3', 14.0, -16.0, ''),
                           (RPG_AUDIO % 'metalLatch', 19.5, -18.0, '')]),
    'smithy': layered(26.0, [(HEARTH, None, 14.0, ''), (OGA + 'hammer-on-anvil/forger_0.ogg', 1.5, -10.0, ''),
                             (SHOP % 'metal hammering 3', 6.0, -10.0, ''),
                             (OGA + 'hammer-on-anvil/forger_0.ogg', 11.5, -12.0, ''),
                             (SHOP % 'metal hammering 7', 16.0, -10.0, ''),
                             (OGA + 'hammer-on-anvil/forger_0.ogg', 21.0, -10.0, '')]),
    'kitchen': layered(20.0, [(HEARTH, None, 12.0, ''),
                              (OGA + 'boiling-water-loops/cooking_without_cover_01_0.ogg', None, 2.0, ''),
                              (RPG_AUDIO % 'metalPot2', 5.0, -22.0, ''), (RPG_AUDIO % 'knifeSlice', 12.0, -24.0, '')]),
    'temple': {'from': OGA + 'windy-ambient-noise/windy_ambiance.ogg', 'start': 30.0, 'length': 40.0, 'blend': 4.0,
               'filter': 'lowpass=f=260'},
    'pen': layered(28.0, [(OGA + 'breathing-tired/breathing tired.wav', None, 6.0, 'lowpass=f=1500'),
                          (CHAIN % 1, 5.0, -20.0, ''), (CHAIN % 2, 19.0, -22.0, '')]),
    'den': layered(26.0, [(VOICES % 'Background Growl', None, -16.0, 'lowpass=f=1800'),
                          (DOG % 'grumble', 5.0, -18.0, ''), (DOG % 'growl', 13.5, -18.0, ''),
                          (DOG % 'snarl', 21.0, -22.0, '')]),
    'nest': layered(20.0, [(SWAMP % 'fly_2', None, 12.0, 'lowpass=f=3000'), (SWAMP % 'fly_3', None, 10.0, 'lowpass=f=3000')]),
}
PACK = RPG + 'inventory/%s.wav'
LEAF = GROUNDS + 'leaves0%d.ogg'
WIND = OGA + 'windy-ambient-noise/windy_ambiance.ogg'
PLACES.update({
    'docks': layered(30.0, [(OGA + 'sea-and-river-wave-sounds/VistulaShort.mp3', None, 0.0, 'lowpass=f=1100'),
                            (OGA + 'tree-creaking/tree_creak.flac', 6.0, -20.0, 'lowpass=f=1500'),
                            (GULL % 4, 18.0, -26.0, 'lowpass=f=2500')]),
    'barracks': layered(28.0, [(HEARTH, None, 6.0, 'lowpass=f=2500'),
                               (CROWD, None, -30.0, 'asetrate=37485,lowpass=f=500,highpass=f=120'),
                               (PACK % 'chainmail1', 4.0, -20.0, ''), (SHOP % 'wood on wood 2', 11.0, -24.0, 'lowpass=f=1800'),
                               (PACK % 'metal-small2', 18.0, -24.0, ''), (PACK % 'chainmail2', 24.0, -23.0, '')]),
    'guild': layered(30.0, [(HEARTH, None, 3.0, 'lowpass=f=2000'), (RPG_AUDIO % 'bookFlip1', 5.0, -18.0, ''),
                            (IMPACT % 'Plank_medium_001', 12.0, -28.0, 'lowpass=f=700'),
                            (IMPACT % 'Plank_medium_003', 12.9, -29.0, 'lowpass=f=700'),
                            (RPG_AUDIO % 'bookFlip3', 21.0, -19.0, ''), (RPG_AUDIO % 'cloth1', 26.0, -20.0, '')]),
    'graveyard': layered(40.0, [(BIRD_AIR, None, -6.0, 'lowpass=f=3500'),
                                (OGA + 'crow-caw/crow_caw.wav', 24.0, -34.0, 'lowpass=f=1600')]),
})
RECIPES.update({'places/%s.ogg' % kind: made for kind, made in PLACES.items()})
ITEMS = {
    'light': [RPG_AUDIO % 'handleSmallLeather', RPG_AUDIO % 'handleSmallLeather2'],
    'light_drop': [PACK % 'wood-small'],
    'metal': [PACK % 'metal-small2'],
    'metal_drop': [PACK % 'metal-small3'],
    'cloth': [RPG_AUDIO % 'cloth2', RPG_AUDIO % 'dropLeather'],
    'coins': [PACK % 'coin'],
    'wield': [MEDIEVAL % 'Seax Draw Fast'],
    'sheathe': [MEDIEVAL % 'Sabre Draw Fast'],
    'mail': [PACK % 'chainmail1', PACK % 'armor-light'],
    'dress': [RPG_AUDIO % 'clothBelt', PACK % 'cloth-heavy'],
    'eat': [CREATURE % 'eat_01'],
    'drink': [PACK % 'bubble2'],
}
for _stem, _takes in ITEMS.items():
    RECIPES.update(cuts('item', _stem, _takes, most=ITEM_MOST))
DOORS = {
    'wood_open': ([RPG_AUDIO % 'doorOpen_1'], 1.0, LEAF_MOST, 0.08),
    'wood_close': ([RPG_AUDIO % 'doorClose_4'], 1.0, LEAF_MOST, 0.08),
    'curtain': ([PACK % 'cloth'], 1.0, LEAF_MOST, 0.08),
    'lock': ([SFX80 + 'lock_01.ogg', SFX80 + 'lock_02.ogg'], 1.0, LEAF_MOST, 0.08),
    'gate_open': ([(SHOP % 'dragging metal', 3.75, 5.5)], 0.85, 1.7, 0.4),
    'stone': ([(SHOP % 'quiet scrape', 0.25, 2.2)], 0.7, 2.0, 0.5),
}
for _stem, (_takes, _pitch, _most, _fade) in DOORS.items():
    RECIPES.update(cuts('door', _stem, _takes, _pitch, _most, _fade))
STEEL = KENNEY + 'music-jingles/Audio/Steel jingles/jingles_STEEL%s.ogg'
RUMBLE = OGA + 'rumble-fx/rumble.wav'
HUSH = OGA + '30-cc0-sfx-loops/unpacked/noise_0%d.ogg'
LAUGHTER = OGA + 'do-you-remember-laughter/ogalaughter_2.ogg'


def laugh(at, gain, start, end):
    return LAUGHTER, at, gain, 'atrim=%s:%s,asetpts=PTS-STARTPTS,lowpass=f=1800,aecho=1:0.9:45|83:0.3|0.2' % (start, end)


MARCHERS = 3
MARCH = [[KENNEY + 'rpg-audio/Audio/footstep0%d.ogg' % ((_step + _man) % 4), round(_step * 0.6 + _man * 0.025, 3)]
         for _step in range(16) for _man in range(MARCHERS)]
RECIPES.update({
    'fight/fall_1.ogg': point(beats=[[IMPACT % 'Punch_heavy_002', 0.0], [IMPACT % 'Soft_heavy_002', 0.2],
                                     [PACK % 'chainmail2', 0.18]], length=1.0),
    'skill/bash_3.ogg': point(beats=[[IMPACT % 'Soft_heavy_001', 0.0], [IMPACT % 'Soft_heavy_004', 0.16],
                                     [PACK % 'armor-light', 0.12]], length=0.9),
    'notify/level_up.ogg': point(**{'from': STEEL % '10', 'whole': True, 'filter': LEAD}),
    'beds/indoors.ogg': layered(60.0, [(BIRD_AIR, None, 0.0, 'lowpass=f=2200')]),
    'beds/indoors_night.ogg': {'from': OGA + 'crickets-ambient-noise-loopable/crickets-oneloop.mp3', 'whole': True,
                               'filter': 'highpass=f=250,lowpass=f=2500'},
    'beds/storm.ogg': {'from': THUNDER, 'start': 2.0, 'length': 16.0, 'blend': 3.0},
    'beds/snowfall.ogg': layered(40.0, [(HUSH % 2, None, 0.0, 'highpass=f=500,lowpass=f=2600'),
                                        (HUSH % 3, None, -3.0, 'highpass=f=500,lowpass=f=2600')]),
    'points/fire.ogg': point(**{'from': HEARTH, 'whole': True}),
    'points/voices.ogg': point(**{'from': CROWD, 'start': 1.0, 'length': 22.0, 'blend': 3.0,
                                  'filter': 'asetrate=31752,aresample=44100,lowpass=f=420,highpass=f=110'}),
    'points/tavern.ogg': point(**layered(48.0, [(CROWD, None, -14.0, 'asetrate=37485,lowpass=f=1100,highpass=f=150'),
                                                laugh(6.0, 1.0, 9.6, 12.3)])),
    'points/marching.ogg': point(beats=MARCH, length=9.6, filter='lowpass=f=900'),
    'points/rumble.ogg': point(**{'from': RUMBLE, 'start': 1.0, 'length': 14.0, 'blend': 3.0, 'filter': 'lowpass=f=200'}),
    'points/wind_howl.ogg': point(**{'from': WIND, 'start': 10.0, 'length': 30.0, 'blend': 4.0,
                                     'filter': 'bandpass=f=520:width_type=q:w=4'}),
    'points/lava.ogg': point(**{'from': OGA + 'boiling-water-loops/cooking_without_cover_01_0.ogg', 'start': 0.5,
                                'length': 6.0, 'blend': 1.0, 'filter': 'asetrate=17640,aresample=44100,lowpass=f=900'}),
})
WORD_CALLS = {
    'bats': ([OGA + 'bat-screeches/unpacked/ogg/bat_0%d.ogg' % i for i in (1, 2, 3)], 1.5, 0.08),
    'squeaks': ([RAT % 'Attack', RAT % 'Pain'], 1.2, 0.08),
    'screech': ([CREATURE % 'scream_01', CREATURE % 'scream_02'], 0.5, 0.2),
    'rustling': ([LEAF % 1, LEAF % 2], 1.2, 0.2),
    'hiss': ([(OGA + '30-cc0-sfx-loops/unpacked/noise_01.ogg', 0.0, 0.8)], 0.8, 0.5),
}
for _stem, (_takes, _most, _fade) in WORD_CALLS.items():
    RECIPES.update(cuts('points', _stem, _takes, most=_most, fade=_fade))
MOB_ALERTS = {
    'orc_notice': ([ORC + 'ORC GROWL.wav', ORC + 'ORC GROWL 2.wav'], 0.7, 0.2),
    'orc_idle': ([ORC + 'ORC GRUNT 4.wav', ORC + 'ORC GRUNT 5.wav'], 0.8, 0.2),
    'undead_notice': ([OGA + 'undead-moans/unpacked/undead-2.ogg'], 0.9, 0.3),
    'wolf_idle': ([DOG % 'grumble'], MOB_MOST, 0.08),
    'beast_notice': ([CREATURE % 'roar_02'], MOB_MOST, 0.08),
    'insect_notice': ([CREATURE % 'bug_03'], MOB_MOST, 0.08),
    'insect_idle': ([OGA + 'insect-sounds/unpacked/insect1.ogg'], MOB_MOST, 0.08),
}
for _stem, (_takes, _most, _fade) in MOB_ALERTS.items():
    RECIPES.update(cuts('mob', _stem, _takes, most=_most, fade=_fade))
RECIPES.update(cuts('fight', 'arrow_fly', [MEDIEVAL % 'Crossbow Bolt Passby'], most=0.9))
RECIPES.update(cuts('weather', 'thunder', [(THUNDER, 25.2, 31.0)], most=CLAP_MOST))

FS = 'freesound/%s/hq.mp3'
MODEL = 'made/stable-audio-open/%s.wav'
TROLL_OGA = OGA + 'big-scary-troll-sounds/'
GATE_CLOSE = [(FS % '740351-VaruVara', 0.9, 3.7), (FS % '263532-viaaico2013', 5.2, 8.0)]
PORTCULLIS = [(FS % '529393-bouncyballblue', 4.5, 7.5)]
RECIPES.update(cuts('door', 'gate_close', GATE_CLOSE, most=LEAF_MOST, fade=0.3))
RECIPES.update(cuts('door', 'portcullis', PORTCULLIS, most=LEAF_MOST, fade=0.4))
HORSE = FS % '574094-TRP'
SNORT = FS % '400702-ohmypro'
HAY = FS % '776155-soundandmelodies'
NO_BIRDS = 'highpass=f=60,lowpass=f=1400'


def part(name, at, gain, start, end, shape):
    return name, at, gain, 'atrim=%s:%s,asetpts=PTS-STARTPTS,afade=t=in:d=0.2,areverse,afade=t=in:d=0.4,areverse,%s' % (start, end, shape)


RECIPES['places/stable.ogg'] = layered(68.0, [
    (HORSE, None, 0.0, NO_BIRDS), part(SNORT, 11.0, -9.0, 5.6, 7.6, 'lowpass=f=2500'), part(SNORT, 33.0, -7.0, 16.6, 19.2, 'lowpass=f=2500'),
    part(HAY, 20.0, -4.0, 56.0, 68.0, 'highpass=f=150,lowpass=f=3500'), part(MODEL % 'stable_1', 47.0, -9.0, 0.0, 20.0, 'anull')])
NEW_MOBS = {
    'troll_notice': ([(TROLL_OGA + 'troll-roars.ogg', 0.0, 1.2), (TROLL_OGA + 'troll-roars.ogg', 5.25, 6.45)], MOB_MOST, 0.15, 0.9),
    'troll_idle': ([(TROLL_OGA + 'troll-idle-noises.ogg', 1.0, 2.2)], MOB_MOST, 0.2, 0.9),
    'wolf_notice': ([(FS % '472401-JoseAgudelo', 0.0, 1.2), (FS % '472401-JoseAgudelo', 6.0, 7.2)], MOB_MOST, 0.15, 1.0),
    'beast_idle': ([(FS % '763026-celldroid', 2.6, 3.8)], MOB_MOST, 0.2, 1.0),
    'undead_idle': ([(FS % '417827-AntumDeluge', 0.1, 1.3), (FS % '798923-harrisonlace', 40.0, 41.2)], MOB_MOST, 0.2, 1.0),
}
for _stem, (_takes, _most, _fade, _pitch) in NEW_MOBS.items():
    RECIPES.update(cuts('mob', _stem, _takes, _pitch, _most, _fade))
RECIPES.update(cuts('fight', 'arrow_land', [(FS % '675822-craigsmith', 0.3, 1.0)], most=0.7, fade=0.15))
ARROW_THUDS = [('arrow_flight_body_1', 0.125, 0.8, 'volume=9dB,alimiter=limit=0.7:level=0,'), ('arrow_flight_body_2', 0.12, 0.8, ''),
               ('arrow_flight_body_3', 0.245, 1.0, '')]
RECIPES.update({'fight/arrow_land_%d.ogg' % (i + 2): point(beats=[[MODEL % name, at]], length=most, filter=shape + TAIL % 0.2)
                for i, (name, at, most, shape) in enumerate(ARROW_THUDS)})
RECIPES.update(cuts('points', 'scratching', [(FS % '655451-Rinus_Marais', 3.0, 4.5), (FS % '786010-Zein1', 4.2, 5.7)],
                    most=1.5, fade=0.2))
RECIPES.update(cuts('points', 'frogs', [(FS % '710246-Sahand.Zangeneh', 8.0, 11.0)], most=3.0, fade=0.5))
RECIPES.update(cuts('points', 'owl', [(FS % '450214-Marcuspepsi', 1.8, 2.9)], most=3.0, fade=0.4))
RECIPES['points/wolves_1.ogg'] = point(**{
    'from': FS % '130500-Ornery', 'whole': True, 'start': 8.5, 'length': 6.0,
    'filter': 'highpass=f=280:poles=2,highpass=f=280:poles=2,lowpass=f=1600,afftdn=nr=18:nf=-45:tn=1,afade=t=in:d=0.5,'
              'afade=t=out:st=5.0:d=1.0'})
SCREAM_FALL = FS % '713549-IENBA'
LANDING = FS % '504626-leonelmail'
RECIPES['fight/death_you_1.ogg'] = point(**layered(2.6, [
    (SCREAM_FALL, 0.1, 0.0, 'atrim=11.05:12.55,asetpts=PTS-STARTPTS,afade=t=out:st=1.2:d=0.3'),
    (LANDING, 1.5, -2.0, 'atrim=0.3:1.3,asetpts=PTS-STARTPTS')], blend=0.1))

def exact(folder, stem, takes, fade=0.1):
    made = {}
    for i, (name, start, end, *own) in enumerate(takes):
        length = round(end - start, 3)
        made['%s/%s_%d.ogg' % (folder, stem, i + 1)] = point(**{'from': name, 'whole': True, 'start': start, 'length': length,
                                                                 'filter': 'atrim=0:%s,' % length + TAIL % (own[0] if own else fade)})
    return made


RECIPES.update(exact('mob', 'special_shriek', [(FS % '479610-craigsmith', 7.5, 9.0, 0.25), (FS % '616995-TRP', 3.5, 4.6, 0.2)]))
RECIPES.update(exact('mob', 'special_roar', [(FS % '69570-Bidone', 11.3, 13.1), (FS % '69570-Bidone', 8.4, 10.4)]))
RECIPES.update(exact('mob', 'special_howl', [(FS % '500646-betchkal', 1.6, 5.2, 0.3), (FS % '500646-betchkal', 28.9, 32.5, 0.3)]))
RECIPES.update(exact('fight', 'arrow_miss', [(FS % '675822-craigsmith', 0.3, 0.9)]))
RECIPES['mob/special_tail_1.ogg'] = point(**{'from': MODEL % 'tail_5', 'whole': True})
RECIPES.update({'fight/kick_%d.ogg' % (i + 1): point(**{'from': MODEL % name, 'whole': True}) for i, name in enumerate(['kick_1', 'kick_2'])})
RECIPES['fight/kick_1.ogg']['filter'] = 'volume=3dB,alimiter=limit=0.56:level=0'


def once(length, layers, shape='', fade=0.1, down=0.0):
    recipe = layered(length + ONCE_LEAD, [(name, round(at + ONCE_LEAD, 3), gain - down, filt) for name, at, gain, filt in layers], blend=0.01)
    recipe.update({'mono': True, 'once': True, 'filter': shape + ONCE_LIMIT + 'afade=t=out:st=%s:d=%s' % (round(length + ONCE_LEAD - fade, 3), fade)})
    return recipe


def trimmed(start, end, shape='anull', fade_in=0.005, fade_out=0.05):
    return 'aresample=%s,atrim=%s:%s,asetpts=PTS-STARTPTS,afade=t=in:d=%s,areverse,afade=t=in:d=%s,areverse,asetpts=N/SR/TB,%s' % (
        RATE, start, end, fade_in, fade_out, shape)


def slowed(factor):
    return 'asetrate=%d,aresample=%s' % (round(int(RATE) * factor), RATE)


ONCE_LEAD = 0.03
ONCE_LIMIT = 'alimiter=limit=0.8:attack=2:release=80:level=0,'
HALL_ECHO = 'aecho=0.9:0.8:140|290|460|710:0.35|0.28|0.2|0.13,'
WHIP_SOURCE = FS % '817032-modusmogulus'
WHIP_SWOOSH = (OGA + 'air-whoosh/whoosh2_0.wav', 0.02, -8.0, trimmed(0.9, 1.33, slowed(0.85) + ',lowpass=f=1500'))
WHIP_CRACK = (WHIP_SOURCE, 0.38, 3.0, trimmed(42.43, 43.5, 'highpass=f=80'))
WHIP_DEEP = (WHIP_SOURCE, 0.34, 4.0, trimmed(42.43, 43.4, slowed(0.6) + ',lowpass=f=1800,bass=g=8:f=120'))
WHOLE = 'anull'
SOFT_MEDIUM = KENNEY + 'impact-sounds/Audio/impactSoft_medium_001.ogg'
SOFT_HEAVY = KENNEY + 'impact-sounds/Audio/impactSoft_heavy_000.ogg'
LEATHER = KENNEY + 'rpg-audio/Audio/handleSmallLeather%s.ogg'
GRASS = KENNEY + 'impact-sounds/Audio/footstep_grass_00%d.ogg'
CONCRETE = KENNEY + 'impact-sounds/Audio/footstep_concrete_00%d.ogg'
METAL = OGA + 'metal-impact-sounds/%s.wav'
CHAIN = OGA + '80-cc0-rpg-sfx/unpacked/chain_0%d.ogg'
ARROW_WOOD = (FS % '675822-craigsmith', 0.0, -6.0, trimmed(0.56, 0.8, 'lowpass=f=2500'))
SADDLE = FS % '481831-craigsmith'
RECIPES['mob/special_whip_1.ogg'] = once(1.9, [WHIP_SWOOSH, WHIP_CRACK, WHIP_DEEP], '', 0.5, 11.0)
RECIPES['fight/arrow_mail_1.ogg'] = once(0.4, [(METAL % 'clink2', 0.0, -3.0, WHOLE), (CHAIN % 2, 0.01, -12.0, WHOLE), ARROW_WOOD,
                                               (SOFT_MEDIUM, 0.0, -3.0, WHOLE)])
RECIPES['fight/arrow_mail_2.ogg'] = once(0.4, [(METAL % 'clink3', 0.0, -2.0, WHOLE), (CHAIN % 1, 0.0, -16.0, WHOLE),
                                               (SOFT_HEAVY, 0.0, -5.0, WHOLE)])
RECIPES['step/mount_1.ogg'] = once(0.6, [(SADDLE, 0.0, -2.0, trimmed(1.42, 1.85)), (SOFT_MEDIUM, 0.33, -8.0, WHOLE)], '', 0.12)
RECIPES['step/dismount_1.ogg'] = once(0.75, [(LEATHER % '', 0.0, -14.0, WHOLE), (GRASS % 1, 0.25, 3.0, WHOLE),
                                             (SOFT_HEAVY, 0.25, -10.0, 'atrim=0:0.2'), (GRASS % 3, 0.4, 0.0, WHOLE)])
RECIPES['step/climb_1.ogg'] = once(0.8, [(GRASS % 0, 0.0, -2.0, WHOLE), (LEATHER % '2', 0.25, -2.0, WHOLE), (CONCRETE % 3, 0.45, -3.0, WHOLE)])
RECIPES.update(exact('step', 'splash', [(FS % '585744-Nox_Sound', 9.4, 11.8, 0.5)]))
RECIPES.update(exact('mob', 'special_web', [(FS % '577798-paulfabb', 0.5, 2.1, 0.2)]))
RECIPES['mob/special_web_1.ogg']['quieter'] = 5.5
RECIPES['mob/special_web_2.ogg'] = point(**{'from': MODEL % 'web_5', 'whole': True})
RECIPES.update(exact('mob', 'special_wind', [(FS % '730959-SoundBiterSFX', 6.65, 8.85, 0.4)]))


def sources(recipe):
    if 'layers' in recipe:
        return [layer['from'] for layer in recipe['layers']]
    return [b[0] for b in recipe['beats']] if 'beats' in recipe else [recipe['from']]


def seamed(start, length, blend):
    return (
        f'asplit=3[a][b][c];'
        f'[a]atrim={start + blend}:{start + length},asetpts=PTS-STARTPTS[body];'
        f'[b]atrim={start + length}:{start + length + blend},asetpts=PTS-STARTPTS,afade=t=out:d={blend}:curve=qsin[out];'
        f'[c]atrim={start}:{start + blend},asetpts=PTS-STARTPTS,afade=t=in:d={blend}:curve=qsin[in];'
        f'[out][in]amix=inputs=2:normalize=0[seam];'
        f'[body][seam]concat=n=2:v=0:a=1[loop]'
    )


def layered_command(library, recipe, head, shape, tail):
    whole = recipe['length'] + recipe['blend']
    graph = ''
    for i, layer in enumerate(recipe['layers']):
        head += (['-stream_loop', '-1'] if layer['loop'] else []) + ['-i', os.path.join(library, layer['from'])]
        graph += (f'[{i}:a]aformat=channel_layouts=stereo,aresample={RATE},{layer["filter"] or "anull"},'
                  f'volume={layer["gain"]}dB,' + (f'atrim=0:{whole}' if layer['loop'] else
                                                  f'adelay={int(layer["at"] * 1000)}:all=1') + f'[l{i}];')
    mixed = ''.join(f'[l{i}]' for i in range(len(recipe['layers'])))
    graph += (f'{mixed}amix=inputs={len(recipe["layers"])}:normalize=0:duration=longest,apad=whole_dur={whole},'
              f'atrim=0:{whole},{shape},' + (f'atrim=0:{recipe["length"]}[loop]' if recipe.get('once') else seamed(0.0, recipe['length'], recipe['blend'])))
    return head + ['-filter_complex', graph, '-map', '[loop]'] + tail


def command(library, recipe, target):
    tail = ['-ac', '1' if recipe.get('mono') else '2', '-ar', RATE, '-c:a', 'pcm_f32le', '-map_metadata', '-1', target]
    shape = 'aresample=' + RATE + ',asetpts=N/SR/TB,' + (recipe.get('filter') or 'anull')
    head = ['ffmpeg', '-hide_banner', '-loglevel', 'error', '-y']
    if 'layers' in recipe:
        return layered_command(library, recipe, head, shape, tail)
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
    graph = f'[0:a]{shape},' + seamed(start, length, blend)
    return head + ['-filter_complex', graph, '-map', '[loop]'] + tail


def loudness(path, start=None, duration=None):
    window = ['-ss', str(start), '-t', str(duration)] if start is not None else []
    report = subprocess.run(['ffmpeg', '-hide_banner', '-nostats', *window, '-i', path, '-af', 'ebur128=peak=true', '-f', 'null',
                             '-'], capture_output=True, text=True, check=True).stderr
    summary = report[report.rindex('Summary:'):]
    return float(re.search(r'I:\s+(-?[\d.]+) LUFS', summary).group(1)), float(re.search(r'Peak:\s+(-?[\d.]+|-inf) dBFS', summary).group(1))


def length(path):
    return float(subprocess.run(['ffprobe', '-v', 'error', '-show_entries', 'format=duration', '-of', 'csv=p=0', path],
                                capture_output=True, text=True, check=True).stdout)


def longest(name):
    kinds = [kind for kind in LONGEST if name.startswith(kind if '/' in kind else kind + '/')]
    return LONGEST[max(kinds, key=len)] if kinds else None


def level(raw, name, target):
    measured, peak = loudness(raw)
    folder = name.split('/')[0]
    gain = PEAKS[folder] - peak if folder in PEAKS else min(LOUDNESS[folder] - measured, PEAK - peak)
    gain -= RECIPES[name].get('quieter', 0.0)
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
