"""Independent reference audit for the immutable 64 px spatial grid.

Compare broad-phase candidates after narrow-phase geometry with a full scan.
This checks selection/order from the authored JSON, not GDScript execution,
collision rays, combat state, CPU timing, or Android performance.
"""
from pathlib import Path
from math import floor
import json

ROOT = Path(__file__).resolve().parents[1]
CELL = 64.0

def cell(p):
    return tuple(floor(x / CELL) for x in p)

def build(points):
    buckets = {}
    for index, point in enumerate(points):
        buckets.setdefault(cell(point), []).append(index)
    return buckets

def query(buckets, center, half):
    lo = cell(tuple(p - h for p, h in zip(center, half)))
    hi = cell(tuple(p + h for p, h in zip(center, half)))
    candidates = []
    for x in range(lo[0], hi[0] + 1):
        for y in range(lo[1], hi[1] + 1):
            candidates.extend(buckets.get((x, y), []))
    return sorted(candidates)

def position(p):
    return p[0] * 16, p[1] * 16

def main():
    fixture = [(64,64), (-.5,0), (63.9,64), (-64,0), (0,0)]
    buckets = build(fixture)
    assert query(buckets, (0,0), (64,64)) == [0,1,2,3,4]
    assert query(buckets, (-64,0), (0,0)) == [1,3]
    assert query(buckets, (-64.01,0), (0,0)) == []
    assert query(buckets, (0,0), (0,0)) == [4]
    assert query(buckets, (64,64), (0,0)) == [0]
    assert [i for i in query(buckets, (-64,0), (0,0)) if fixture[i] == (-64,0)] == [3]
    samples = pick_before = pick_after = crate_before = crate_after = 0
    for number in range(1,31):
        d = json.loads((ROOT / "levels" / f"{number:02}.json").read_text(encoding="utf-8"))
        pickups = [position(p) for p in d["coins"] + d["gems"] + ([d["key"]] if "key" in d else [])]
        crates = [position(p) for p in d.get("crates", [])]
        pg, cg = build(pickups), build(crates)
        probes = [position(d["spawn"]), position(d["goal"])]
        for x,y in pickups:
            probes.extend([(x,y), (x+15,y), (x,y-15)])
        probes.extend(crates)
        probes.extend(((x+w/2)*16,y*16-8) for x,y,w,h in d["ground"])
        probes.extend((d["width"]*16+640+(x+w/2)*16,y*16-8)
                      for x,y,w,h in d.get("bonus",{}).get("ground",[]))
        for x,y in probes:
            pc = query(pg,(x,y),(15,15))
            cc = query(cg,(x,y),(57,22))
            def pick(i):
                return (pickups[i][0]-x)**2+(pickups[i][1]-y)**2 < 225
            def crate(i):
                return abs(crates[i][0]-x)<=57 and abs(crates[i][1]-y)<=22
            assert [i for i in pc if pick(i)] == [i for i in range(len(pickups)) if pick(i)], (number,x,y,"pickup")
            assert [i for i in cc if crate(i)] == [i for i in range(len(crates)) if crate(i)], (number,x,y,"crate")
            samples += 1
            pick_before += len(pickups)
            pick_after += len(pc)
            crate_before += len(crates)
            crate_after += len(cc)
    assert samples > 0 and pick_after < pick_before and crate_after < crate_before
    print(f"Independent interaction audit: {samples} samples across 30 stages; zero mismatches")
    print(f"Pickup candidates: {pick_before} -> {pick_after}")
    print(f"Crate candidates: {crate_before} -> {crate_after}")

if __name__ == "__main__":
    main()
