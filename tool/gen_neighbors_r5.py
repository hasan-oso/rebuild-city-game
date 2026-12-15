#!/usr/bin/env python3
"""Rework R5 copy of tool/gen_neighbors.py for the new cities 4 and 5 (the original is untouched and also works for
any city whose assets/stages/stageN/city.json exists). Reads the parcel anchors of assets/stages/stageN/city.json when
that file exists, else the parcel table of tools/scene_def_r5.py (same numbers: scene_def.parcels).  Two parcels are
neighbours when closer than THRESH frame px; a parcel with fewer than MINDEG neighbours is linked to its nearest ones.
  python tool/gen_neighbors_r5.py 4            # prints the graph
  python tool/gen_neighbors_r5.py 4 --write    # writes the "neighbors" line of assets/config/city4.json
"""
import json, math, os, re, sys
THRESH, MINDEG = 760, 2


def anchors(n):
    path = f'assets/stages/stage{n}/city.json'
    if os.path.exists(path):
        art = json.load(open(path, encoding='utf8'))
        return {p['i']: p['anchor'] for p in art['parcels']}
    sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'tools'))
    import scene_def as SD
    import scene_def_r5  # noqa: F401  (registers stages 4 and 5)
    return {p['i']: list(p['anchor']) for p in SD.parcels(n)}


def graph(n):
    P = anchors(n)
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
    return [sorted(g[i]) for i in range(N)]


if __name__ == '__main__':
    n = int(sys.argv[1])
    lst = graph(n)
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
