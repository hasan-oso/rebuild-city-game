#!/usr/bin/env python3
"""Rework R5: generates the DATA of the two new cities (4 = Harbour, 5 = Green Valley) from the compact tables below.

    python tool/gen_r5_content.py   # writes assets/config/{city4,city5,stage4,stage5}.json and
                                    #        assets/config/{adjacency_r5,requests_r5,l10n_r5}.json
    (it runs tool/gen_neighbors_r5.py itself; economy numbers that the simulation tuned live in tool/r5_calib.json)

The cities are written in the SAME schema as city1.json / stage1.json (version 2, soft zones, `neighbors`), so the engine
loads them as they are once `economy.json` says stageCount 5 and the lane ids exist in BuildingId (docs/r5-content.md).
Twist data the engine does not know yet (trade contracts, carbon budget, city incidents and finale) lives in extra keys
(`twist`, `play`, `star3`) that today's parsers ignore.  Numbers only here and in the JSON; texts only in l10n_r5.json.
"""
import json
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, '..')
CFG = os.path.join(ROOT, 'assets', 'config')
OUT = os.environ.get('R5_OUT', CFG)          # tuning runs write a copy elsewhere (see test/sim/r5_calibrate_test.dart)
sys.path.insert(0, HERE)


def load(name):
    return json.load(open(os.path.join(CFG, name), encoding='utf8'))


def dump(name, data):
    with open(os.path.join(OUT, name), 'w', encoding='utf8', newline='\n') as f:
        json.dump(data, f, indent=1, ensure_ascii=False)
        f.write('\n')


CITY1, CITY3 = load('city1.json'), load('city3.json')

DEFAULT_PARAMS = {
    'start4': 600, 'start5': 900,
    'lanes4': [[57.65, 121.26], [403.6, 515008.74], [2402.35, 26952096.36], [14900.0, 1.6e9], [90000.0, 9.6e10]],
    'lanes5': [[57.65, 121.26], [403.6, 515008.74], [2402.35, 26952096.36], [14900.0, 1.6e9], [90000.0, 9.6e10]],
    'growth4': [1.685, 1.574, 1.539, 1.52, 1.50],
    'growth5': [1.685, 1.574, 1.539, 1.52, 1.50],
}
PARAMS = dict(DEFAULT_PARAMS)
_cal = os.environ.get('R5_CALIB', os.path.join(HERE, 'r5_calib.json'))
if os.path.exists(_cal):
    PARAMS.update(json.load(open(_cal, encoding='utf8')))


def lv(cost_min, min_cost, cap, up=0.0, y=None):
    d = {'costMinutes': cost_min, 'minCost': min_cost, 'capacity': cap, 'upkeep': up}
    if y is not None:
        d['yield'] = y
    return d


def building(id_, zone, need, levels, size='S', max_count=0, tags=None, optional=False, grow=None, sprite=None,
             reach=None, parcels=None):
    b = {'id': id_, 'zone': zone, 'need': need, 'size': size}
    if grow:
        b['costGrowth'] = grow
    if parcels:
        b['parcels'] = parcels
    if sprite:
        b['sprite'] = sprite
    if tags:
        b['tags'] = tags
    if optional:
        b['optional'] = True
    if max_count:
        b['maxCount'] = max_count
    if reach is False:
        b['reach'] = False
    b['levels'] = levels
    return b


# --------------------------------------------------------------------------------------------------------------
# building rows
# --------------------------------------------------------------------------------------------------------------
def common_buildings(k):
    """Rows both cities share. k = scale of minCost (city 3 services x k; shop / workshop = city 1 x ~100 x k)."""
    m = lambda x: int(round(x * k / 100.0) * 100)
    return {
        'house': building('house', 'housing', 'housing', [lv(0.275, m(3000), 18), lv(0.6, m(12000), 40), lv(0.9, m(30000), 70)],
                          max_count=10, grow=1.06),
        'school': building('school', 'care', 'education', [lv(0.708, m(8000), 60, .008), lv(1.534, m(30000), 130, .016), lv(2.242, m(80000), 230, .024)], max_count=3),
        'clinic': building('clinic', 'care', 'health', [lv(0.708, m(8000), 60, .008), lv(1.534, m(30000), 130, .016), lv(2.242, m(80000), 230, .024)], max_count=3),
        'waste': building('waste', 'utility', 'clean', [lv(0.59, m(7000), 150, .006), lv(1.298, m(25000), 330, .012), lv(2.006, m(70000), 590, .02)],
                          max_count=2, tags=['industrial'], reach=False),
        'park': building('park', 'utility', 'parks', [lv(0.472, m(5000), 55, .004), lv(1.18, m(20000), 120, .008), lv(1.77, m(60000), 200, .014)],
                         max_count=4, tags=['green']),
        'water': building('water', 'utility', 'water', [lv(0.65, m(7700), 90, .0066), lv(1.43, m(27500), 200, .013), lv(2.21, m(77000), 340, .022)],
                          max_count=2, reach=False),
        'police': building('police', 'utility', 'safety', [lv(0.708, m(8000), 80, .008), lv(1.534, m(30000), 180, .016), lv(2.242, m(80000), 300, .024)], max_count=1),
        'firestation': building('firestation', 'utility', 'fire', [lv(0.74, m(8400), 75, .009), lv(1.61, m(31500), 165, .018), lv(2.35, m(84000), 285, .027)], max_count=2),
        'shelter': building('shelter', 'utility', 'safety', [lv(0.7, m(8000), 75, .008), lv(1.55, m(30000), 170, .016), lv(2.25, m(80000), 290, .024)], max_count=1),
        'university': building('university', 'care', 'education', [lv(2.832, m(60000), 170, .024), lv(4.248, m(200000), 360, .044)], size='L', max_count=1),
        'shop': building('shop', 'commerce', 'trade', [lv(0.5, m(9000), 0, .002, 0.02), lv(1.2, m(35000), 0, .004, 0.045), lv(2.0, m(90000), 0, .007, 0.08)],
                         max_count=5, tags=['commerce'], grow=1.1),
        'workshop': building('workshop', 'commerce', 'trade', [lv(0.7, m(13000), 0, .008, 0.04), lv(1.6, m(45000), 0, .014, 0.09), lv(2.6, m(110000), 0, .022, 0.16)],
                             max_count=3, tags=['trade'], grow=1.12),
        'power': building('power', 'utility', 'power', [lv(0.71, m(8400), 90, .0075), lv(1.56, m(30000), 200, .015), lv(2.41, m(84000), 340, .024)],
                          max_count=2, tags=['industrial'], reach=False),
    }


def city4_buildings():
    k = 1.3
    b = common_buildings(k)
    m = lambda x: int(round(x * k / 100.0) * 100)
    b['dock'] = building('dock', 'commerce', 'trade', [lv(0.7, m(10000), 0, .004, 0.03), lv(1.6, m(40000), 0, .008, 0.07), lv(2.8, m(100000), 0, .012, 0.12)],
                         max_count=3, tags=['port', 'trade'], grow=1.12)
    b['warehouse'] = building('warehouse', 'commerce', 'trade', [lv(0.6, m(8000), 0, .004, 0.015), lv(1.4, m(30000), 0, .007, 0.035), lv(2.4, m(80000), 0, .011, 0.06)],
                              max_count=3, tags=['storage', 'trade'], grow=1.1)
    b['cannery'] = building('cannery', 'commerce', 'trade', [lv(0.8, m(12000), 0, .008, 0.04), lv(1.8, m(45000), 0, .014, 0.09), lv(3.0, m(110000), 0, .022, 0.15)],
                            max_count=2, tags=['industrial', 'food', 'trade'], grow=1.12)
    b['terminal'] = building('terminal', 'commerce', 'trade', [lv(3.5, m(80000), 0, .018, 0.10), lv(6.0, m(260000), 0, .03, 0.22)],
                             size='L', max_count=1, tags=['port', 'trade'])
    b['lighthouse'] = building('lighthouse', 'utility', 'safety', [lv(0.8, m(9000), 60, .006), lv(1.8, m(34000), 130, .012), lv(2.8, m(90000), 220, .018)],
                               max_count=1, tags=['beacon', 'landmark'])
    order = ['house', 'school', 'clinic', 'waste', 'park', 'power', 'water', 'police', 'firestation', 'shelter', 'lighthouse',
             'university', 'shop', 'workshop', 'dock', 'warehouse', 'cannery', 'terminal']
    for i, n in {'park': 3, 'shop': 3, 'workshop': 2, 'dock': 2, 'warehouse': 2, 'cannery': 2}.items():
        b[i]['maxCount'] = n
    return [b[i] for i in order]


def city5_buildings():
    k = 1.7
    b = common_buildings(k)
    m = lambda x: int(round(x * k / 100.0) * 100)
    b.pop('power')
    b['gasplant'] = building('gasplant', 'utility', 'power', [lv(0.55, m(6500), 110, .01), lv(1.2, m(24000), 240, .02), lv(1.9, m(66000), 400, .032)],
                             max_count=2, tags=['industrial', 'dirty'], reach=False)
    b['solar'] = building('solar', 'utility', 'power', [lv(0.85, m(9500), 60, .006), lv(1.9, m(34000), 135, .012), lv(3.0, m(95000), 230, .02)],
                          max_count=4, tags=['clean_energy', 'green'], reach=False)
    b['wind'] = building('wind', 'utility', 'power', [lv(0.8, m(9000), 55, .006), lv(1.8, m(33000), 125, .012), lv(2.9, m(92000), 215, .02)],
                         max_count=3, tags=['clean_energy'], reach=False)
    b['battery'] = building('battery', 'utility', 'power', [lv(0.9, m(10000), 35, .007), lv(2.0, m(36000), 80, .014), lv(3.1, m(98000), 140, .022)],
                            max_count=2, tags=['storage', 'clean_energy'], reach=False)
    b['recycling'] = building('recycling', 'utility', 'clean', [lv(1.0, m(11000), 170, .008), lv(2.2, m(40000), 360, .016), lv(3.4, m(105000), 640, .026)],
                              max_count=2, tags=['circular', 'green'], reach=False)
    b['solarpark'] = building('solarpark', 'utility', 'power', [lv(3.5, m(90000), 280, .02), lv(6.0, m(290000), 600, .036)],
                              size='L', max_count=1, tags=['clean_energy', 'green'], reach=False)
    order = ['house', 'school', 'clinic', 'waste', 'park', 'gasplant', 'solar', 'wind', 'battery', 'recycling', 'water', 'police',
             'firestation', 'shelter', 'university', 'solarpark', 'shop', 'workshop']
    for i, n in {'park': 3, 'shop': 3, 'workshop': 2, 'solar': 3, 'wind': 2}.items():
        b[i]['maxCount'] = n
    return [b[i] for i in order]


# --------------------------------------------------------------------------------------------------------------
# parcels (index = parcel index of assets/stages/stageN/city.json = tools/scene_def_r5.py).  First 28 = the places of
# city 3 (core 0-7, north 8-12, west 13-17, east 18-22, south 23-27), then the extra ones.
# --------------------------------------------------------------------------------------------------------------
CITY3_SIZE = [p['size'] for p in CITY3['parcels']]
CITY3_DIST = [p['district'] for p in CITY3['parcels']]

ZONES4 = ['housing', 'housing', 'housing', 'commerce', 'commerce', 'care', 'utility', 'utility',
          'commerce', 'care', 'utility', 'commerce', 'utility',
          'housing', 'housing', 'utility', 'care', 'utility',
          'housing', 'housing', 'housing', 'commerce', 'commerce',
          'commerce', 'commerce', 'commerce', 'utility', 'care',
          'housing', 'care', 'utility', 'commerce', 'housing', 'commerce']
EXTRA_DIST4 = ['core', 'core', 'north', 'west', 'east', 'south']
ZONES5 = ['housing', 'housing', 'housing', 'commerce', 'care', 'care', 'utility', 'utility',
          'commerce', 'care', 'utility', 'utility', 'utility',
          'housing', 'housing', 'utility', 'care', 'utility',
          'housing', 'housing', 'housing', 'commerce', 'utility',
          'utility', 'commerce', 'utility', 'care', 'care',
          'housing', 'utility', 'commerce', 'housing', 'housing', 'utility', 'utility', 'commerce', 'utility', 'care']
EXTRA_DIST5 = ['core', 'core', 'north', 'west', 'east', 'south', 'north', 'east', 'south', 'core']


def parcels_for(zones, extra_dist):
    dist = CITY3_DIST + extra_dist
    sizes = CITY3_SIZE + ['S'] * len(extra_dist)
    assert len(zones) == len(dist) == len(sizes), (len(zones), len(dist), len(sizes))
    return [{'size': s, 'zone': z, 'district': d} for z, d, s in zip(zones, dist, sizes)]


# --------------------------------------------------------------------------------------------------------------
# quests
# --------------------------------------------------------------------------------------------------------------
def q(spec):
    """'u0:2' upgrade lane 0 to 2 | 'b:house:3' | 'l:school:2' | 'c:12' collect | 'd:east' | 'p:80' | 's:62:90' |
    'cov:clean:80' | 'g:1' gold | 'v:1' vip | 'k:3' combo | 't:N' total"""
    p = spec.split(':')
    t = p[0]
    if t[0] == 'u' and len(t) > 1:
        return {'type': 'upgrade', 'lane': int(t[1:]), 'level': int(p[1])}
    if t == 'b':
        return {'type': 'build', 'building': p[1], 'count': int(p[2])}
    if t == 'l':
        return {'type': 'level', 'building': p[1], 'level': int(p[2])}
    if t == 'c':
        return {'type': 'collect', 'count': int(p[1])}
    if t == 'd':
        return {'type': 'district', 'district': p[1]}
    if t == 'p':
        return {'type': 'population', 'count': int(p[1])}
    if t == 's':
        return {'type': 'satisfaction', 'min': int(p[1]), 'seconds': int(p[2])}
    if t == 'cov':
        return {'type': 'coverage', 'need': p[1], 'min': int(p[2])}
    if t == 'g':
        return {'type': 'gold', 'count': int(p[1])}
    if t == 'v':
        return {'type': 'vip', 'count': int(p[1])}
    if t == 'k':
        return {'type': 'combo', 'count': int(p[1])}
    if t == 't':
        return {'type': 'total', 'target': float(p[1])}
    raise ValueError(spec)


QUESTS4 = ('u0:2 b:house:1 c:10 b:shop:1 b:school:1 u1:2 b:clinic:1 c:20 d:east b:house:3 b:dock:1 g:1 b:warehouse:1 p:70 u0:5 d:west '
           'b:waste:1 l:school:2 v:1 b:park:1 b:cannery:1 u1:4 b:power:1 c:35 b:water:1 b:house:6 cov:clean:80 l:dock:2 u2:3 d:north p:150 '
           'b:police:1 k:3 b:lighthouse:1 u2:6 l:clinic:2 b:university:1 s:62:90 d:south b:firestation:1 b:shop:3 u3:5 b:house:9 b:terminal:1 '
           'p:300 u3:8 l:terminal:2 u4:6 cov:parks:90 s:70:150 u4:9 l:warehouse:3 l:lighthouse:2 p:320 u2:12 u3:12 u4:12').split()
QUESTS5 = ('u0:2 b:house:1 c:10 b:shop:1 b:school:1 u1:2 b:clinic:1 c:20 d:east b:gasplant:1 b:house:3 g:1 b:water:1 b:workshop:1 p:80 d:west '
           'u0:5 b:waste:1 b:park:2 v:1 u1:4 b:solar:1 l:school:2 c:35 b:wind:1 b:house:6 cov:clean:80 b:recycling:1 u2:3 d:north p:180 '
           'b:police:1 k:3 b:battery:1 u2:6 l:solar:2 b:university:1 s:62:90 d:south b:firestation:1 l:recycling:2 u3:5 b:house:9 b:solarpark:1 '
           'p:360 u3:8 b:shelter:1 l:wind:2 u4:6 cov:parks:90 s:70:150 b:solar:3 u4:9 l:solar:3 l:solarpark:2 p:330 l:university:2 u2:12 u3:12 u4:12').split()


def first_use(quests):
    t, d = {}, {}
    for i, qq in enumerate(quests):
        if qq['type'] in ('build', 'level'):
            t.setdefault(qq['building'], i)
        if qq['type'] == 'district':
            d.setdefault(qq['district'], i)
    return t, d


def scenario(spec, events, final, extra_unlocks, fixed_by, early_districts):
    quests = [q(s) for s in spec]
    t, d = first_use(quests)
    # a type opens as its quest appears (quest i appears after max(0, i-2) claims); a few types open earlier by choice
    types = {'house': 0, 'school': 0, 'clinic': 1}
    for k, i in t.items():
        types[k] = min(types.get(k, 99), max(0, i - 2))
    for k, v in extra_unlocks.items():
        types[k] = min(types.get(k, 99), v)
    # districts open earlier than their quest: the lots must never run out before the quest that needs one
    districts = {k: min(max(0, i - 2), early_districts.get(k, 99)) for k, i in d.items()}
    # a scripted problem needs its fixing building to be buildable already (CityConfig checks it)
    evs = [{'after': max(a, types.get(fixed_by[kk], 0)), 'delay': dl, 'spawnProblem': kk} for a, dl, kk in events]
    return {'unlocks': {'types': types, 'districts': districts}, 'events': evs, 'final': final}


# --------------------------------------------------------------------------------------------------------------
# city json
# --------------------------------------------------------------------------------------------------------------
NOTE_CITY = ("City of stage {n} ({theme}). Same schema as city1.json (see its _note): soft zones, `neighbors` graph (generated by "
             "tool/gen_neighbors_r5.py from the parcel anchors of tools/scene_def_r5.py), adjacency in adjacency_r5.json block "
             "stage{n}. EXTRA KEYS (R5, ignored by the current parsers): `twist` = the new mechanic of the city ({twist}), `play` = "
             "per-city overrides merged over economy.json -> play (incident kinds, weights, finale options), `star3` = the "
             "mastery challenge of the third star, `spriteArt` = which sprites are new. New building ids need `bld_<id>_name/_desc` "
             "in ARB (l10n_r5.json) and sprites b_<sprite>_<level>.webp (assets/sprites). Generated by tool/gen_r5_content.py.")


def needs(share, base, power, water, safety, fire):
    return {
        'housing': {'weight': 1},
        'education': {'share': share, 'base': base, 'weight': 1},
        'health': {'share': share, 'base': base, 'weight': 1},
        'clean': {'share': share, 'base': base, 'weight': 1},
        'parks': {'share': share, 'base': base, 'weight': 0.7},
        'power': {'share': share, 'base': power, 'weight': 0.8},
        'water': {'share': share, 'base': water, 'weight': 0.8},
        'safety': {'share': round(share * 0.7, 2), 'base': safety, 'weight': 0.6},
        'fire': {'share': round(share * 0.6, 2), 'base': fire, 'weight': 0.5},
    }


def problems(min_cost):
    p = json.loads(json.dumps(CITY3['problems']))
    for v in p['kinds'].values():
        if 'minCost' in v:
            v['minCost'] = min_cost
    return p


def city_base(n, theme, twist_text):
    c = {'_note': NOTE_CITY.format(n=n, theme=theme, twist=twist_text), 'version': 2}
    c.update({k: json.loads(json.dumps(CITY1[k])) for k in ('indicatorTau', 'cosmeticBuildSeconds', 'satisfaction', 'efficiency',
                                                             'incomeMult', 'stars', 'budget', 'rent')})
    c['rent']['perResident'] = 0.0005
    return c


def build_city4(neighbors):
    c = city_base(4, 'Harbour town', 'trade contracts: goods are produced, stored and shipped before a deadline')
    c['needs'] = needs(1.5, 40, 200, 230, 190, 200)
    c['population'] = {'baseHousing': 55, 'startPopulation': 50, 'demandBase': 50, 'laneWeights': [2.0, 4.0, 7.0, 10.0, 14.0],
                       'growthPerSec': 0.9, 'growThreshold': 50, 'leaveThreshold': 40, 'leaveSeconds': 30, 'leavePerSec': 0.6,
                       'minPopulation': 30, 'milestones': [150, 300, 450]}
    c['buildings'] = city4_buildings()
    c['laneEffects'] = [{'lane': 2, 'need': 'clean', 'needPerLevel': 0.5}, {'lane': 3, 'need': 'parks', 'capacityPerLevel': 0.3, 'maxCapacity': 30},
                        {'lane': 4, 'need': 'education', 'capacityPerLevel': 0.2, 'maxCapacity': 20}]
    c['districts'] = [{'id': 'east', 'costMinutes': 1.5, 'minCost': 26000}, {'id': 'west', 'costMinutes': 1.95, 'minCost': 80000},
                      {'id': 'north', 'costMinutes': 2.4, 'minCost': 200000}, {'id': 'south', 'costMinutes': 3.0, 'minCost': 520000}]
    c['required'] = ['school', 'clinic', 'waste', 'park', 'power', 'water', 'police', 'firestation', 'shelter', 'lighthouse', 'dock', 'warehouse', 'cannery']
    c['neighbors'] = neighbors
    c['parcels'] = parcels_for(ZONES4, EXTRA_DIST4)
    c['problems'] = problems(8000)
    c['scenario'] = scenario(QUESTS4, events=[(1, 0, 'outbreak'), (9, 0, 'garbage'), (16, 45, 'blackout')],
                             final=[{'type': 'satisfaction', 'min': 76, 'seconds': 150}, {'type': 'population', 'count': 340},
                                    {'type': 'level', 'building': 'school', 'level': 3}, {'type': 'level', 'building': 'dock', 'level': 3},
                                    {'type': 'level', 'building': 'lighthouse', 'level': 2}, {'type': 'disasterDamage', 'min': 4}],
                             extra_unlocks={'shelter': 20, 'university': 30, 'shop': 2, 'workshop': 7, 'waste': 8, 'power': 12, 'police': 16, 'firestation': 18,
                                            'lighthouse': 20, 'cannery': 16, 'water': 14},
                             fixed_by={'outbreak': 'clinic', 'garbage': 'waste', 'blackout': 'power'},
                             early_districts={'east': 3, 'west': 8, 'north': 15, 'south': 24})
    c['twist'] = {
        'kind': 'contracts',
        'goods': {'fish': {'icon': 'ic_fish'}, 'tools': {'icon': 'ic_tools'}},
        'producers': {'cannery': {'good': 'fish', 'perMinute': [4, 9, 16]}, 'workshop': {'good': 'tools', 'perMinute': [3, 7, 12]}},
        'storage': {'base': 20, 'warehouse': [40, 100, 200]},
        'ships': {'dock': {'slots': [1, 1, 2], 'loadSeconds': [20, 14, 10]}, 'terminal': {'slots': [2, 3], 'loadSeconds': [8, 6]}},
        'adjacencyBoost': {'dock+warehouse': 0.25, 'dock+cannery': 0.2},
        'pacing': {'firstAfterSeconds': 420, 'minSeconds': 150, 'maxSeconds': 240, 'maxOpen': 2, 'noneDuringDisaster': True},
        'contracts': [
            {'id': 'fish_small', 'good': 'fish', 'amount': [12, 24], 'seconds': 300, 'rewardMinutesPerUnit': 0.12, 'lateFactor': 0.5, 'needs': ['cannery', 'dock']},
            {'id': 'fish_big', 'good': 'fish', 'amount': [40, 70], 'seconds': 480, 'rewardMinutesPerUnit': 0.14, 'lateFactor': 0.5, 'needs': ['cannery', 'dock', 'warehouse']},
            {'id': 'tools_small', 'good': 'tools', 'amount': [10, 18], 'seconds': 300, 'rewardMinutesPerUnit': 0.15, 'lateFactor': 0.5, 'needs': ['workshop', 'dock']},
            {'id': 'tools_big', 'good': 'tools', 'amount': [30, 50], 'seconds': 480, 'rewardMinutesPerUnit': 0.17, 'lateFactor': 0.5, 'needs': ['workshop', 'dock', 'warehouse']},
            {'id': 'mixed_liner', 'good': 'any', 'amount': [60, 100], 'seconds': 600, 'rewardMinutesPerUnit': 0.18, 'lateFactor': 0.4, 'needs': ['terminal']},
        ],
        'goals': [
            {'type': 'contractsDone', 'count': 3, 'afterQuests': 20},
            {'type': 'contractsDone', 'count': 8, 'afterQuests': 32},
            {'type': 'contractsDone', 'count': 15, 'afterQuests': 44},
        ],
        'finaleGoal': {'type': 'contractsDone', 'count': 20},
    }
    c['play'] = {
        'incidents': {
            'kinds': {
                'fog': {'crew': 'repair', 'handleSeconds': 9, 'deadlineSeconds': 50, 'spreadSeconds': 40, 'damageMinutes': 2.2, 'rewardMinutes': 0.5,
                        'targets': ['dock', 'terminal'], 'effect': 'contractDelay'},
                'crane_jam': {'crew': 'repair', 'handleSeconds': 8, 'deadlineSeconds': 50, 'spreadSeconds': 40, 'damageMinutes': 2.0, 'rewardMinutes': 0.4,
                              'targets': ['dock', 'warehouse', 'terminal']},
                'fish_spill': {'crew': 'medical', 'handleSeconds': 8, 'deadlineSeconds': 55, 'spreadSeconds': 40, 'damageMinutes': 1.8, 'rewardMinutes': 0.4,
                               'targets': ['cannery', 'shop', 'house']},
            },
            'weights': {'dock': 1.8, 'warehouse': 1.4, 'cannery': 1.5, 'terminal': 2.0, 'lighthouse': 1.2},
            'lighthouseRangeHops': 3,
        },
        'finale': {
            'kind': 'fog_storm',
            'options': [{'id': 'barrier', 'nameKey': 'p4_opt_seawall'}, {'id': 'generator', 'nameKey': 'p4_opt_beacons'},
                        {'id': 'crew', 'nameKey': 'p4_opt_tugs'}, {'id': 'shelter', 'nameKey': 'p4_opt_harbourhall'}],
            'threatKinds': ['fog', 'crane_jam', 'fire'],
            'warningSeconds': 180, 'prepSeconds': 45, 'waves': 3, 'waveSeconds': 30, 'waveShare': [0.25, 0.35, 0.4], 'deadlineSeconds': 24,
            'starsTwo': 0.5, 'starsThree': 0.85, 'rewardMinutesPerStar': 3.0,
        },
    }
    c['star3'] = {'id': 'm4_no_cannery_home', 'nameKey': 'p4_star3_name', 'descKey': 'p4_star3_desc',
                  'rule': {'type': 'neverAdjacent', 'a': 'industrial', 'b': 'house'}}
    c['spriteArt'] = {'new': ['dock', 'warehouse', 'cannery', 'lighthouse', 'terminal']}
    return c


def build_city5(neighbors):
    c = city_base(5, 'Green valley', 'carbon budget: dirty power is cheap, clean power and recycling keep the air clean')
    c['needs'] = needs(1.6, 45, 230, 260, 210, 220)
    c['population'] = {'baseHousing': 60, 'startPopulation': 55, 'demandBase': 55, 'laneWeights': [2.5, 5.0, 9.0, 13.0, 17.0],
                       'growthPerSec': 1.0, 'growThreshold': 50, 'leaveThreshold': 40, 'leaveSeconds': 30, 'leavePerSec': 0.6,
                       'minPopulation': 35, 'milestones': [180, 360, 540]}
    c['buildings'] = city5_buildings()
    c['laneEffects'] = [{'lane': 1, 'need': 'clean', 'capacityPerLevel': 0.4, 'maxCapacity': 40},
                        {'lane': 2, 'need': 'power', 'capacityPerLevel': 0.5, 'maxCapacity': 50},
                        {'lane': 4, 'need': 'education', 'capacityPerLevel': 0.2, 'maxCapacity': 20}]
    c['districts'] = [{'id': 'east', 'costMinutes': 1.5, 'minCost': 36000}, {'id': 'west', 'costMinutes': 1.95, 'minCost': 110000},
                      {'id': 'north', 'costMinutes': 2.4, 'minCost': 280000}, {'id': 'south', 'costMinutes': 3.0, 'minCost': 700000}]
    c['required'] = ['school', 'clinic', 'waste', 'park', 'gasplant', 'water', 'police', 'firestation', 'shelter', 'recycling', 'solar']
    c['neighbors'] = neighbors
    c['parcels'] = parcels_for(ZONES5, EXTRA_DIST5)
    c['problems'] = problems(11000)
    c['problems']['kinds']['blackout']['fixedBy'] = 'solar'
    c['scenario'] = scenario(QUESTS5, events=[(1, 0, 'outbreak'), (10, 0, 'garbage'), (18, 45, 'blackout')],
                             final=[{'type': 'satisfaction', 'min': 78, 'seconds': 150}, {'type': 'population', 'count': 350},
                                    {'type': 'level', 'building': 'school', 'level': 3}, {'type': 'level', 'building': 'solar', 'level': 3},
                                    {'type': 'level', 'building': 'recycling', 'level': 2}, {'type': 'disasterDamage', 'min': 4}],
                             extra_unlocks={'shelter': 20, 'university': 34, 'shop': 2, 'workshop': 10, 'solar': 18, 'gasplant': 7, 'waste': 9, 'police': 16,
                                            'firestation': 18, 'recycling': 16, 'water': 12},
                             fixed_by={'outbreak': 'clinic', 'garbage': 'waste', 'blackout': 'solar'},
                             early_districts={'east': 3, 'west': 9, 'north': 16, 'south': 26})
    c['twist'] = {
        'kind': 'carbon',
        'meter': {'max': 100, 'start': 30, 'tickSeconds': 5, 'smogAbove': 70, 'cleanBelow': 20},
        'allowance': {'base': 14, 'perResident': 0.035, 'note': 'carbon units per minute the valley may emit before the meter rises'},
        'emit': {'gasplant': [8, 16, 28], 'waste': [3, 5, 8], 'workshop': [2, 4, 7], 'shop': [0.5, 1, 1.5], 'house': [0.3, 0.6, 1.0]},
        'absorb': {'park': [2, 5, 9], 'recycling': [3, 7, 12], 'solarpark': [4, 9]},
        'meterRate': {'risePerUnitPerSecond': 0.02, 'fallPerUnitPerSecond': 0.03},
        'smog': {'incomeMult': 0.85, 'satisfaction': -6, 'afterSeconds': 60},
        'clean': {'incomeMult': 1.1, 'satisfaction': 3},
        'daylight': {'note': 'solar capacity x daylight (day/night cycle of 6 min); batteries carry the night',
                     'solarNight': 0.35, 'solarDay': 1.0, 'windConstant': 0.8, 'batteryNightShare': 0.5},
        'recyclingIncome': {'perUnitClean': 0.0004},
        'goals': [
            {'type': 'carbonBelow', 'max': 70, 'seconds': 120, 'afterQuests': 20},
            {'type': 'carbonBelow', 'max': 50, 'seconds': 180, 'afterQuests': 32},
            {'type': 'cleanPowerShare', 'min': 60, 'afterQuests': 36},
            {'type': 'carbonBelow', 'max': 35, 'seconds': 240, 'afterQuests': 46},
        ],
        'finaleGoal': {'type': 'cleanPowerShare', 'min': 80},
    }
    c['play'] = {
        'incidents': {
            'kinds': {
                'overheat': {'crew': 'repair', 'handleSeconds': 9, 'deadlineSeconds': 50, 'spreadSeconds': 40, 'damageMinutes': 2.4, 'rewardMinutes': 0.5,
                             'targets': ['gasplant', 'solar', 'battery', 'house']},
                'pump_fail': {'crew': 'repair', 'handleSeconds': 8, 'deadlineSeconds': 50, 'spreadSeconds': 40, 'damageMinutes': 2.0, 'rewardMinutes': 0.4,
                              'targets': ['water', 'park', 'house']},
                'grass_fire': {'crew': 'fire', 'handleSeconds': 10, 'deadlineSeconds': 45, 'spreadSeconds': 30, 'damageMinutes': 3.0, 'rewardMinutes': 0.6,
                               'targets': ['park', 'solar', 'wind', 'house']},
            },
            'weights': {'solar': 1.5, 'wind': 1.3, 'battery': 1.6, 'recycling': 1.4, 'gasplant': 1.8, 'solarpark': 2.0},
        },
        'finale': {
            'kind': 'heat_drought',
            'options': [{'id': 'barrier', 'nameKey': 'p5_opt_shade'}, {'id': 'generator', 'nameKey': 'p5_opt_reserve'},
                        {'id': 'crew', 'nameKey': 'p5_opt_waterteam'}, {'id': 'shelter', 'nameKey': 'p5_opt_coolhall'}],
            'threatKinds': ['overheat', 'pump_fail', 'grass_fire'],
            'warningSeconds': 180, 'prepSeconds': 45, 'waves': 3, 'waveSeconds': 30, 'waveShare': [0.25, 0.35, 0.4], 'deadlineSeconds': 24,
            'starsTwo': 0.5, 'starsThree': 0.85, 'rewardMinutesPerStar': 3.0,
        },
    }
    c['star3'] = {'id': 'm5_no_gas_at_end', 'nameKey': 'p5_star3_name', 'descKey': 'p5_star3_desc',
                  'rule': {'type': 'noneStanding', 'building': 'gasplant'}}
    c['spriteArt'] = {'new': ['solar', 'wind', 'battery', 'recycling', 'solarpark', 'gasplant']}
    return c


# --------------------------------------------------------------------------------------------------------------
# stage json
# --------------------------------------------------------------------------------------------------------------
NOTE_STAGE = ("Stage {n} ({theme}). Same schema as stage1.json (see its _note). cap = {cap} big levels per building, {g} levelGates "
              "(level -> finished city buildings needed before ANY lane may reach it). Lane ids {ids} are NEW BuildingId names (ids.dart + "
              "ARB building<Id> + plot art p0..p4 of assets/stages/stage{n}); `timeTarget` = plan 3.6 window (minutes) for the ad-watching "
              "bot, no-ads player within noAdsRatio of it. Generated by tool/gen_r5_content.py (numbers tuned in tool/r5_calib.json).")

GATES = {3: 2, 4: 4, 5: 6, 6: 8, 7: 10, 8: 13, 9: 16, 10: 19, 11: 22, 12: 26}
LANE_IDS4 = ['fishery', 'tradehouse', 'shipyard', 'ferry', 'harbour']
LANE_IDS5 = ['greenhouse', 'ecomarket', 'solarfarm', 'techlab', 'ecotower']


def build_stage(n, theme, env, accent, ids, spec, window):
    p = PARAMS
    lanes = p['lanes%d' % n]
    s = {'_note': NOTE_STAGE.format(n=n, theme=theme, cap=12, g=len(GATES), ids=', '.join(ids)), 'id': n, 'env': env, 'accent': accent,
         'cap': 12, 'levelForms': [1, 4, 8], 'startCoins': p['start%d' % n], 'freeBuilding': 0,
         'buildings': [{'id': i, 'baseIncome': inc, 'baseCost': cost, 'costGrowth': g} for i, (inc, cost), g in zip(ids, lanes, p['growth%d' % n])],
         'milestones': [{'level': l, 'mult': 2.0} for l in range(2, 13, 2)]}
    rewards = p.get('rewards%d' % n)
    s['quests'] = [dict(q(x)) for x in spec]
    if rewards:
        for qq, r in zip(s['quests'], rewards):
            qq['reward'] = r
    s['levelGates'] = {str(l): v for l, v in GATES.items()}
    s['migration'] = {'oldCap': 0, 'gems': 0}
    s['timeTarget'] = {'adsMinutes': window, 'noAdsRatio': [1.15, 1.5]}
    return s


def main():
    nb = {}
    for n in (4, 5):
        out = subprocess.run([sys.executable, os.path.join(ROOT, 'tool', 'gen_neighbors_r5.py'), str(n)], capture_output=True, text=True, cwd=ROOT).stdout
        nb[n] = [json.loads(line.split(' ', 1)[1]) for line in out.strip().splitlines()]
    dump('city4.json', build_city4(nb[4]))
    dump('city5.json', build_city5(nb[5]))
    dump('stage4.json', build_stage(4, 'Harbour', 'port', '#1FA3B8', LANE_IDS4, QUESTS4, [250, 300]))
    dump('stage5.json', build_stage(5, 'Green valley', 'green', '#58B947', LANE_IDS5, QUESTS5, [310, 370]))
    import r5_data
    dump('adjacency_r5.json', r5_data.adjacency())
    dump('requests_r5.json', r5_data.requests())
    dump('l10n_r5.json', r5_data.l10n())
    print('written city4/5, stage4/5, adjacency_r5, requests_r5, l10n_r5')


if __name__ == '__main__':
    main()
