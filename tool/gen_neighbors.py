#!/usr/bin/env python3
"""Writes the `neighbors` graph (and, with --zones, nothing else) of a city from the parcel anchors of
assets/stages/stageN/city.json: two parcels are neighbours when they are closer than THRESH frame px; a parcel with
fewer than MINDEG neighbours is linked to its nearest ones. Review the result by hand (printed). Usage:
  python tool/gen_neighbors.py 1        # prints the graph
  python tool/gen_neighbors.py 1 --write  # rewrites the "neighbors" line of assets/config/city1.json
"""
import json, math, re, sys
THRESH, MINDEG = 760, 2
n = int(sys.argv[1])
art = json.load(open(f'assets/stages/stage{n}/city.json', encoding='utf8'))
P = {p['i']: p['anchor'] for p in art['parcels']}
N = len(P)
g = {i: set() for i in range(N)}
for i in range(N):
    for k in range(i + 1, N):
        if math.dist(P[i], P[k]) <= THRESH:
            g[i].add(k); g[k].add(i)
for i in range(N):
    for d, k in sorted((math.dist(P[i], P[k]), k) for k in range(N) if k != i):
        if len(g[i]) >= MINDEG:
            break
        g[i].add(k); g[k].add(i)
lst = [sorted(g[i]) for i in range(N)]
for i, l in enumerate(lst):
    print(i, l)
if '--write' in sys.argv:
    path = f'assets/config/city{n}.json'
    s = open(path, encoding='utf8', newline='').read()
    line = '  "neighbors": ' + json.dumps(lst) + ',\n'
    if '"neighbors"' in s:
        s = re.sub(r'  "neighbors": .*\n', lambda m: line, s)
    else:
        s = s.replace('  "parcels": [', line + '  "parcels": [', 1)
    open(path, 'w', encoding='utf8', newline='').write(s)
