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
    for key in ('ground','water','sand','lava','hazards','fragile','moving','wind','pulse','air_pockets'):
        for a in d.get(key,[]):
            check(len(a)>=4 and 0<=a[0]<w and 0<=a[1]<h and a[2]>0 and a[3]>0 and a[0]+a[2]<=w and a[1]+a[3]<=h, f'{tag}: invalid {key}: {a}')
    for key in ('coins','gems','checkpoints','switches','springs'):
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
        tree_surfaces=[[t['root'][0],t['root'][1],t['length'],1] for t in d.get('tree_bridges',[])]
        suspended=[[b['deck'][0],b['landing_y'],b['deck'][2],b['deck'][3]] for b in d.get('suspended_bridges',[])]
        spans=[(a[0]*16,(a[0]+a[2])*16,a[1]*16) for a in d['ground']+d.get('fragile',[])+tree_surfaces+suspended]
        rides=[]
        for a in d.get('moving',[]):
            rides.append((len(spans),len(spans)+1))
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
            for a,b in rides:
                if a in new or b in new: new.update([a,b])
            if new==reachable: break
            reachable=new
        for p in [d['goal']]+d.get('switches',[]):
            check(any(contains(spans[i],p) for i in reachable),f'{tag}: approximate jump route cannot reach {p}')
        if 'key' in d:
            x,y=d['key'];check(any(spans[i][0]<=x*16<=spans[i][1] and 0<=spans[i][2]-y*16<=48 for i in reachable), f'{tag}: key has no reachable supporting surface')
    else:
        check(len(d.get('water',[]))>0,f'{tag}: water missing')
        for a in d.get('air_pockets',[]):
            check(any(b[0]<=a[0] and b[1]<=a[1] and a[0]+a[2]<=b[0]+b[2] and a[1]+a[3]<=b[1]+b[3] for b in d['water']),f'{tag}: air pocket outside water')
    if d.get('gate'):
        check(any(k in d for k in ('switches','key','boss','clear_enemies')),f'{tag}: no unlock condition')
    print(f'OK data inspected: {tag} ({len(d["ground"])} terrain rectangles)')

levels=load_levels()
check(len(levels)==30,'expected thirty maps')
check(len({json.dumps(d['ground'],sort_keys=True) for d in levels})==30,'duplicate terrain layouts')
check(len({d['name'] for d in levels})==30,'duplicate names')
check(all(d['region']==i//5+1 and d['stage']==i%5+1 for i,d in enumerate(levels)), 'incorrect region or stage metadata')
check([i for i,d in enumerate(levels) if d.get('final_core')]==[29], 'core must appear only at the finale')
check(all(len({d['theme'] for d in levels[i:i+5]})==1 for i in range(0,30,5)), 'region theme mismatch')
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
check('"bot/" + n + ".png"' in hero, 'legacy art fallback missing')
check('slime_blue.png' not in hero, 'hero must not use slime sprite')
check('func can_hit(' in hero, 'chain attack missing')
check("world.chain_clear(" in hero, "chain wall obstruction missing")
check('hero.can_hit(s)' in (ROOT/"scripts"/"world.gd").read_text(encoding="utf-8"), "chain switches missing")
check('bind_key("attack"' in (ROOT/'scripts'/'game.gd').read_text(encoding='utf-8'), 'attack input missing')
if errors:
    print('\n'.join(errors))
    raise SystemExit(1)
print('PASS: thirty distinct level manifests, static resource references, supported checkpoints and approximate land routes.')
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
def requirements(i):
    base=i//5*5
    return ([] if base==0 else [base-1]) if i%5==0 else ([base] if i%5 in (1,2) else ([base+1,base+2] if i%5==3 else [base+3]))
def available(i,done): return all(k in done for k in requirements(i))
assert [i for i in range(30) if available(i,set())]==[0]
for base in range(0,30,5):
    done=set(range(base))
    assert available(base,done)
    done.add(base)
    assert available(base+1,done) and available(base+2,done) and not available(base+3,done)
    done.add(base+2)
    assert not available(base+3,done)
    done.add(base+1)
    assert available(base+3,done) and not available(base+4,done)
    done.add(base+3)
    assert available(base+4,done)
    if base+5<30: assert not available(base+5,done)
assert all(available(i,set(range(i))) for i in range(30))
assert 'const LEVELS: int = 30' in (ROOT/'scripts'/'game.gd').read_text(encoding='utf-8')
assert 'rocky_campaign.cfg' in (ROOT/'scripts'/'game.gd').read_text(encoding='utf-8')
for d in levels:
    for x,y in d.get('springs',[]):
        assert any(g[0]<=x<=g[0]+g[2] and g[1]==y for g in d['ground']), f'Unsupported spring {d["name"]}: {x,y}'
    for x,y,w,h,period,offset in d.get('pulse',[]):
        assert period>=2.0 and offset>=0, f'Invalid pulse {d["name"]}'
    if d.get('clear_enemies'): assert d.get('enemies') and d.get('gate')
    if d.get('time_limit'): assert d['time_limit']>=20
world_src=(ROOT/'scripts'/'world.gd').read_text(encoding='utf-8')
assert 'var attempts: int = 3' in world_src and 'func restore_checkpoint()' in world_src
assert 'snapshot["taken"]' in world_src and 'snapshot["defeated"]' in world_src and 'snapshot["switches"]' in world_src
print('PASS: sprite atlas dimensions, opposite-facing profiles, stationary turrets, grounded patrols, campaign prerequisites, springs, pulse timing, checkpoint restore structure.')

# v0.6: mechanical anchors and saw rails. This models clear placement, not runtime input.
assert [i for i,d in enumerate(levels,1) if d.get('anchors')]==[2,7,12,13,22,26,28]
assert [i for i,d in enumerate(levels,1) if d.get('saws')]==[8,23,29]
for d in levels:
    anchors=d.get('anchors',[])
    assert len({tuple(a) for a in anchors})==len(anchors)
    for x,y in anchors:
        assert 1<=x<d['width']-1 and 1<=y<d['height']-1
        assert not any(a[0]<=x<a[0]+a[2] and a[1]<=y<a[1]+a[3] for a in d['ground']), (d['name'],x,y,'anchor inside terrain')
        # A player chest on a nearby surface must be able to get within range.
        surfaces=d['ground']+d.get('fragile',[])+d.get('moving',[])
        for bridge in d.get('suspended_bridges',[]):
            x,y,w,h=bridge['deck']
            surfaces.extend([[x,y,w,h],[x,bridge['landing_y'],w,h]])
        possible=[]
        for a in surfaces:
            px=max(a[0]+0.5,min(a[0]+a[2]-0.5,x))
            dy=a[1]-0.75-y
            if dy>0.625 and math.hypot(px-x,dy)*16<=132:
                possible.append(a)
        assert possible, (d['name'],x,y,'anchor has no nearby standing surface')
    for x,y,dx,dy,period,offset in d.get('saws',[]):
        assert (dx==0)!=(dy==0) and period>=2.0 and offset>=0
        radius=13/16
        x1,x2=min(x,x+dx)-radius,max(x,x+dx)+radius
        y1,y2=min(y,y+dy)-radius,max(y,y+dy)+radius
        assert 0<=x1<x2<=d['width'] and 0<=y1<y2<=d['height']
        for a in d['ground']+([d['gate']] if d.get('gate') else []):
            assert not (x1<a[0]+a[2] and x2>a[0] and y1<a[1]+a[3] and y2>a[1]), (d['name'],'saw rail intersects terrain',a)
assert png_size(ROOT/'assets'/'rocky'/'Enemies'/'saw.png')==(68,68)
for name,w,h,count in [('walk_dust',16,16,8),('dust',48,48,8),('coin_collect',16,16,10),('shine',16,16,5),('splash',16,16,18)]:
    iw,ih=png_size(ROOT/'assets'/'rocky'/'FX'/f'{name}.png')
    assert iw>=w*count and ih>=h, ('FX atlas',name)
assert 'func find_anchor(' in world_src and 'func grapple_clear(' in world_src and '1 if one_way else 5' in world_src
assert 'func grapple_step(' in hero and 'move_and_slide()' in hero and 'air_hooks < 2' in hero
assert 'hook_index = -1' in hero.split('func reset_at(',1)[1]
assert 'bind_key("grapple"' in (ROOT/'scripts'/'game.gd').read_text(encoding='utf-8')
assert 'medals' in (ROOT/'scripts'/'game.gd').read_text(encoding='utf-8')
print('PASS: seven anchor maps, anchor clearance and standing range, three saw maps with unobstructed rails, original FX atlases, grapple reset/input and medal structure.')

# v0.7: independent regional guardians. Geometry and code structure only.
boss_src=(ROOT/'scripts'/'boss.gd').read_text(encoding='utf-8')
boss_profiles=ast.literal_eval(boss_src.split('const PROFILES: Dictionary = ',1)[1].split('\nvar world',1)[0].replace('false','False').replace('true','True'))
assert [i for i,d in enumerate(levels,1) if d.get('boss')]==[5,10,15,20,25,30]
assert len(boss_profiles)==6
assert len({d['boss'][4] for d in levels if d.get('boss')})==6
for i,d in enumerate(levels,1):
    if not d.get('boss'): continue
    x,y,left,right,kind,start,end=d['boss']
    sheet,cw,ch,scale,faces,hp,radius,height=boss_profiles[kind]
    assert 0<start<left<=x<=right<end<d['width'], (i,'guardian bounds')
    assert d.get('boss_name') and d['goal'][0]>end and d['gate'][0]>=end, (i,'guardian exit')
    assert hp in (4,5,6) and radius>0 and height>0
    assert d['checkpoints'][-1][0]<start and start-d['checkpoints'][-1][0]<=2, (i,'arena checkpoint')
    iw,ih=png_size(ROOT/'assets'/'rocky'/'Enemies'/f'{sheet}.png')
    needed_cols={'bear_brown':4,'bear_polar':4,'cactus':6,'shark':4,'cannon':3,'fire_big':6}[sheet]
    needed_rows=2 if sheet.startswith('bear') else 1
    assert iw>=cw*needed_cols and ih>=ch*needed_rows, (i,'guardian atlas')
    if kind=='reef_shark':
        pool=next(a for a in d['water'] if a[0]==start)
        assert pool[0]+pool[2]==end and pool[1]+2<y<pool[1]+pool[3]-2
        assert sum(1 for a in d['air_pockets'] if a[0]>=start)>=2
    else:
        assert any(g[0]<=start and end<=g[0]+g[2] and g[1]==y and g[3]>1 for g in d['ground']), (i,'arena floor')
        for a in d['ground']+d.get('hazards',[]):
            assert not (a[0]<end and a[0]+a[2]>start and a[1]<y and a[1]+a[3]>y-5), (i,'obstructed arena',a)
    assert all(e[3]<start for e in d['enemies']), (i,'overlapping enemy patrol')
assert levels[9].get('key') and levels[19].get('switches') and levels[24].get('switches')
assert all(levels[i-1].get('clear_enemies') for i in [5,15,25])
assert 'boss_beaten = true' in boss_src and 'world.update_gate()' in boss_src
assert 'should_open = should_open and boss_beaten' in world_src
assert 'clear_guardian_shots' in world_src and 'snapshot["boss"]' in world_src
assert 'func test_guardian(' in (ROOT/'tools'/'smoke.gd').read_text(encoding='utf-8')
assert 'config/version="0.57.1"' in (ROOT/'project.godot').read_text(encoding='utf-8')
print('PASS: six distinct guardian profiles and arena bounds, solid floors/underwater pool, separate checkpoints, preserved gate conditions, original sprite dimensions, guardian projectile cleanup and expanded smoke-test structure.')


# v0.8: optional secret annexes. Data and source checks, not physics simulation.
bonus_levels=[(i,d,d['bonus']) for i,d in enumerate(levels,1) if d.get('bonus')]
assert len(bonus_levels)==12
assert len({b['name'] for _,_,b in bonus_levels})==12
assert len({json.dumps(b['ground']) for _,_,b in bonus_levels})==12
assert all(sum(1 for i,_,_ in bonus_levels if (i-1)//5==r)==2 for r in range(6))
def support(p,ground):
    x,y=p
    return any(g[0]+.44<=x<=g[0]+g[2]-.44 and g[1]==y for g in ground)
def headroom(p,ground):
    x,y=p
    return all(not (x+.44>g[0] and x-.44<g[0]+g[2] and y>g[1] and y-1.5<g[1]+g[3]) for g in ground)
for i,d,b in bonus_levels:
    assert not d.get('boss') and not d.get('time_limit'), (i,'optional room must not overlap time/boss challenge')
    assert b['reward']==8 and support(b['entry'],d['ground'])
    assert headroom(b['entry'],d['ground']+d.get('hazards',[])), (i,'entry obstructed')
    assert b['entry'] not in [d['spawn'],d['goal']]+d.get('switches',[])+d.get('checkpoints',[])
    for name in ('ground','hazards','water','air_pockets'):
        for x,y,w,h in b.get(name,[]):
            assert 0<=x and 0<=y and w>0 and h>0 and x+w<=30 and y+h<=d['height'], (i,name)
    for name in ('spawn','chest'):
        assert support(b[name],b['ground']), (i,name,'unsupported')
        assert headroom(b[name],b['ground']+b['hazards']), (i,name,'obstructed')
    if d['theme']=='water':
        assert b.get('water') and len(b.get('air_pockets',[]))>=2
        for x,y,w,h in b['air_pockets']:
            assert any(a[0]<=x and a[1]<=y and x+w<=a[0]+a[2] and y+h<=a[1]+a[3] for a in b['water'])
    else:
        # Split surfaces at spike strips and leave a hero-width margin. The
        # connectivity remains idealized (no acceleration or swept-body collision).
        spans=[]
        for g in b['ground']:
            intervals=[(g[0]*16+7,(g[0]+g[2])*16-7)]
            for hx,hy,hw,hh in b['hazards']:
                if hy<g[1]<=hy+hh:
                    cut=(hx*16-7,(hx+hw)*16+7)
                    next_intervals=[]
                    for left,right in intervals:
                        if cut[1]<=left or cut[0]>=right: next_intervals.append((left,right))
                        else:
                            if left<cut[0]: next_intervals.append((left,cut[0]))
                            if right>cut[1]: next_intervals.append((cut[1],right))
                    intervals=next_intervals
            spans.extend((l,r,g[1]*16) for l,r in intervals if r>=l)
        def contains_bonus(s,p):
            return s[0]<=p[0]*16<=s[1] and s[2]==p[1]*16
        start=next(j for j,g in enumerate(spans) if contains_bonus(g,b['spawn']))
        target=next(j for j,g in enumerate(spans) if contains_bonus(g,b['chest']))
        def can_jump_bonus(a,c):
            dy=c[2]-a[2]
            disc=258**2+2*540*dy
            if disc<0: return False
            return max(0,c[0]-a[1],a[0]-c[1])<=115*(258+math.sqrt(disc))/540
        def reaches(a,c):
            seen={a}
            while True:
                new=seen|{j for k in seen for j,g in enumerate(spans) if can_jump_bonus(spans[k],g)}
                if new==seen: return c in seen
                seen=new
        assert reaches(start,target) and reaches(target,start), (i,'bonus approximate return path')
assert png_size(ROOT/'assets'/'rocky'/'Objects'/'brick_box.png')==(192,32)
assert png_size(ROOT/'assets'/'rocky'/'Objects'/'treasure_chest.png')==(128,32)
assert 'if not in_bonus and p.distance_to(goal)' in world_src
assert 'snapshot.get("treasure_claimed",false)' in world_src and 'snapshot.get("bonus_unlocked",false)' in world_src
assert 'if bonus.is_empty() or not in_bonus or treasure_claimed:' in world_src
assert 'hero.hp = saved_hp' in world_src and 'hero.air = saved_air' in world_src
assert 'stage_bounds()' in hero and 'func set_camera_bounds()' in world_src
assert 'func test_bonus(' in (ROOT/'tools'/'smoke.gd').read_text(encoding='utf-8')
print('PASS: twelve optional bonus rooms, two per region, supported entrances and chests, approximate round-trip routes, oxygen pockets, original chest/brick atlases and reward/checkpoint safeguards.')


# Workshop economy and module integration: static structure and reference model.
workshop = (ROOT/'scripts'/'game.gd').read_text(encoding='utf-8')
hud_src = (ROOT/'scripts'/'hud.gd').read_text(encoding='utf-8')
map_src = (ROOT/'scripts'/'campaign_menu.gd').read_text(encoding='utf-8')
smoke = (ROOT/'tools'/'smoke.gd').read_text(encoding='utf-8')
assert all(f'"{id}": {{"name":' in workshop for id in ['none','repair','shield','overclock'])
assert all(f'"price":{price}' in workshop for price in [0,5,8,6])
assert 'total += maxi(0,int(record.get("coins",0)))' in workshop
assert 'return maxi(0,earned_coins()-spent_coins)' in workshop
assert '"coins":maxi(int(old["coins"]),world.coins)' in workshop
assert 'config.get_value("workshop","spent",0)' in workshop
assert 'config.set_value("workshop","spent",spent_coins)' in workshop
assert 'config.set_value("workshop","selected",selected_module)' in workshop
activation = workshop.split('func activate_module()',1)[1].split('func level_data(',1)[0]
assert activation.index('world.hero.can_use_module(id)') < activation.index('spent_coins += price')
assert activation.index('if wallet() < price:') < activation.index('spent_coins += price')
assert activation.index('if not save_progress():') < activation.index('world.module_used = true') < activation.index('world.hero.apply_module(id)')
assert 'spent_coins -= price' in activation and 'or world.module_used' in activation
assert 'module_used' not in world_src.split('func capture_checkpoint()',1)[1].split('func fire_enemy_shot(',1)[0]
assert 'module_used' not in world_src.split('func restore_checkpoint()',1)[1].split('func _physics_process(',1)[0]
assert 'hero.reset_at(destination,true)' in world_src
assert 'if not keep_module:' in hero and 'shield_time = 0.0' in hero
assert 'shield_time = 12.0' in hero and 'overclock_time = 12.0' in hero
assert 'if shield_time > 0.0:' in hero and 'delta*recovery_rate()' in hero
assert 'open_workshop' in map_src and 'game.wallet()' in map_src and 'Button.new()' in map_src
assert 'module_text' in hud_src and 'p.shield_time' in hud_src and 'p.overclock_time' in hud_src
assert 'func test_workshop(' in smoke and 'rocky_smoke_%d.cfg' in smoke
# Reference arithmetic: legacy results, three debits, replay without farming.
best = {0:20}; spent = 5+8+6
assert sum(best.values())-spent == 1
best[0] = max(best[0],17)
assert sum(best.values())-spent == 1
best[0] = max(best[0],26)
assert sum(best.values())-spent == 7
print('PASS: workshop catalog and integration, legacy balance migration structure, best-run accounting reference, purchase/rollback guards, module persistence and smoke-test structure (runtime pending).')


# Set-piece geometry and timing checks (not a physics simulation).
chase_levels = [(i,d,d['chase']) for i,d in enumerate(levels,1) if d.get('chase')]
assert [i for i,_,_ in chase_levels] == [9,24]
for i,d,c in chase_levels:
    assert d['spawn'][0] < c['start'] < c['end'] < d['goal'][0]
    assert d.get('time_limit') and not d.get('bonus') and not d.get('boss') and not d.get('gate')
    assert all(c['start'] < x < c['end'] for x,y in d['checkpoints'])
    # Even the strongest opposing wind must allow a running bot to outrun the front.
    opposing_wind = sum(abs(a[4])*1.4 for a in d.get('wind',[]) if a[4]<0)
    speed = 115-opposing_wind
    assert 0 < c['speed'] < speed, (i,'chase faster than running bot')
    assert c['kind'] in ('sand','alarm') and c['warning']
    assert (d['goal'][0]-d['spawn'][0])*16/speed < d['time_limit']
    # Reference state model: a stationary bot is caught after grace + lead/speed.
    assert 1.8+144/c['speed'] < d['time_limit']
    assert c['start']*16+32 >= 144
fall_levels = [(i,d,d['falling_traps']) for i,d in enumerate(levels,1) if d.get('falling_traps')]
assert [i for i,_,_ in fall_levels] == [14,26]
assert sum(len(a) for _,_,a in fall_levels)==7
for i,d,traps in fall_levels:
    assert not d.get('bonus') and not d.get('boss')
    for x,y,height,kind in traps:
        assert 0<x<d['width'] and 0<height<y<d['height']
        assert kind == ('ice' if d['theme']=='snow' else 'fire')
        assert support([x,y],d['ground']), (i,x,y,'no landing support')
        # 18-pixel hazard body falls through a clear vertical column.
        assert not any(g[0]<x+9/16 and g[0]+g[2]>x-9/16 and g[1]<y and g[1]+g[3]>y-height-1 for g in d['ground']), (i,x,y,'falling path intersects ground')
        assert all(abs(x-p[0])>=3 for p in [d['spawn'],d['goal']]+d.get('checkpoints',[])), (i,x,y,'trap too close to safe point')
        assert all(not (h[0]<=x<h[0]+h[2] and h[1]<y<=h[1]+h[3]) for h in d.get('hazards',[]))
assert png_size(ROOT/'assets/rocky/Enemies/tornado_sand.png')==(384,48)
assert png_size(ROOT/'assets/rocky/Enemies/icicle.png')==(288,48)
assert png_size(ROOT/'assets/rocky/Enemies/fireball.png')==(64,16)
events = (ROOT/'scripts/stage_events.gd').read_text(encoding='utf-8')
assert 'stage_events.setup(self)' in world_src and 'stage_events.reset()' in world_src and 'stage_events.update(delta)' in world_src and 'stage_events.draw(camera_pos)' in world_src
assert 'if world.in_bonus:' in events and 'if x >= finish:' in events and 'front += float(chase["speed"])*delta' in events
assert 'var hit: Rect2' in events and 'trap["state"] = "spent"' in events
assert 'func test_stage_events(' in smoke and 'test_stage_events(w)' in smoke
assert 'stage_events.hint()' in hud_src
print('PASS: two chase sections, seven warned falling traps, clear columns, initial escape margin, speed/time reference and checkpoint integration; motor test pending.')

# Decorative scenery: no changes to the simulation or campaign manifests.
scenery = ROOT/'assets/scenery'
assert png_size(scenery/'far.png') == (512,270*6)
assert png_size(scenery/'near.png') == (512,128*6)
assert png_size(scenery/'landmarks.png') == (128*5,112*6)
compositions = json.loads((scenery/'stages.json').read_text(encoding='utf-8'))
assert set(compositions) == {f'{i:02d}' for i in range(1,31)}
for i,d in enumerate(levels,1):
    markers = compositions[f'{i:02d}']
    assert len(markers)==3 and len({p[2] for p in markers})==3
    assert (d['stage']-1) in {p[2] for p in markers}
    for x,y,variant in markers:
        assert 4<=x<=d['width']-4 and 7<=y<d['height'] and 0<=variant<5
        assert support([x,y],d['ground'])
        assert all(abs(x-p[0])>=10 for p in markers if p[0]!=x)
    assert len({p[0] for p in markers})==3
scenery_src = (ROOT/'scripts/scenery.gd').read_text(encoding='utf-8')
assert 'scenery.setup(data)' in world_src and 'scenery.draw_background(self,camera_pos)' in world_src
assert 'scenery.draw_landmarks(self,camera_pos,water_rects)' in world_src
assert world_src.index('scenery.draw_landmarks') < world_src.index('var tiles: Texture2D',world_src.index('func _draw()'))
assert 'draw_texture_rect_region' in scenery_src and 'CollisionShape' not in scenery_src
assert 'test_scenery(w)' in smoke
assert 'scenery.draw_water(self,r,camera_pos,clock)' in world_src
assert 'pool.intersection(view)' in scenery_src
print('PASS: six pairs of parallax layers, 30 architecture cells, 90 supported decorative landmarks, native dimensions, complete stage coverage and non-collision integration; motor test pending.')

# Rail-constrained physical puzzles: authored support, clearance and persistent latch.
puzzles = [(i,d,p) for i,d in enumerate(levels,1) for p in d.get("puzzles",[])]
assert [i for i,_,_ in puzzles] == [1,8,8,27]
assert {p["mode"] for _,_,p in puzzles} == {"push","pull"}
def rect_overlap(a,b):
    return a[0]<b[0]+b[2] and a[0]+a[2]>b[0] and a[1]<b[1]+b[3] and a[1]+a[3]>b[1]
for i,d,p in puzzles:
    lo,hi=p["rail"]; x,y=p["weight"]; px,py=p["plate"]
    assert lo<=x<=hi and lo<=px<=hi and y==py and x!=px
    assert any(g[0]<=lo-.75 and g[0]+g[2]>=hi+.75 and g[1]==y and g[3]>1 for g in d["ground"])
    swept=[lo-.75,y-1.5,hi-lo+1.5,1.5]
    assert not any(rect_overlap(swept,g) for g in d["ground"]+d.get("hazards",[])+d.get("pulse",[]))
    if "door" in p:
        door=p["door"]
        assert hi+.75<door[0]<d["goal"][0] and door[1]==0 and door[1]+door[3]==y
    else:
        assert p.get("required") is False
        assert any(b.get("requires_plate")==d["puzzles"].index(p) for b in d.get("suspended_bridges",[]))
    assert all(not rect_overlap(swept,[e[2],e[1]-1.5,e[3]-e[2]+0.01,1.5]) for e in d["enemies"])
assert 'puzzles.setup(self)' in world_src and 'puzzles.snapshot()' in world_src and 'puzzles.restore(snapshot.get("puzzles",[]))' in world_src
assert 'and puzzles.all_solved()' in world_src
assert 'p.bounce()' not in (ROOT/'scripts/enemy.gd').read_text(encoding='utf-8')
assert 'var stomp:' not in boss_src and 'p.bounce()' not in boss_src
assert 'func test_scenery(w) -> void:' in smoke and 'test_puzzles(w)' in smoke
print('PASS: four authored weight puzzles, unobstructed rails, solid support, checkpoint integration, no stomp damage, corrected smoke test signature; engine test pending.')

# Environmental machinery: two non-combat stages, clear cart route and relay coverage.
machine_stages = [i for i,d in enumerate(levels,1) if d.get("machines")]
relay_stages = [i for i,d in enumerate(levels,1) if d.get("relays")]
assert machine_stages == [22] and relay_stages == [23]
for i in machine_stages+relay_stages:
    assert not levels[i-1]["enemies"] and not levels[i-1].get("boss")
d=levels[21]
for m in d["machines"]:
    cx,cy=m["cart_start"]; ex,ey=m["cart_end"]; door=m["barricade"]
    assert support(m["lever"],d["ground"]) and m["lever"][0]<door[0]
    assert cx<ex and cy==ey and ex+.75==door[0]
    swept=[cx-.75,cy-19/16,ex-cx+1.5,19/16]
    assert not any(rect_overlap(swept,g) or rect_overlap(door,g) for g in d["ground"])
    assert 0<=m["lift"]<len(d["moving"])
    assert door[0]+door[2]==d["moving"][m["lift"]][0]
d=levels[22]
assert d["key"] and d["gate"]
assert all(support(r["lever"],d["ground"]) for r in d["relays"])
assert sorted(p for r in d["relays"] for p in r["pulses"])==list(range(len(d["pulse"])))
assert "machines.setup(self)" in world_src and "machines.snapshot()" in world_src
assert 'machines.restore(snapshot.get("machines",{}))' in world_src
assert "and machines.all_done()" in world_src and "machines.pulse_disabled(" in world_src
assert "test_machines(w)" in smoke
print("PASS: two non-combat stages, clear overhead cart route, barricade/elevator geometry, supported circuit levers and complete pulse coverage; motor test pending.")

# Transformable terrain.
assert [i for i,d in enumerate(levels,1) if d.get("tree_bridges")]==[3]
assert [i for i,d in enumerate(levels,1) if d.get("collapse_fragile")]==[11,27]
d=levels[2]
for t in d["tree_bridges"]:
    x,y=t["root"]; length=t["length"]; end=x+length
    left=next(g for g in d["ground"] if g[1]==y and g[0]<=x<g[0]+g[2] and g[3]>1)
    right=next(g for g in d["ground"] if g[1]==y and x<g[0]<end and g[3]>1)
    assert left[0]+left[2]-x>=.5 and end-right[0]>=.5
    assert (right[0]-left[0]-left[2])*16>115*(2*258/540+.11)+14
    swept=[x-.375,y+.375-length,length+.75,length-.375]
    assert not any(rect_overlap(swept,g) for g in d["ground"])
d=levels[10]
assert not d["enemies"] and len(d["fragile"])==10
assert not any(rect_overlap(a,b) for a in d["fragile"] for b in d["ground"])
assert 'tree_bridges.restore(snapshot.get("trees",[]))' in world_src
assert "test_environment(w)" in smoke
print("PASS: tree bridge geometry, ten irreversible ice spans, checkpoint integration; runtime pending.")

# Hydraulic puzzles: all banks and bottom recovery controls must be reachable
# and the drained middle basin must have an exit barrier on its far bank.
assert [i for i,d in enumerate(levels,1) if d.get("waterworks")]==[17]
d=levels[16]
assert not d["enemies"] and len(d["waterworks"])==3
assert [c["mode"] for c in d["waterworks"]]==["fill","cycle","fill"]
assert [c["pool"] for c in d["waterworks"]]==[0,1,2]
for c in d["waterworks"]:
    x,y,w,h=d["water"][c["pool"]]
    assert support(c["bank"],d["ground"]) and support(c["bottom"],d["ground"])
    assert c["bank"][0]<x<c["bottom"][0]<x+w and c["bank"][1]==y and c["bottom"][1]==y+h
    assert any(g[0]==x and g[1]==y+h and g[2]==w for g in d["ground"])
    assert any(g[0]+g[2]==x and g[1]==y for g in d["ground"])
    assert any(g[0]==x+w and g[1]==y for g in d["ground"])
    assert h*16>258**2/(2*540)
    assert h*16/48+w*16/92+h*16/85<12
    if c["mode"]=="cycle":
        assert c["barrier"]==[x+w,0,1,y]
        assert not any(rect_overlap(c["barrier"],g) for g in d["ground"])
water_src=(ROOT/"scripts/waterworks.gd").read_text(encoding="utf-8")
assert "world.water_rects[int(basin" in water_src and "move_toward(float(basin" in water_src
assert 'waterworks.restore(snapshot.get("waterworks",[]))' in world_src
assert "waterworks.step(delta)" in world_src and "waterworks.draw()" in world_src
assert "and waterworks.all_done()" in world_src and "test_waterworks(w)" in smoke
assert "not world.is_water(breathing_point)" in hero
print("PASS: three hydraulic puzzles, supported recovery valves, basin geometry, escape margins, water and checkpoint integration; engine test pending.")

# Suspended platforms: safe vertical sweep, reachable release handles and alternate traversal.
assert [i for i,d in enumerate(levels,1) if d.get("suspended_bridges")]==[13,27]
d=levels[12]
assert not d["enemies"] and len(d["moving"])==1 and len(d["anchors"])==4
assert [len(b["locks"]) for b in d["suspended_bridges"]]==[1,2]
for b in d["suspended_bridges"]:
    x,y,w,h=b["deck"]; landing=b["landing_y"]
    assert 0<x<x+w<d["width"] and 0<y<landing<d["height"]-h
    assert not any(rect_overlap([x,y,w,landing-y+h],g) for g in d["ground"])
    assert all(support(p,d["ground"]) for p in b["locks"])
    left=next(g for g in d["ground"] if g[0]+g[2]==x and g[3]>1)
    right=next(g for g in d["ground"] if g[0]==x+w and g[3]>1)
    assert max(abs(left[1]-landing),abs(right[1]-landing))*16<=48
    if len(b["locks"])==2: assert abs(b["locks"][0][1]-b["locks"][1][1])*16>44
suspension_src=(ROOT/"scripts/suspension.gd").read_text(encoding="utf-8")
assert "AnimatableBody2D.new()" in suspension_src and "collider.one_way_collision = true" in suspension_src
assert 'suspension.restore(snapshot.get("suspension",[]))' in world_src
assert "suspension.step(delta)" in world_src and "suspension.draw()" in world_src
assert "test_suspension(w)" in smoke
print("PASS: two suspended bridges, clear descent, three reachable locks, bank heights and checkpoint integration; engine test pending.")

# Enemy-assisted destructible scenery.
assert [i for i,d in enumerate(levels,1) if d.get("breach_walls")]==[21]
d=levels[20]
assert len(d["breach_walls"])==2 and not d.get("clear_enemies")
assert len(d["switches"])==3 and d["bonus"] and d["gate"]
assert len({b["cannon"] for b in d["breach_walls"]})==2
for b in d["breach_walls"]:
    x,y,w,h=b["rect"]
    cx,cy,left,right,kind=d["enemies"][b["cannon"]]
    lo,hi=b["bait"]
    assert kind=="cannon" and cx==left==right
    assert any(g[0]<=cx and x+w<=g[0]+g[2] and g[1]==cy and g[3]>1 for g in d["ground"])
    assert y+h==cy and cx<lo<hi<x
    assert (lo-cx)*16>=32 and (hi-cx)*16<=160 and (x-hi)*16>12
    assert not any(rect_overlap(b["rect"],g) for g in d["ground"]+d["hazards"]+[d["gate"]])
    muzzle=cx+10/16; sy=cy-14/16
    assert not any(rect_overlap([muzzle,sy-.01,x-muzzle,.02],g) for g in d["ground"])
    assert (x-muzzle)*16<150*2
    assert all(abs(p[0]-cx)*16>=31 for p in [d["spawn"]]+d["checkpoints"])
    assert x+w<=d["gate"][0]
breach_src=(ROOT/"scripts/breaches.gd").read_text(encoding="utf-8")
enemy_src=(ROOT/"scripts/enemy.gd").read_text(encoding="utf-8")
assert 'hit.get("collider") != wall["body"]' in breach_src
assert 'shot.get("source_id",-1)' in breach_src
assert "breaches.impact(hit,shot)" in world_src and "source_id" in world_src
assert 'breaches.restore(snapshot.get("breaches",[]))' in world_src
assert "and breaches.all_open()" in world_src and "test_breaches(w)" in smoke
assert "puzzle_cannon_step(p)" in enemy_src and "world.breaches.has_cannon(enemy_id)" in enemy_src
print("PASS: two enemy-assisted barricades, grounded cannons, clear shot paths, bait regions, objective and checkpoint integration; engine test pending.")

# Optional route choice: pressure plate drives a suspension winch in the caldera.
d=levels[26]
assert not d["enemies"] and d["collapse_fragile"] and len(d["fragile"])==9
assert len(d["puzzles"])==1 and d["puzzles"][0]["required"] is False
b=d["suspended_bridges"][0]; x,y,w,h=b["deck"]; landing=b["landing_y"]
assert b["requires_plate"]==0 and not b["locks"]
assert not any(rect_overlap([x,y,w,landing-y+h],g) for g in d["ground"]+d["fragile"]+d["lava"])
assert all((g[1]-landing-h)*16>=24 for g in d["fragile"] if 39<=g[0]<52)
assert all(support(p,d["ground"]) for p in d["checkpoints"])
def route_with_surfaces(surfaces):
    def has(g,p): return g[0]<=p[0]<=g[0]+g[2] and g[1]==p[1]
    def reachable(a,b):
        dy=(b[1]-a[1])*16
        disc=258**2+2*540*dy
        gap=max(0,b[0]-a[0]-a[2],a[0]-b[0]-b[2])*16
        return disc>=0 and gap<=115*(258+math.sqrt(disc))/540+6
    seen={i for i,g in enumerate(surfaces) if has(g,d["spawn"])}
    while True:
        new=seen|{j for i in seen for j,g in enumerate(surfaces) if reachable(surfaces[i],g)}
        if new==seen: break
        seen=new
    return all(any(has(surfaces[i],p) for i in seen) for p in [d["goal"]]+d["checkpoints"])
assert route_with_surfaces(d["ground"]+d["fragile"])
assert route_with_surfaces(d["ground"]+[g for g in d["fragile"] if not 39<=g[0]<52]+[[x,landing,w,h]])
assert 'world.puzzles.is_solved(int(bridge["requires_plate"]))' in suspension_src
assert "test_linked_bridge(w)" in smoke
print("PASS: optional counterweight, linked bridge, nine collapsing platforms, two approximate routes, checkpoint synchronization; runtime pending.")

# Cascades: disjoint groups, explicit warning windows and approximate running margin.
assert [i for i,d in enumerate(levels,1) if d.get("collapse_groups")]==[27]
d=levels[26]
used=set()
for group in d["collapse_groups"]:
    ids=group["spans"]; times=group["times"]
    assert len(ids)==len(times)==3
    assert all(0<=i<len(d["fragile"]) and i not in used for i in ids)
    assert len(set(ids))==len(ids)
    used.update(ids)
    spans=[d["fragile"][i] for i in ids]
    assert all(a[0]<b[0] for a,b in zip(spans,spans[1:]))
    assert all(t2-t1>.65 for t1,t2 in zip(times,times[1:]))
    for a,t in zip(spans,times):
        assert t>(a[0]+a[2]-spans[0][0])*16/115+.30
        assert any(l[0]<=a[0] and a[0]+a[2]<=l[0]+l[2] and a[1]+a[3]<l[1] for l in d["lava"])
        assert a[0]+a[2]<=39 or a[0]>=52
assert used=={0,1,2,6,7,8}
cascade_src=(ROOT/"scripts/collapse_chain.gd").read_text(encoding="utf-8")
machine_src=(ROOT/"scripts/machines.gd").read_text(encoding="utf-8")
assert "indices.append(int(value))" in machine_src
assert "func pulse_phase(index: int)" in world_src and "machines.pulse_disabled(index)" in world_src
assert "collapse_chain.setup(self)" in world_src and "collapse_chain.reset()" in world_src
assert "collapse_chain.step(delta)" in world_src and "platform.is_loaded()" in cascade_src
assert "test_collapse_chain(w)" in smoke
print("PASS: integer circuit IDs, two isolated collapse chains, six spans, timing margins and retry integration.")

# Presentation-only feedback, bounded pools and independent persisted settings.
feedback_src=(ROOT/"scripts/feedback.gd").read_text(encoding="utf-8")
game_src=(ROOT/"scripts/game.gd").read_text(encoding="utf-8")
assert "AudioStreamWAV.FORMAT_16_BITS" in feedback_src and "pcm.encode_s16" in feedback_src
assert "static var clips: Dictionary" in feedback_src and "MAX_VOICES: int = 5" in feedback_src
assert "MAX_MOTES: int = 72" in feedback_src and "MAX_SHAKE: float = 3.0" in feedback_src
assert "world.hero.camera.offset = Vector2.ZERO" in feedback_src
assert "feedback.setup(self)" in world_src and "feedback.step(delta)" in world_src and "feedback.draw_effects()" in world_src
assert "feedback.reset()" in world_src and "feedback.configure(sound_enabled,shake_enabled)" in world_src
assert 'config.set_value("feedback","sound",sound_enabled)' in game_src
assert 'config.set_value("feedback","shake",shake_enabled)' in game_src
assert "test_feedback(game)" in smoke
print("PASS: original procedural SFX, bounded audio/particle pools, local camera feedback, independent settings and runtime test.")

# Existing bonus rooms, now with distinct environmental discovery conditions.
rules=[(i,d,d["bonus"]["unlock"]) for i,d,b in bonus_levels if "unlock" in b]
assert [i for i,d,r in rules]==[8,13,27]
assert [r["mode"] for i,d,r in rules]==["symbols","bridge","plate"]
for i,d,r in rules:
    if r["mode"]=="symbols":
        assert sorted(r["order"])==list(range(len(r["nodes"])))==[0,1,2]
        assert all(support(a,d["ground"]) for a in r["nodes"])
        assert all(math.hypot(a[0]-d["bonus"]["entry"][0],a[1]-d["bonus"]["entry"][1])>=1.5 for a in r["nodes"])
        assert all(not any(g[0]<=a[0]<=g[0]+g[2] and g[1]<a[1]<=g[1]+g[3] for g in d.get("pulse",[])) for a in r["nodes"])
    elif r["mode"]=="bridge":
        assert len(d["suspended_bridges"][r["index"]]["locks"])==2
        assert not d.get("gate") and not d.get("clear_enemies")
    else:
        assert d["puzzles"][r["index"]]["required"] is False
secret_src=(ROOT/"scripts/secret_rules.gd").read_text(encoding="utf-8")
assert 'func strike(symbol: int, swing: int)' in secret_src
assert 'world.reveal_bonus()' in secret_src
assert 'secrets.mode=="panel"' in world_src and 'not secrets.ready()' in world_src
assert 'secrets.restore(snapshot.get("secrets",{}))' in world_src
assert 'secrets.setup(self)' in world_src and 'secrets.step()' in world_src
assert 'test_secret_rules(w)' in smoke
print("PASS: three distinct environmental secret rules, supported symbols, optional dependencies, checkpoint state and preserved twelve bonus rooms.")

# The campaign uses native buttons rather than an animated world map.
assert 'preload("res://scripts/campaign_menu.gd")' in workshop
assert 'preload("res://scripts/overworld.gd")' not in workshop
assert not (ROOT/'scripts'/'overworld.gd').exists()
assert 'func continue_campaign()' in workshop and 'start_level(next_unfinished())' in workshop
assert 'play_button.disabled = not available' in map_src
assert 'game.map_available(index)' in map_src and 'game.map_requirement(index)' in map_src
assert 'game.records.size()>=game.LEVELS' in map_src
assert 'test_campaign_menu(game)' in smoke
print("PASS: native campaign menu, locked-stage guards, direct progression, workshop and original campaign save.")

# Mandatory integrated medieval art; validate all five real atlases.
fantasy_src=(ROOT/'scripts'/'fantasy_art.gd').read_text(encoding='utf-8')
assert 'KNIGHT_COUNTS: Array[int] = [8,10,6,6,8,5,8,3,4,9,3,10,5,5]' in fantasy_src
assert 'knight = Fantasy.knight_ready()' in hero and 'setup_legacy_frames()' in hero
assert 'func begin_attack(' in hero and 'func begin_roll(aim: float = 0.0)' in hero and 'blockable: bool = false' in hero
assert 'push*facing<0.0' in hero and 'guard_energy-0.34' in hero
assert 'fantasy_forest' in world_src and 'Fantasy.tile(' in world_src
assert 'forest_skin = "snail"' in enemy_src and 'behavior = "guard"' in enemy_src
assert 'test_fantasy(game)' in smoke
assert 'assets/fantasy/' in (ROOT/'.gitignore').read_text(encoding='utf-8')
for name, size in {'knight':(1000,770),'forest_tiles':(80,64),'forest_sky':(480,272),'forest_props':(672,128),'forest_mobs':(512,512)}.items():
    atlas = ROOT/'assets'/'fantasy'/(name+'.png')
    assert atlas.is_file(), f'Missing required medieval atlas: {atlas}'
    assert png_size(atlas)==size, f'Invalid atlas dimensions: {atlas}'
assert 'not FantasyArt.knight_ready() or not FantasyArt.forest_ready()' in workshop
assert 'not world.hero.knight or (index<REGION_SIZE and not world.fantasy_forest)' in workshop
print("PASS: required real knight/forest atlases, startup/package guard, original geometry, shield, combo, dodge and mob skins.")

# Authored consumables, safe standing points, bounded effects, checkpoint semantics.
potion_levels=[(i,d) for i,d in enumerate(levels,1) if d.get("potions")]
assert [i for i,d in potion_levels]==[1,2,3,4,5]
assert sum(len(d["potions"]) for i,d in potion_levels)==12
assert {a[2] for i,d in potion_levels for a in d["potions"]}=={"strength","ward","haste","heal"}
for i,d in potion_levels:
    for x,y,kind in d["potions"]:
        assert any(g[1]==y and g[0]+.4<=x<=g[0]+g[2]-.4 for g in d["ground"])
        obstacles=d["ground"]+d.get("hazards",[])+d.get("pulse",[])+d.get("lava",[])+([d["gate"]] if d.get("gate") else [])+[q["door"] for q in d.get("puzzles",[]) if "door" in q]
        assert not any(rect_overlap([x-.4,y-1.5,.8,1.5],g) for g in obstacles)
        assert all(math.hypot(a[0]-x,a[1]-y)>=1.4 for a in [d["spawn"]]+d.get("checkpoints",[])+d.get("crates",[]))
potion_src=(ROOT/'scripts'/'potions.gd').read_text(encoding='utf-8')
assert 'remaining[kind] = float(DURATIONS[kind])' in potion_src
assert 'item["taken"] = true' in potion_src and 'clear_effects()' in potion_src
assert 'potions.tick(delta)' in world_src and 'potions.collect_nearby()' in world_src
assert 'potions.restore(snapshot.get("potions",[]))' in world_src
assert 'if blockable and world.potions.absorb_hit()' in hero
assert 'damage(p.attack_damage())' in enemy_src and 'hp = maxi(0,hp-p.attack_damage())' in boss_src
assert 'test_potions(w)' in smoke
print("PASS: twelve authored consumables, four types, safe terrain, nonstacking effects, combat-only ward and checkpoint/bonus regression.")

# Timed combat actions and one reward per defeated creature. Rules do not depend on local art.
assert 'func configure_forest_combat()' in enemy_src and 'configure_forest_combat()' in enemy_src
assert all(f'forest_role = "{role}"' in enemy_src for role in ("boar","snail","bee"))
assert 'func try_forest_hit(' in enemy_src and 'Geometry2D.get_closest_point_to_segment' in enemy_src
assert 'world.chain_clear(near,target)' in enemy_src and 'attack_spent = true' in enemy_src
assert 'dive_target = Vector2(clampf' in enemy_src and 'func move_bee_toward(' in enemy_src
assert 'state = "counter_aim"' in enemy_src and 'forest_recover(1.6)' in enemy_src
assert 'world.add_score(reward)' in enemy_src and 'func defeat() -> void:\n\tif dead:' in enemy_src
assert 'const PARRY_TIME: float = 0.18' in hero and 'counter_window = COUNTER_TIME' in hero
assert 'return "parry" if precise else "blocked"' in hero and 'maxi(2,amount) if counter_swing' in hero
assert 'test_forest_combat(w)' in smoke
print("PASS: three forest combat roles independent of local art, telegraphs, locked dive, single hit, parry, counter and checkpoint rewards.")

# Touch controls share gameplay rules but own their InputMap actions.
touch_src=(ROOT/"scripts/touch_controls.gd").read_text(encoding="utf-8")
touch_input_src=(ROOT/"scripts/touch_input.gd").read_text(encoding="utf-8")
assert 'StringName("touch_"+action)' in touch_input_src
assert 'Input.get_action_strength(virtual_action(action))' in touch_input_src
assert 'InputEventScreenTouch' in touch_src and 'InputEventScreenDrag' in touch_src and 'event.canceled' in touch_src
assert 'for finger in fingers.values()' in touch_src and 'Input.action_release(id)' in touch_src
assert 'TouchInput.axis("left", "right")' in hero and 'TouchInput.just_pressed("defend")' in hero
assert 'TouchInput.axis("left","right")' in (ROOT/"scripts/puzzles.gd").read_text(encoding="utf-8")
assert 'TouchInput.just_pressed("interact")' in world_src and 'reset_controls.emit()' in world_src
assert 'config.set_value("input","touch_mode",touch_mode)' in game_src
assert 'Input.emulate_mouse_from_touch = not active' in game_src and 'NOTIFICATION_APPLICATION_FOCUS_OUT' in game_src
assert 'await test_touch_controls(game)' in smoke
print("PASS: independent touch action names, multitouch ownership, drag/cancel, menus and persisted Android controls.")

# Original editable pixel assets are imported by Godot, not distributed vendor art.
import xml.etree.ElementTree as ET
for name, dims in [("icons",(64,144)),("objects",(128,224)),("guardian",(256,192))]:
    root=ET.parse(ROOT/"assets"/"medieval"/(name+".svg")).getroot()
    assert (int(root.attrib["width"]),int(root.attrib["height"]))==dims
    assert len(list(root))>=8 and root.attrib["shape-rendering"]=="crispEdges"
medieval_src=(ROOT/"scripts/medieval_art.gd").read_text(encoding="utf-8")
assert "func guardian_frames()" in medieval_src and "func turret_frames()" in medieval_src
assert 'medieval_props = str(data.get("theme","")) in ["forest","desert","snow","water","dirt","lava"]' in world_src
assert 'frames = Medieval.guardian_frames()' in boss_src
assert 'sprite.sprite_frames = Medieval.turret_frames()' in enemy_src
assert 'Medieval.prop(self,"chest"' in world_src and 'Medieval.icon(self,"spike"' in world_src
assert 'test_medieval_art(w)' in smoke
print("PASS: 80 original editable pixel-art cells, forest prop/guardian/turret atlas integration and preserved guardian rules.")

# Original sandstone atlases; five desert maps retain their physics and metadata.
for name,dims in [("tiles",(80,144)),("ruins",(640,112)),("decor",(144,64)),("background",(512,398)),("mobs",(128,128)),("sentinel",(192,192))]:
    root=ET.parse(ROOT/"assets"/"medieval"/("desert_"+name+".svg")).getroot()
    assert (int(root.attrib["width"]),int(root.attrib["height"]))==dims
    assert len(list(root))>=4 and root.attrib["shape-rendering"]=="crispEdges"
desert_src=(ROOT/"scripts"/"desert_art.gd").read_text(encoding="utf-8")
assert 'Desert.masonry(data)' in world_src and 'Desert.terrain(' in world_src
assert 'Desert.landmark(' in world_src and 'Desert.sand(' in world_src
assert 'Desert.mob_frames(kind)' in enemy_src and 'frames = Desert.guardian_frames()' in boss_src
assert 'return int(data.get("stage",0)) in [3,5]' in desert_src
assert 'test_desert_art(w)' in smoke
print("PASS: desert sandstone/temple tiles, layered dunes, five ruin types, props, mobs and sentinel, original stage geometry.")

# Frozen mountain artwork: verify sizes and integration without weakening previous checks.
for name,dims in [("tiles",(80,128)),("ruins",(640,112)),("decor",(144,64)),("background",(512,398)),("mobs",(128,64)),("sentinel",(192,192))]:
    root=ET.parse(ROOT/"assets"/"medieval"/("ice_"+name+".svg")).getroot()
    assert (int(root.attrib["width"]),int(root.attrib["height"]))==dims
    assert root.attrib["shape-rendering"]=="crispEdges" and len(list(root))>0
assert 'Ice.terrain(' in world_src and 'Ice.background(' in world_src
assert 'Ice.mob_frames(kind)' in enemy_src and 'frames = Ice.guardian_frames()' in boss_src
assert 'test_ice_art(w)' in smoke
print("PASS: frozen mountain artwork and animation integration.")

for name,dims in [("tiles",(80,128)),("ruins",(640,112)),("decor",(144,64)),("background",(512,398)),("mobs",(128,16)),("shark",(256,32)),("sentinel",(256,128))]:
    root=ET.parse(ROOT/"assets"/"medieval"/("reef_"+name+".svg")).getroot()
    assert (int(root.attrib["width"]),int(root.attrib["height"]))==dims
    assert root.attrib["shape-rendering"]=="crispEdges" and len(list(root))>0
assert 'Reef.terrain(' in world_src and 'Reef.background(' in world_src
assert 'Reef.mob_frames(kind)' in enemy_src and 'frames = Reef.guardian_frames()' in boss_src
assert 'test_reef_art(w)' in smoke
print("PASS: underwater artwork and animation integration.")

for name,dims in [("tiles",(80,128)),("ruins",(640,112)),("decor",(144,64)),("background",(512,398)),("mobs",(128,128)),("slimes",(64,64)),("sentinel",(192,192))]:
    root=ET.parse(ROOT/"assets"/"medieval"/("mine_"+name+".svg")).getroot()
    assert (int(root.attrib["width"]),int(root.attrib["height"]))==dims
    assert root.attrib["shape-rendering"]=="crispEdges" and len(list(root))>0
assert 'Mine.terrain(' in world_src and 'Mine.background(' in world_src
assert 'Mine.mob_frames(kind)' in enemy_src and 'frames = Mine.guardian_frames()' in boss_src
assert 'test_mine_art(w)' in smoke
print("PASS: mine artwork and animation integration.")

for name,dims in [("tiles",(80,128)),("ruins",(640,112)),("decor",(144,64)),("background",(512,398)),("mobs",(128,128)),("slimes",(64,64)),("sentinel",(192,192)),("magma",(64,16))]:
    root=ET.parse(ROOT/"assets"/"medieval"/("volcano_"+name+".svg")).getroot()
    assert (int(root.attrib["width"]),int(root.attrib["height"]))==dims
    assert root.attrib["shape-rendering"]=="crispEdges" and len(list(root))>0
assert 'Volcano.terrain(' in world_src and 'Volcano.background(' in world_src and 'Volcano.magma(' in world_src
assert 'Volcano.mob_frames(kind)' in enemy_src and 'frames = Volcano.guardian_frames()' in boss_src
assert 'test_volcano_art(w)' in smoke
print("PASS: volcanic artwork and animation integration.")

# Visual review must use a separate save and real rendered frames.
capture_src=(ROOT/"tools"/"capture_stages.gd").read_text(encoding="utf-8")
assert 'RenderingServer.frame_post_draw' in capture_src and 'get_texture().get_image()' in capture_src
assert 'user://rocky_visual_' in capture_src and 'range(30)' in capture_src
assert 'for view in ["spawn","middle","goal"]' in capture_src
assert 'Reef.landmark(self,point(a),int(a[2]),camera_pos,water_rects)' in world_src
assert 'not world.mine_art and not world.volcano_art' in enemy_src
print("PASS: shared medieval props, regional turret preservation and visual capture wiring.")

# Backdrop revisions retain the atlas format and use five distinct stage offsets.
backdrop_src=(ROOT/"scripts"/"backdrop_art.gd").read_text(encoding="utf-8")
assert "phase(stage,layer)" in backdrop_src and "512.0" in backdrop_src
for biome in ("ice","mine","volcano","reef"):
    src=(ROOT/"scripts"/(biome+"_art.gd")).read_text(encoding="utf-8")
    assert "Backdrop.draw(" in src and "stage: int = 1" in src
    svg_root=ET.parse(ROOT/"assets"/"medieval"/(biome+"_background.svg")).getroot()
    assert len(list(svg_root))>=5
root=ET.parse(ROOT/"assets"/"medieval"/"reef_depth.svg").getroot()
assert (int(root.attrib["width"]),int(root.attrib["height"]))==(256,64)
assert "Reef.underwater(self,r,camera_pos)" in world_src
assert "test_backdrop(w)" in smoke
print("PASS: revised layered scenery, stage variation and clipped aquatic silhouettes.")

# Continuous terrain cross-sections are clipped inside existing ground rectangles.
strata=ET.parse(ROOT/"assets"/"medieval"/"ground_strata.svg").getroot()
assert (int(strata.attrib["width"]),int(strata.attrib["height"]))==(256,384)
assert len(list(strata))==12 and strata.attrib["shape-rendering"]=="crispEdges"
ground_src=(ROOT/"scripts"/"ground_art.gd").read_text(encoding="utf-8")
assert "rect.size.y<=16.0" in ground_src and "intersection(visible)" in ground_src
assert "Ground.draw_body(self,r,camera_pos,theme,masonry)" in world_src
assert "rows>1 and not fantasy_forest" in world_src
assert "test_ground_art(w)" in smoke
print("PASS: twelve continuous material cells, clipped terrain cross-sections and preserved forest art.")

# Mechanism art is independent of the collision and puzzle implementations.
for name, dims in [("platform_decks",(128,96)),("mechanism_devices",(128,32)),("tree_bridge",(80,48))]:
    root=ET.parse(ROOT/"assets"/"medieval"/(name+".svg")).getroot()
    assert (int(root.attrib["width"]),int(root.attrib["height"]))==dims
    assert root.attrib["shape-rendering"]=="crispEdges"
mechanism_src=(ROOT/"scripts"/"mechanism_art.gd").read_text(encoding="utf-8")
terrain_src=(ROOT/"scripts"/"terrain.gd").read_text(encoding="utf-8")
assert "Mechanism.draw_deck(self,Rect2(Vector2.ZERO,bounds),theme,fragile)" in terrain_src
assert "Mechanism.deck_region(theme,true,i,count)" in terrain_src
assert "Mechanism.draw_deck(world,Rect2(at,deck.size)" in suspension_src
assert "Mechanism.device(world,1" in machine_src
assert "Mechanism.tree(world,length)" in (ROOT/"scripts"/"tree_bridges.gd").read_text(encoding="utf-8")
assert "test_mechanism_art(w)" in smoke
print("PASS: regional moving/fragile deck atlas, machine devices, suspended decks and tree bridge art.")

# Locomotion presentation must not change combat contact frames or physics constants.
motion_src=(ROOT/"scripts"/"hero_motion.gd").read_text(encoding="utf-8")
assert 'func air_phase(' in motion_src and 'func run_rate(' in motion_src
assert 'func present_animation(' in hero and 'func update_motion_animation(' in hero
assert 'elif visual_held and hold_frame<0:' in hero
assert 'update_motion_animation(is_on_floor() and not launch_forward)' in hero
assert 'return sprite.frame in ([3,4,5] if combo_step==2 else [2,3,4])' in hero
assert 'return sprite.animation=="attack" and sprite.frame in [0,1,4,5]' in hero
assert 'const ATTACK_LENGTHS: Array[float] = [0.60,0.60,0.80]' in hero
assert 'const ATTACK_RANGE: float = 57.0' in hero
assert 'test_hero_motion(w)' in smoke
print("PASS: locomotion phase controller, held pose transitions, preserved contact frames and attack timing.")

# Contact feedback is bounded; the original hit tests still decide damage.
for name,dims in [("combat_sweeps",(180,120)),("combat_impacts",(128,192))]:
    root=ET.parse(ROOT/"assets"/"medieval"/(name+".svg")).getroot()
    assert (int(root.attrib["width"]),int(root.attrib["height"]))==dims
    assert root.attrib["shape-rendering"]=="crispEdges"
assert "MAX_COMBAT_EVENTS: int = 24" in feedback_src
assert "combat_events.clear()" in feedback_src and "CombatArt.impact(world,event)" in feedback_src
assert "CombatArt.sweep(self,combo_step,sprite.frame,facing,counter_swing)" in hero
assert "p.swing_id!=last_block_visual" in boss_src
assert "test_combat_feedback(w)" in smoke
print("PASS: distinct contact feedback, capped visual events and preserved attack checks.")

# Input buffers consume one press only; physics bounds remain as authored.
controls_src=(ROOT/"scripts"/"hero_controls.gd").read_text(encoding="utf-8")
assert "JUMP_BUFFER_TIME: float = 0.16" in controls_src
assert "ATTACK_BUFFER_TIME: float = 0.16" in controls_src
assert "return 210.0 if absf(move)>0.01 else 80.0" in controls_src
assert "const JUMP: float = -258.0" in hero and "const GRAVITY: float = 540.0" in hero
assert "const SPEED: float = 115.0" in hero and "coyote = 0.11" in hero
assert "try_buffered_jump(JUMP,coyote>0.0)" in hero and "begin_roll(move)" in hero
assert "step_attack_intent(delta,TouchInput.just_pressed" in hero
assert "world.hero.clear_control_buffers()" in (ROOT/"scripts"/"game.gd").read_text(encoding="utf-8")
assert "test_hero_controls(w)" in smoke
print("PASS: buffered attacks and jumps, tap height, non-ice ground acceleration and input reset wiring.")

# Timing indicators read the same thresholds as collision; disabled relays stay safe.
signals=(ROOT/"scripts"/"hazard_signals.gd").read_text(encoding="utf-8")
assert "WARNING_START: float = 0.40" in signals and "ACTIVE_START: float = 0.62" in signals
assert "HazardSignals.pulse_dangerous(pulse_phase(i))" in world_src
assert "HazardSignals.draw_pulse(self,r,pulse_phase(i))" in world_src
assert "HazardSignals.trap_warning(world,at,landing" in events
assert "HazardSignals.safe_boundary(world,float(chase" in events
assert "w.nearby_pulse_hint()" in hud_src and "event_message = w.collapse_chain.hint()" in hud_src
assert "test_hazard_signals(w)" in smoke
print("PASS: synchronized timed hazard cues, falling-trap warnings, chase boundary and priority hints.")

# Optional natural deck releases: no existing terrain is removed or blocked.
vine_stages=[(i,d) for i,d in enumerate(levels,1) if d.get("vine_lifts")]
assert [i for i,d in vine_stages]==[2,3]
assert sum(len(d["vine_lifts"]) for i,d in vine_stages)==3
for i,d in vine_stages:
    assert d["theme"]=="forest"
    for lift in d["vine_lifts"]:
        x,y,w,h=lift["deck"]
        landing=lift["landing_y"]
        kx,ky=lift["knot"]
        assert 0<=x<x+w<=d["width"] and 0<=y<landing<landing+h<=d["height"]
        assert 1.0<=landing-y<=4.0 and 2.0<=w<=5.0
        assert any(g[1]==ky and g[0]+.44<=kx<=g[0]+g[2]-.44 for g in d["ground"])
        assert not any(rect_overlap([kx-.44,ky-1.5,.88,1.5],g) for g in d.get("hazards",[]))
        assert not any(rect_overlap([x,y,w,landing-y+h],g) for g in d["ground"]+d.get("hazards",[]))
vine_src=(ROOT/"scripts"/"vine_lifts.gd").read_text(encoding="utf-8")
assert 'world.body_for(landing,true)' in vine_src and 'collider.disabled = true' in vine_src
assert 'world.hero.can_hit(lift["knot"])' in vine_src
assert 'collider.set_deferred("disabled",false)' in vine_src
assert 'vine_lifts.setup(self)' in world_src and 'vine_lifts.step(delta)' in world_src
assert 'vine_lifts.snapshot()' in world_src and 'vine_lifts.restore(snapshot.get("vine_lifts",[]))' in world_src
assert 'vine_lifts.draw(camera_pos)' in world_src and 'w.vine_lifts.hint()' in hud_src
assert 'await test_vine_lifts(w)' in smoke
root=ET.parse(ROOT/"assets"/"medieval"/"vine_knots.svg").getroot()
assert (int(root.attrib["width"]),int(root.attrib["height"]))==(48,24)
print("PASS: three optional vine crossings, clear swept geometry, supported knots, snapshot and collision wiring.")

# Optional pressure-plate crossings above quicksand.
stone_stages=[(i,d) for i,d in enumerate(levels,1) if d.get("sandstone_steps")]
assert [i for i,d in stone_stages]==[6,7]
assert sum(len(d["sandstone_steps"]) for i,d in stone_stages)==3
assert sum(len(g["steps"]) for i,d in stone_stages for g in d["sandstone_steps"])==5
for i,d in stone_stages:
    assert d["theme"]=="desert"
    for g in d["sandstone_steps"]:
        px,py=g["plate"]
        assert any(a[1]==py and a[0]+.75<=px<=a[0]+a[2]-.75 for a in d["ground"])
        assert not any(rect_overlap([px-.44,py-1.5,.88,1.5],a) for a in d["ground"]+d["hazards"])
        for x,y,w,h in g["steps"]:
            sy=g["sand_y"]
            assert .125<=sy-y<=2 and 1.0<=w<=3.0 and h==.75
            assert any(b[1]==sy and b[0]<=x and x+w<=b[0]+b[2] for b in d["sand"])
            assert not any(rect_overlap([x,y-1.5,w,sy+2*h-y+1.5],a) for a in d["ground"]+d["hazards"])
stone_src=(ROOT/"scripts"/"sandstone_steps.gd").read_text(encoding="utf-8")
assert 'world.body_for(rect,true)' in stone_src and 'collider.disabled = true' in stone_src
assert 'world.hero.is_on_floor()' in stone_src and 'collider.set_deferred("disabled",false)' in stone_src
assert 'sandstone_steps.setup(self)' in world_src and 'sandstone_steps.step(delta)' in world_src
assert 'sandstone_steps.snapshot()' in world_src and 'sandstone_steps.restore(snapshot.get("sandstone_steps",[]))' in world_src
assert 'sandstone_steps.draw(camera_pos)' in world_src and 'w.sandstone_steps.hint()' in hud_src
assert 'await test_sandstone_steps(w)' in smoke
root=ET.parse(ROOT/"assets"/"medieval"/"sandstone_steps.svg").getroot()
assert (int(root.attrib["width"]),int(root.attrib["height"]))==(64,48)
print("PASS: three grounded pressure plates, five optional sandstone steps, clearance and checkpoint integration.")

# Shared end time avoids a final normalized fraction below one.
assert "float(group[\"age\"])>=settle_time(j)" in stone_src
assert "var duration: float = settle_time(maxi(0,steps.size()-1))" in stone_src
assert "if age>=settle_time(index):" in stone_src
assert "Completed stone not at exact visual endpoint" in smoke
print("PASS: shared stone deadlines and exact endpoint regression checks.")

# Optional vertical routes using the same spring impulse as the existing pads.
frozen_stages=[(i,d) for i,d in enumerate(levels,1) if d.get("frozen_springs")]
assert [i for i,d in frozen_stages]==[12,14]
assert sum(len(d["frozen_springs"]) for i,d in frozen_stages)==3
for i,d in frozen_stages:
    assert d["theme"]=="snow"
    for x,y in d["frozen_springs"]:
        assert any(g[1]==y and g[0]+.75<=x<=g[0]+g[2]-.75 for g in d["ground"])
        obstacles=d["ground"]+d.get("hazards",[])+d.get("pulse",[])+d.get("fragile",[])
        assert not any(rect_overlap([x-.75,y-1.5,1.5,1.5],g) or rect_overlap([x-1.44,y-1.5,.88,1.5],g) for g in obstacles)
        assert any(g[3]==1 and 2<=y-g[1]<=5 and max(0,g[0]-x,x-(g[0]+g[2]))<=2 for g in d["ground"])
        assert [x,y] not in d.get("springs",[])
frozen_src=(ROOT/"scripts"/"frozen_springs.gd").read_text(encoding="utf-8")
assert 'world.hero.can_hit(pad["p"])' in frozen_src and 'int(pad["last_swing"])==swing' in frozen_src
assert 'world.try_spring_at(pad["p"],feet,grounded,ICE)' in frozen_src
assert 'if try_spring_at(point(a),p,hero.is_on_floor()):' in world_src
assert 'frozen_springs.setup(self)' in world_src and 'frozen_springs.step()' in world_src
assert 'frozen_springs.snapshot()' in world_src and 'frozen_springs.restore(snapshot.get("frozen_springs",[]))' in world_src
assert 'frozen_springs.draw(camera_pos)' in world_src and 'w.frozen_springs.hint()' in hud_src
assert 'test_frozen_springs(w)' in smoke
root=ET.parse(ROOT/"assets"/"medieval"/"frozen_springs.svg").getroot()
assert (int(root.attrib["width"]),int(root.attrib["height"]))==(72,24)
print("PASS: three frozen springs, supported approaches, reachable elevated platforms and shared jump impulse.")

# Optional local currents. Keep the original reservoirs and a clear valve approach.
current_stages=[(i,d) for i,d in enumerate(levels,1) if d.get("water_currents")]
assert [i for i,d in current_stages]==[16,18,19]
assert sum(len(d["water_currents"]) for i,d in current_stages)==3
for i,d in current_stages:
    assert d["theme"]=="water" and not d.get("waterworks")
    for q in d["water_currents"]:
        x,y=q["valve"]
        px,py,pw,ph=d["water"][q["pool"]]
        ax,ay,aw,ah=q["area"]
        fx,fy=q["flow"]
        assert (fx==0 and -55<=fy<0) or (fy==0 and 0<fx<=55)
        assert px<=ax<ax+aw<=px+pw and py<=ay<ay+ah<=py+ph
        assert px<=x-1.5 and x+1<=px+pw and py<=y-2<y<=py+ph
        assert any(g[1]==y and g[0]+1<=x<=g[0]+g[2]-1 for g in d["ground"])
        assert not any(rect_overlap(q["area"],g) or rect_overlap([x-1.44,y-1.5,2.19,1.5],g) for g in d["ground"]+d.get("hazards",[]))
current_src=(ROOT/"scripts"/"water_currents.gd").read_text(encoding="utf-8")
assert "MAX_FLOW: float = 55.0" in current_src and "total.limit_length(MAX_FLOW)" in current_src
assert "rect.intersection(world.water_rects[pool])" in current_src and "edge_weight(wet,at)" in current_src
assert 'world.hero.can_hit(current["valve"])' in current_src
assert "water_currents.setup(self)" in world_src and "water_currents.step()" in world_src
assert "water_currents.snapshot()" in world_src and 'water_currents.restore(snapshot.get("water_currents",[]))' in world_src
assert "water_currents.draw(camera_pos)" in world_src and "w.water_currents.hint()" in hud_src
assert "world.water_current_at(position+Vector2(0,-1))" in hero and "swim_target(move,vertical)" in hero
assert "test_water_currents(w)" in smoke
root=ET.parse(ROOT/"assets"/"medieval"/"current_valves.svg").getroot()
assert (int(root.attrib["width"]),int(root.attrib["height"]))==(64,32)
print("PASS: three optional wet-only directional currents, unobstructed volumes, bounded swim assistance and checkpoint wiring.")

# Optional minecart routes: a 2-tile one-way deck spans a clear rail.
cart_stages=[(i,d) for i,d in enumerate(levels,1) if d.get("mine_carts")]
assert [i for i,d in cart_stages]==[23,25]
assert sum(len(d["mine_carts"]) for i,d in cart_stages)==3
for i,d in cart_stages:
    assert d["theme"]=="dirt" and not d.get("moving")
    for q in d["mine_carts"]:
        x,y=q["left"]
        rx,ry=q["right"]
        assert y==ry and 2<=rx-x<=8
        assert any(g[1]==y and g[0]+g[2]==x for g in d["ground"])
        assert any(g[1]==y and g[0]==rx+2 for g in d["ground"])
        obstacles=d["ground"]+d.get("hazards",[])+d.get("pulse",[])+d.get("fragile",[])
        assert not any(rect_overlap([x,y-1.5,rx+2-x,3],g) for g in obstacles)
        assert len(q["stations"])==2
        for sx,sy in q["stations"]:
            assert any(g[1]==sy and g[0]+.75<=sx<=g[0]+g[2]-.75 for g in d["ground"])
            assert not any(rect_overlap([sx-.44,sy-1.5,.88,1.5],g) for g in obstacles)
            if d.get("bonus"): assert math.dist((sx,sy),d["bonus"]["entry"])>=3
cart_src=(ROOT/"scripts"/"mine_carts.gd").read_text(encoding="utf-8")
assert "AnimatableBody2D.new()" in cart_src and "collider.one_way_collision = true" in cart_src
assert 'TouchInput.just_pressed("interact")' in cart_src and 'on_deck(cart,feet,grounded)' in cart_src
assert "body.position.x = float(cart[\"x\"])" in cart_src
assert 'mine_carts.setup(self)' in world_src and 'mine_carts.step(delta)' in world_src
assert 'mine_carts.snapshot()' in world_src and 'mine_carts.restore(snapshot.get("mine_carts",[]))' in world_src
assert 'mine_carts.draw(camera_pos)' in world_src and 'w.mine_carts.hint()' in hud_src
assert 'await test_mine_carts(w)' in smoke
root=ET.parse(ROOT/"assets"/"medieval"/"mine_carts.svg").getroot()
assert (int(root.attrib["width"]),int(root.attrib["height"]))==(56,24)
print("PASS: three optional bidirectional minecart tracks, clear rider volume, station support and checkpoint wiring.")

# Cart transforms have one owner and a checkpoint invalidates old physics state.
assert "body.sync_to_physics = false" in cart_src and "body.sync_to_physics = true" not in cart_src
assert "world.remove_child(previous)" in cart_src and "previous.queue_free()" in cart_src
assert 'cart["body"] = body' in cart_src
assert "Restored cart missing at its physical station" in smoke and "Physical return trip failed" in smoke
print("PASS: minecart checkpoint body recreation and bidirectional physical transport regression.")

# Steam lifts are optional, with clear approaches and one-way elevated landings.
steam_stages=[(i,d) for i,d in enumerate(levels,1) if d.get("steam_vents")]
assert [i for i,d in steam_stages]==[26,28]
assert sum(len(d["steam_vents"]) for i,d in steam_stages)==3
for i,d in steam_stages:
    assert d["theme"]=="lava"
    for q in d["steam_vents"]:
        x,y=q["pad"]
        vx,vy=q["valve"]
        assert y==vy and 1.5<=abs(x-vx)<=3
        obstacles=d["ground"]+d.get("lava",[])+d.get("hazards",[])+d.get("pulse",[])
        for sx,sy in [q["pad"],q["valve"]]:
            assert any(g[1]==sy and g[0]+.75<=sx<=g[0]+g[2]-.75 for g in d["ground"])
            assert not any(rect_overlap([sx-.5,sy-1.5,1,1.5],g) for g in obstacles)
            assert all(math.dist((sx,sy),p)>=1.5 for p in d.get("springs",[]))
            if d.get("bonus"): assert math.dist((sx,sy),d["bonus"]["entry"])>=3
        targets=[g for g in d["ground"] if g[3]==1 and 2<=y-g[1]<=5 and g[0]+.45<=x<=g[0]+g[2]-.45]
        assert targets
        assert not any(rect_overlap([x-.44,targets[0][1]-1.5,.88,y-targets[0][1]+1.5],g) for g in d["ground"] if g[3]!=1)
steam_src=(ROOT/"scripts"/"steam_vents.gd").read_text(encoding="utf-8")
assert "CHARGE_TIME: float = 0.90" in steam_src and "ACTIVE_END: float = 2.0" in steam_src and "CYCLE: float = 3.60" in steam_src
assert 'TouchInput.just_pressed("interact")' in steam_src and 'phase(vent)=="active" and world.try_spring_at' in steam_src
assert 'steam_vents.setup(self)' in world_src and 'steam_vents.step(delta)' in world_src
assert 'steam_vents.snapshot()' in world_src and 'steam_vents.restore(snapshot.get("steam_vents",[]))' in world_src
assert 'steam_vents.draw(camera_pos)' in world_src and 'w.steam_vents.hint()' in hud_src
assert 'steam_vents.launch_near(p,hero.is_on_floor())' in world_src
assert 'await test_steam_vents(w)' in smoke
root=ET.parse(ROOT/"assets"/"medieval"/"steam_vents.svg").getroot()
assert (int(root.attrib["width"]),int(root.attrib["height"]))==(128,96)
print("PASS: three timed steam lifts, safe approaches, one-way landings, shared impulse and checkpoint wiring.")

# Campaign pacing audit: seven new supported checkpoints; timed canal challenge
# retains its original single-run rule. Existing checkpoints remain in place.
pacing_checkpoints={1:[79,14],4:[54,13],6:[64.5,12],8:[64.25,17],18:[48,11],23:[57.5,15],25:[53.5,12]}
def max_checkpoint_gap(d):
    xs=[d["spawn"][0]]+[p[0] for p in d.get("checkpoints",[])]+[d["goal"][0]]
    assert xs==sorted(xs)
    return max(b-a for a,b in zip(xs,xs[1:]))
for i,d in enumerate(levels,1):
    if i==19:
        assert not d["checkpoints"] and d["time_limit"]==45
    else:
        assert max_checkpoint_gap(d)<50, (i,"overlong checkpoint gap")
    if i not in pacing_checkpoints: continue
    x,y=pacing_checkpoints[i]
    assert [x,y] in d["checkpoints"]
    assert any(g[1]==y and g[0]+.75<=x<=g[0]+g[2]-.75 for g in d["ground"])
    assert not any(rect_overlap([x-.5,y-1.5,1,1.5],g) for g in d["ground"]+d.get("hazards",[])+d.get("pulse",[])+d.get("lava",[])+d.get("sand",[]))
    assert not any(abs(e[1]-y)<2 and e[2]-1.5<=x<=e[3]+1.5 for e in d["enemies"])
    assert all(abs(x-e[0])>=3 for e in d.get("falling_traps",[]))
    assert all(math.dist((x,y),e[:2])>=1.5 for e in d.get("crates",[]))
    if d.get("bonus"): assert math.dist((x,y),d["bonus"]["entry"])>=2
    assert not any(rect_overlap([x-.75,y-2,1.5,2],[min(e[0],e[0]+e[2])-1.25,min(e[1],e[1]+e[3])-1.25,abs(e[2])+2.5,abs(e[3])+2.5]) for e in d.get("saws",[]))
touch_src=(ROOT/"scripts"/"touch_controls.gd").read_text(encoding="utf-8")
assert "not w.mine_carts.carts.is_empty()" in touch_src and "not w.steam_vents.vents.is_empty()" in touch_src
assert "test_stage_interact_touch(game)" in smoke
assert "test_pacing_checkpoints(w)" in smoke
print("PASS: 30-stage checkpoint spacing audit, seven supported safe additions, timed canal exception and mobile mechanism controls.")

# Aquatic pacing: five added pockets, clear from solids and hazards.
new_air={16:[[13.5,16.5,4.5,2.5],[40.5,16.5,3,3],[62.5,16,3.5,3]],18:[[13.5,17.5,5,3],[76,18,5,3]]}
for i,added in new_air.items():
    d=levels[i-1]
    for a in added:
        assert a in d["air_pockets"]
        assert not any(rect_overlap(a,g) for g in d["ground"]+d.get("hazards",[]))
assert len(levels[15]["air_pockets"])==3 and len(levels[17]["air_pockets"])==5
assert levels[18]["time_limit"]==45 and not levels[18]["checkpoints"]
assert "func step_air(" in hero and "func oxygen_state()" in hero and "func oxygen_hint()" in hero
assert "step_air(delta,true)" in hero and "step_air(delta,false)" in hero
assert 'minf(12.0,air+delta*9.0)' in hero and 'minf(12.0,air+delta*6.0)' in hero
assert "p.oxygen_hint()" in hud_src and "p.air/12.0" in hud_src
assert 'extra += "  CHAVE OK" if w.has_key else "  CHAVE ?"' in hud_src
assert "draw_air_pocket(r,7)" in world_src and "draw_air_pocket(r,6)" in world_src
assert "test_oxygen_balance(w)" in smoke
from audit_oxygen import main as audit_oxygen_main
audit_oxygen_main()

# Regional guardian pacing: preserve HP, hit damage, attack speeds and patterns.
timings=ast.literal_eval(boss_src.split("const TIMINGS: Dictionary = ",1)[1].split("\n\nfunc enraged",1)[0])
assert set(timings)==set(boss_profiles)
for kind,(normal,rage,recovery) in timings.items():
    assert .70<=rage<normal<=1.10
    assert 2.10<=recovery<=2.80
    assert recovery>1.42 # a full legacy attack plus recovery fits
assert timings["forest_bear"]==[1.10,.90,2.80]
assert timings["flame"]==[.88,.70,2.10]
assert 'set_phase("charge",warning_time(),"charge")' in boss_src
assert 'set_phase("recover",recovery_time(),"idle")' in boss_src
assert 'if vulnerable() and chain:' in boss_src and 'if contact and body_dangerous():' in boss_src
assert 'return phase in ["approach","charge","attack"]' in boss_src
assert "guardian.phase_caption()" in hud_src and "guardian.phase_fraction()" in hud_src
assert "test_guardian_balance(w,i+1)" in smoke and "Guardian projectile count" in smoke
print("PASS: six regional timing profiles, recover contact safety, precise telegraphs, phase countdown and expanded boss regression.")

# Render-only clip windows and capture instrumentation. Physics paths untouched.
render_src=(ROOT/"scripts"/"render_window.gd").read_text(encoding="utf-8")
assert "const HALF := Vector2(272,167)" in render_src
assert "floori((low-origin)/step)" in render_src and "ceili((high-origin)/step)" in render_src
assert "RenderWindow.columns(r,view)" in world_src and "RenderWindow.rows(r,view,1 if layered else rows)" in world_src
assert "RenderWindow.water_surface(r,view)" in world_src and "RenderWindow.water_bubbles(r,view)" in world_src
assert "hero.hook_index==i" in world_src and "rail.intersects(view)" in world_src
assert "return RenderWindow.profile(self,camera)" in world_src
assert "render-work.json" in capture_src and "RENDER_INFO_DRAW_CALLS_IN_FRAME" in capture_src
assert "test_render_window(w)" in smoke and "Render tile selection differs from brute force" in smoke
assert "render-summary.json" in (ROOT/"tools"/"visual_gallery.py").read_text(encoding="utf-8")
print("PASS: bounded terrain/liquid render loops, camera-edge regression and 90-view work-counter instrumentation.")

# Immutable spatial broad phase preserves order and exact collection radius.
grid_src=(ROOT/"scripts"/"interaction_grid.gd").read_text(encoding="utf-8")
assert "const CELL: float = 64.0" in grid_src and "candidates.sort()" in grid_src
assert "pickup_grid.build(pickups)" in world_src and "crate_grid.build(crates)" in world_src
assert "pickup_grid.query(pickup_center,Vector2(15,15))" in world_src
assert "pickup_center.distance_squared_to(item[\"p\"]) < 225.0" in world_src
assert "crate_grid.query(hero.position,Vector2(hero.ATTACK_RANGE,22.0))" in world_src
assert "hero.can_hit(crate[\"p\"])" in world_src and "hero.can_hit(s)" in world_src
terrain_cache_src=(ROOT/"scripts"/"terrain.gd").read_text(encoding="utf-8")
assert "func deck_visual()" in terrain_cache_src and "func refresh_deck()" in terrain_cache_src
assert "key==last_deck_visual" in terrain_cache_src
assert "func refresh_overlay()" in enemy_src and "p.swing_id!=last_swing and p.can_hit(position)" in enemy_src
assert "test_interaction_grid(w)" in smoke and "Pickup query audit:" in smoke
print("PASS: deterministic pickup/crate broad phase, narrow-phase preservation and state-driven redraw.")

# The broad phase returns every member of a cell, including negative positions.
assert 'fixture.query(Vector2(-64,0),Vector2.ZERO)==[1,3]' in smoke
assert 'Exact filter after negative broad phase' in smoke
from audit_interactions import main as audit_interactions_main
audit_interactions_main()

# Optional local diagnostics; sampling is isolated from the campaign save.
probe_src=(ROOT/"scripts"/"performance_probe.gd").read_text(encoding="utf-8")
game_src=(ROOT/"scripts"/"game.gd").read_text(encoding="utf-8")
assert "var enabled: bool = false" in probe_src and "MAX_SAMPLES: int = 600" in probe_src
assert "Performance.MEMORY_STATIC" in probe_src and "Performance.TIME_PHYSICS_PROCESS" in probe_src
assert "history.pop_front()" in probe_src and "FileAccess.WRITE" in probe_src
assert 'state=="play" and diagnostic_focused' in game_src and "Time.get_ticks_usec()" in game_src
assert "probe.reset_stage(index+1)" in game_src and "probe.suspend()" in game_src
assert "NOTIFICATION_APPLICATION_FOCUS_IN" in game_src and "NOTIFICATION_APPLICATION_RESUMED" in game_src
assert "toggle_diagnostics" in game_src and "save_diagnostics" in game_src
assert 'game.probe.enabled and game.state=="play"' in hud_src and "game.probe.hud_lines()" in hud_src
assert "test_performance_probe()" in smoke and "Paused time entered diagnostics" in smoke
print("PASS: opt-in diagnostics, bounded history, pause/focus separation and local report wiring.")

# Android test packaging includes FileAccess JSON, not only imported resources.
preset=(ROOT/"export_presets.cfg").read_text(encoding="utf-8")
assert 'name="Android Teste"' in preset and 'platform="Android"' in preset
assert 'include_filter="levels/*.json,assets/scenery/stages.json"' in preset
assert 'architectures/armeabi-v7a=true' in preset and 'architectures/arm64-v8a=true' in preset
assert 'package/unique_name="com.srtristesad.rockyadventure.test"' in preset
assert 'package/signed=true' in preset and 'gradle_build/use_gradle_build=false' in preset
assert 'version/code=62' in preset and 'version/name=""' in preset
assert 'permissions/internet=false' in preset and 'permissions/write_external_storage=false' in preset
assert 'keystore/' not in preset
import unittest
suite=unittest.defaultTestLoader.discover(str(ROOT/"tools"),pattern="test_*.py")
assert unittest.TextTestRunner(verbosity=2).run(suite).wasSuccessful()
print("PASS: Android export preset and APK/report fixture tests (not a real APK).")

android_runner=(ROOT/"tools"/"android_test.py").read_text(encoding="utf-8")
assert "verify_package(apk, tools, step)" in android_runner
assert "parse_badging(output, PACKAGE, code, version, ABIS)" in android_runner
assert "launch_smoke(step, command, apk, report" in android_runner
print("PASS: APK manifest contract and simulated non-destructive ADB launch smoke.")

# Debug sandbox is opt-in, bounded, non-persistent and uses existing stages.
game_src=(ROOT/"scripts"/"game.gd").read_text(encoding="utf-8")
campaign_src=(ROOT/"scripts"/"campaign_menu.gd").read_text(encoding="utf-8")
assert 'custom_features="rocky_test"' in preset
assert 'OS.is_debug_build() and (OS.has_feature("rocky_test") or OS.get_cmdline_user_args().has("--rocky-test"))' in game_src
assert 'func begin_test_session()' in game_src and 'func end_test_session()' in game_src
assert 'if test_session:\n\t\treturn true # Intentionally volatile' in game_src
assert 'if index < 0 or index >= LEVELS:\n\t\treturn false\n\tif test_session:' in game_src
assert 'normal_session["records"].duplicate(true)' in game_src
assert 'if game.test_mode_available():' in campaign_src and "game.test_session" in campaign_src
assert "test_alpha_sandbox(game)" in smoke and "Sandbox wrote normal save" in smoke
print("PASS: debug-only test sandbox wiring and campaign isolation regression.")

# Reject malformed Python and duplicated CLI definitions before engine tests.
import ast
for source in sorted((ROOT/"tools").glob("*.py")):
    ast.parse(source.read_text(encoding="utf-8"), filename=str(source))
runner_tree=ast.parse(android_runner)
runner_defs=[node.name for node in runner_tree.body if isinstance(node,ast.FunctionDef)]
for name in ("expected_version","verify_package","check_existing","build","collect","main"):
    assert runner_defs.count(name)==1, name
print("PASS: Python tool syntax and single Android runner entry point.")

# Campaign persistence: read validated committed files only; preserve old data.
save_src=(ROOT/"scripts"/"campaign_save.gd").read_text(encoding="utf-8")
assert "func load_best(path: String)" in save_src and "func save_config(path: String" in save_src
assert "read_valid(path+BACKUP)" in save_src and "read_valid(path+PENDING)" not in save_src
assert "file.flush()" in save_src and "verified_pending(pending,expected)" in save_src
assert "path+BACKUP if read_valid(path)!=null else path+CORRUPT" in save_src
assert "DirAccess.rename_absolute(absolute(pending),absolute(path))" in save_src
assert "CampaignSave.load_best(save_path)" in game_src and "CampaignSave.save_config(save_path,config)" in game_src
assert "Backup recuperado" in game_src and "game.save_notice" in campaign_src
assert "test_campaign_storage()" in smoke and "Interrupted commit lost previous backup" in smoke
assert "Sandbox changed campaign backup" in smoke
print("PASS: campaign save transaction, recovery and sandbox regression wiring.")

# Persistent failures remain retryable without replaying a completed stage.
assert "save_pending = result!=OK" in game_src and "func retry_pending_save() -> bool:" in game_src
assert "if test_session or not save_pending:" in game_src
assert game_src.count("save_pending = pending_before")==2
assert "make_save_retry(input_row)" in game_src and "make_save_retry(report_row)" in game_src
assert "save_retry_button.visible = game.save_pending and not game.test_session" in campaign_src
assert "test_save_retry(game)" in smoke and "Rolled-back purchase lost earlier dirty save" in smoke
print("PASS: pending-save retry controls and rollback regression wiring.")

# Verify on-disk bytes against the actual textual payload, not pre-serialization float equality.
assert "config.encode_to_text().to_utf8_buffer()" in save_src
assert "file.store_buffer(expected)" in save_src
assert "FileAccess.get_file_as_bytes(path)!=expected" in save_src
assert "return read_valid(path)!=null" in save_src
assert "equal_config(config,read_valid(pending))" not in save_src
assert "Fractional frame clock rejected by save" in smoke
assert "Different valid payload accepted" in smoke and "Invalid schema passed byte verification" in smoke
print("PASS: serialized-byte verification and fractional-time regression wiring.")

# Portable Windows debug export; package launch must never load the actual save.
assert 'name="Windows Teste"' in preset and 'platform="Windows Desktop"' in preset
assert 'binary_format/architecture="x86_64"' in preset and 'binary_format/embed_pck=false' in preset
assert 'OS.get_cmdline_user_args().has("--rocky-package-smoke")' in game_src
assert 'if not package_test:\n\t\tload_progress()' in game_src
assert "Packaged stage %02d OK" in game_src and "ROCKY_PACKAGE_SMOKE_OK" in game_src
assert "textures/vram_compression/import_etc2_astc=true" in (ROOT/"project.godot").read_text(encoding="utf-8")
print("PASS: Windows portable preset, isolated package smoke and Android texture import.")

# PC controls preserve keyboard/D-pad and touch. Fullscreen is session-only.
assert 'bind_key("fullscreen",[KEY_F11])' in game_src
assert 'bind_stick("left",JOY_AXIS_LEFT_X,-1.0)' in game_src and 'bind_stick("right",JOY_AXIS_LEFT_X,1.0)' in game_src
assert 'bind_stick("up",JOY_AXIS_LEFT_Y,-1.0)' in game_src and 'bind_stick("down",JOY_AXIS_LEFT_Y,1.0)' in game_src
assert 'InputMap.action_set_deadzone(action,0.25)' in game_src
assert "JOY_BUTTON_START" in game_src and 'event.is_action_pressed("controller_pause")' in game_src
assert 'OS.has_feature("pc") and DisplayServer.get_name()!="headless"' in game_src
assert "window.mode = Window.MODE_FULLSCREEN" in game_src and "window.mode = previous_window_mode" in game_src
assert "game.desktop_display_available()" in campaign_src and "func refresh_display()" in campaign_src
assert "test_desktop_controls(game)" in smoke and "Input installation duplicated mappings" in smoke
print("PASS: desktop fullscreen controls, analog axes and controller pause wiring.")
