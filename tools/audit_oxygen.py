"""Approximate oxygen access on a half-tile grid, not a gameplay simulation.

Uses the 14x24 hero body and its head offset. Assumes full reservoirs and
constant axial swim speed; ignores acceleration, moving actors, currents,
attack delays, and return routes outside a pool. Targets are candidate contact
positions, not guaranteed interactions. Reports shortest time from a nearby
position to a breathing cell. Does not estimate completion time.
"""
from heapq import heappush, heappop
from pathlib import Path
import json
import math

ROOT = Path(__file__).resolve().parents[1]

def overlap(a, b):
    return a[0] < b[0]+b[2] and a[0]+a[2] > b[0] and a[1] < b[1]+b[3] and a[1]+a[3] > b[1]

def inside(p, a):
    return a[0] <= p[0] < a[0]+a[2] and a[1] <= p[1] < a[1]+a[3]

def assess(d):
    results = []
    for x,y,w,h in d["water"]:
        cells = set()
        breath = set()
        obstacles = d["ground"] + d.get("hazards", [])
        for xi in range(math.ceil((x+.5)*2), math.floor((x+w-.5)*2)+1):
            for yi in range(math.ceil((y+.25)*2), math.floor((y+h)*2)+1):
                px,py=xi/2,yi/2
                if any(overlap((px-.4375,py-1.5,.875,1.5),g) for g in obstacles):
                    continue
                cell=(xi,yi)
                cells.add(cell)
                if py-.75<y or any(inside((px,py-.75),a) for a in d.get("air_pockets",[])):
                    breath.add(cell)
        distances={p:0.0 for p in breath}
        heap=[(0.0,p) for p in breath]
        # All initial costs are zero; tuple ordering does not matter at equal cost.
        from heapq import heapify
        heapify(heap)
        while heap:
            cost,(xi,yi)=heappop(heap)
            if cost>distances[(xi,yi)]:
                continue
            # Traverse the reverse edges: a cell below air swims upward at 85 px/s.
            for dx,dy in ((1,0),(-1,0),(0,1),(0,-1)):
                p=(xi+dx,yi+dy)
                if p not in cells:
                    continue
                nxt=cost+8/(92 if dx else (85 if dy>0 else 101))
                if nxt<distances.get(p,math.inf):
                    distances[p]=nxt
                    heappush(heap,(nxt,p))
        targets=([("key",d["key"])] if "key" in d else [])
        targets += [(f"switch{j+1}",p) for j,p in enumerate(d.get("switches",[]))]
        targets += [(f"gem{j+1}",p) for j,p in enumerate(d["gems"])]
        for name,p in targets:
            if not inside(p,(x,y,w,h)):
                continue
            cost=min((t for (xi,yi),t in distances.items() if math.hypot(xi/2-p[0],yi/2-.5-p[1])<=1),default=math.inf)
            results.append((name,cost))
    return results

def main():
    for number in range(16,21):
        d=json.loads((ROOT/"levels"/f"{number:02}.json").read_text(encoding="utf-8"))
        result=assess(d)
        assert result and all(math.isfinite(t) and t<12 for _,t in result), (number,result)
        print(f"{number}: {d['name']} | "+", ".join(f"{n}={t:.2f}s" for n,t in result))
    print("PASS: approximate breathing access for all audited underwater objectives.")

if __name__=="__main__":
    main()
