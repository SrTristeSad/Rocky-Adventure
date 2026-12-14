"""Static project/data checks. Not a Godot runtime test."""
from pathlib import Path
import json, math, re

ROOT = Path(__file__).resolve().parents[1]
errors = []
def check(ok, message):
    if not ok:
        errors.append(message)

def load_levels():
    return [json.loads(p.read_text(encoding='utf-8')) for p in sorted((ROOT/'levels').glob('*.json'))]

def validate_level(index, d):
    tag = f'level {index}: {d["name"]}'
    w,h = d['width'],d['height']
    for key in ('ground','water','sand','lava','hazards','fragile','moving','wind'):
        for a in d.get(key,[]):
            check(len(a)>=4 and 0<=a[0]<w and 0<=a[1]<h and a[2]>0 and a[3]>0 and a[0]+a[2]<=w and a[1]+a[3]<=h, f'{tag}: invalid {key}: {a}')
    for key in ('coins','gems','checkpoints','switches'):
        for x,y in d.get(key,[]):
            check(0<=x<w and 0<=y<h,f'{tag}: invalid {key}: {x,y}')
    for a in d.get("crates", []):
        check(len(a)==3 and a[2] in ("coin", "repair"), f"{tag}: invalid crate {a}")
        check(any(g[0]<=a[0]<=g[0]+g[2] and g[1]==a[1] for g in d["ground"]), f"{tag}: unsupported crate {a}")
    check(len(d['gems'])==3,f'{tag}: expected 3 crystals')
    check((ROOT/'assets'/'rocky'/'Tilesets'/('tileset_'+d['theme']+'.png')).exists(),f'{tag}: tileset')
    for a in d.get('enemies',[]):
        check(0<=a[2]<=a[0]<=a[3]<w and 0<=a[1]<h,f'{tag}: enemy route {a}')
        check((ROOT/'assets'/'rocky'/'Enemies'/(a[4]+'.png')).exists(),f'{tag}: enemy sprite {a[4]}')
    for a in d.get('decor',[]):
        check((ROOT/'assets'/'rocky'/'Deco'/(a[2]+'.png')).exists(),f'{tag}: decor {a[2]}')
    for name in ['spawn','goal']:
        x,y=d[name]
        check(any(a[0]<=x<=a[0]+a[2] and a[1]==y for a in d['ground']),f'{tag}: {name} does not rest on terrain')
    for a in d.get('checkpoints',[])+d.get('switches',[]):
        check(any(g[0]<=a[0]<=g[0]+g[2] and g[1]==a[1] for g in d['ground']),f'{tag}: unsupported checkpoint/switch {a}')
    # Approximate jump connectivity: surface edges and idealized ballistic travel.
    # Includes moving platform endpoints but does not simulate timing or collisions.
    if d['theme']!='water':
        spans=[(a[0]*16,(a[0]+a[2])*16,a[1]*16) for a in d['ground']+d.get('fragile',[])]
        for a in d.get('moving',[]):
            spans.extend([(a[0]*16,(a[0]+a[2])*16,a[1]*16),((a[0]+a[4])*16,(a[0]+a[4]+a[2])*16,(a[1]+a[5])*16)])
        def contains(s,p):
            return s[0]<=p[0]*16<=s[1] and s[2]==p[1]*16
        def can_jump(a,b):
            dy=b[2]-a[2]
            disc=258**2+2*540*dy
            if disc<0: return False
            travel_time=(258+math.sqrt(disc))/540
            gap=max(0,b[0]-a[1],a[0]-b[1])
            return gap<=115*travel_time+6
        reachable={i for i,s in enumerate(spans) if contains(s,d['spawn'])}
        while True:
            new=reachable|{j for i in reachable for j,b in enumerate(spans) if can_jump(spans[i],b)}
            if new==reachable: break
            reachable=new
        for p in [d['goal']]+d.get('switches',[]):
            check(any(contains(spans[i],p) for i in reachable),f'{tag}: approximate jump route cannot reach {p}')
    else:
        check('key' in d and 'gate' in d and len(d.get('water',[]))>0,f'{tag}: water objective incomplete')
    if d.get('gate'):
        check(any(k in d for k in ('switches','key','boss')),f'{tag}: no unlock condition')
    print(f'OK data inspected: {tag} ({len(d["ground"])} terrain rectangles)')

levels=load_levels()
check(len(levels)==6,'expected six maps')
check(len({d['theme'] for d in levels})==6,'duplicate biome')
for i,d in enumerate(levels,1): validate_level(i,d)
for p in (ROOT/'scripts').glob('*.gd'):
    s=p.read_text(encoding='utf-8')
    for path in re.findall(r'"res://([^"\n]+)"',s):
        if path.endswith(('.gd','.tscn','.png')) and '%' not in path:
            check((ROOT/path).exists(),f'{p.name}: missing {path}')
    # Check all literal asset references; dynamic art references are checked by map/animation manifests.
    for path in re.findall(r'"((?:rocky|bot)/[^"\n]+\.png)"',s):
        check((ROOT/'assets'/path).exists(),f'{p.name}: missing asset {path}')
    for i,line in enumerate(s.splitlines(),1):
        check(not line.startswith(' '),f'{p.name}:{i}: spaces instead of tabs')
for n in ['idle','run','charge','attack','hit','death','transition to charge']:
    check((ROOT/'assets'/'bot'/(n+'.png')).is_file(),f'missing player animation {n}')
hero = (ROOT/'scripts'/'hero.gd').read_text(encoding='utf-8')
check('"bot/" + n + ".png"' in hero, 'hero must use Ball and Chain Bot')
check('slime_blue.png' not in hero, 'hero must not use slime sprite')
check('func can_hit(' in hero, 'chain attack missing')
check("world.chain_clear(" in hero, "chain wall obstruction missing")
check('hero.can_hit(s)' in (ROOT/"scripts"/"world.gd").read_text(encoding="utf-8"), "chain switches missing")
check('bind_key("attack"' in (ROOT/'scripts'/'game.gd').read_text(encoding='utf-8'), 'attack input missing')
if errors:
    print('\n'.join(errors))
    raise SystemExit(1)
print('PASS: six level manifests, static resource references, supported checkpoints and approximate land routes.')
print('NOT TESTED: Godot parser, rendering, runtime input, collisions, boss timing, export.')

# Additional v0.4 checks. PNG dimensions require no third-party package.
import ast, struct

def png_size(path):
    with path.open('rb') as f:
        header = f.read(24)
    assert header[:8] == b'\x89PNG\r\n\x1a\n'
    return struct.unpack('>II',header[16:24])

profiles_src=(ROOT/'scripts'/'enemy.gd').read_text(encoding='utf-8').split('const PROFILES: Dictionary = ',1)[1].split('\nvar world',1)[0]
profiles=ast.literal_eval(profiles_src.replace('false','False').replace('true','True'))
for level in levels:
    for x,y,left,right,kind in level['enemies']:
        assert kind in profiles, f'Unknown enemy profile: {kind}'
        cw,ch,faces,row,count,speed,hp,behavior=profiles[kind]
        iw,ih=png_size(ROOT/'assets'/'rocky'/'Enemies'/(kind+'.png'))
        assert cw*count<=iw and ch*(row+1)<=ih, f'Invalid enemy animation atlas: {kind}'
        assert left<=x<=right
        if behavior=='turret':
            assert left==right, f'Turret must not walk: {kind}'
        if behavior in ('hop','lunge','turret'):
            assert any(g[0]<=left<=right<=g[0]+g[2] and g[1]==y for g in level['ground']), f'Enemy patrol outside ground: {level["name"]} {kind} {left,right,y}'
assert profiles['snake'][2] is False and profiles['shark'][2] is False and profiles['penguin'][2] is True
assert profiles['cactus'][7]=='turret' and profiles['cannon'][7]=='turret'
assert png_size(ROOT/'assets'/'ui'/'overworld.png')==(240,135)
req_match=re.search(r'const REQUIREMENTS: Array = (\[.*\])', (ROOT/'scripts'/'game.gd').read_text(encoding='utf-8'))
req=ast.literal_eval(req_match.group(1))
assert len(req)==6 and req[0]==[] and req[5]==[3,4]
def available(i,done): return i in done or all(k in done for k in req[i])
assert [i for i in range(6) if available(i,set())]==[0]
assert [i for i in range(6) if available(i,{0})]==[0,1,2]
assert not available(5,{0,1,2,3}) and not available(5,{0,1,2,4})
assert available(5,{0,1,2,3,4})
world_src=(ROOT/'scripts'/'world.gd').read_text(encoding='utf-8')
assert 'var attempts: int = 3' in world_src and 'func restore_checkpoint()' in world_src
assert 'snapshot["taken"]' in world_src and 'snapshot["defeated"]' in world_src and 'snapshot["switches"]' in world_src
print('PASS: sprite atlas dimensions, opposite-facing profiles, stationary turrets, grounded patrols, overworld prerequisites, checkpoint restore structure.')
