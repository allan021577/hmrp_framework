# Reads the node dump, writes roads.npz: node positions/flags and edges (land only)
import json, sys, numpy as np
src, out = sys.argv[1], sys.argv[2]
cells = json.load(open(src))
pos = {}; flags = {}; edges = set(); names = {}
def key(area, nid): return (area, nid)
for c in cells:
    a = c['AreaId']
    for n in c['Nodes'] or []:
        k = key(a, n['Id'])
        p = n['Position']; pos[k] = (p['X'], p['Y'], p['Z'])
        flags[k] = (n['IsOnWater'], n['IsFreeway'], n['IsBackroad'], n['IsGravelRoad'], n['IsValidForGps'], n['IsPedCrossway'])
        for cn in n.get('ConnectedNodes') or []:
            m = cn['Node']; mp = m['Position']
            # a segment takes its street's name; at a junction one end may be unnamed ('0')
            na, nb = n['StreetName'], m['StreetName']
            na, nb = ('' if na in ('0', '') else na), ('' if nb in ('0', '') else nb)
            nm = na if na == nb else (na or nb if not (na and nb) else '')
            if nm and nm not in names: names[nm] = len(names) + 1
            edges.add((p['X'], p['Y'], p['Z'], mp['X'], mp['Y'], mp['Z'],
                       int(m['IsOnWater'] or n['IsOnWater']), int(m['IsFreeway'] and n['IsFreeway']),
                       int(m['IsBackroad'] or n['IsBackroad']), int(m['IsGravelRoad'] or n['IsGravelRoad']),
                       int(m['IsValidForGps'] and n['IsValidForGps']),
                       cn.get('LaneCountForward', 1) + cn.get('LaneCountBackward', 0), names.get(nm, 0)))
E = np.array(sorted(edges), dtype=np.float32)
P = np.array([list(pos[k]) + [int(v) for v in flags[k]] for k in pos], dtype=np.float32)
np.savez_compressed(out, edges=E, nodes=P, names=np.array([''] + sorted(names, key=names.get)))
print('nodes', len(P), 'edges', len(E), 'x', P[:,0].min(), P[:,0].max(), 'y', P[:,1].min(), P[:,1].max())
print('water nodes', int(P[:,3].sum()), 'freeway', int(P[:,4].sum()), 'gravel', int(P[:,6].sum()))
