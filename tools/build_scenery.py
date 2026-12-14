"""Regenerate original pixel-art scenery atlases and stage placements.
Requires Pillow only for asset authoring; Godot loads the generated PNG/JSON.
All scenery is intentionally background art, not collision geometry.
"""
from pathlib import Path
from PIL import Image, ImageDraw
import json, math, random

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'assets/scenery'
OUT.mkdir(parents=True, exist_ok=True)
# sky top, sky bottom, far horizon, near horizon, shadow, base, light, detail
PALETTES = [
    ('#78aab8','#d0d5a8','#799e9a','#527d77','#344e50','#657c66','#89977b','#b7ac82'),
    ('#e6a37c','#f2d8a2','#c29582','#b18a72','#785e54','#b69a78','#d3b18a','#e2c79b'),
    ('#9eb7d8','#e0e9df','#8da5be','#6f89a5','#43566f','#778ea3','#a5beca','#c3d7dc'),
    ('#77aabb','#b2d8cb','#6096a4','#4c7c8b','#244e66','#426e80','#6d99a0','#90b7af'),
    ('#383c52','#77748a','#585e75','#45495e','#343846','#666776','#8b8490','#a89b89'),
    ('#482f4d','#96616b','#784b60','#603a50','#472d43','#795161','#a16d72','#b98a84'),
]
W, H = 512, 270
CW, CH = 128, 112

def rgba(c):
    return tuple(int(c[i:i+2], 16) for i in (1,3,5))

def mix(a,b,t):
    return tuple(round(x*(1-t)+y*t) for x,y in zip(rgba(a),rgba(b)))

def poly(d, pts, fill, outline=None):
    d.polygon(pts,fill=fill)
    if outline: d.line(pts+[pts[0]],fill=outline,width=2)

def rect(d, x,y,w,h,c):
    if w>0 and h>0: d.rectangle((x,y,x+w-1,y+h-1),fill=c)

def skyline(d, base, amp, seed, color, coarse=8):
    rng=random.Random(seed)
    phases=[rng.random()*math.tau for _ in range(4)]
    pts=[]
    for x in range(0,W+1,coarse):
        v=sum(math.sin(math.tau*x/W*(i+1)+phases[i])/(i+1) for i in range(4))
        pts.append((x,int(base+amp*v)))
    poly(d,[(0,H)]+pts+[(W,H)],color)

# Seamless periodic horizons: two independent camera layers, one opaque and one transparent.
far = Image.new('RGB',(W,H*6)); near=Image.new('RGBA',(W,128*6))
for r,(top,bot,fc,nc,sh,base,hi,det) in enumerate(PALETTES):
    im=Image.new('RGB',(W,H)); d=ImageDraw.Draw(im)
    for y in range(0,H,6): rect(d,0,y,W,6,mix(top,bot,min(1,y/205)))
    if r in (0,1,2,3):
        sun_color=mix(bot,'#fff4c9',.55)
        d.ellipse((362,29,405,72),fill=sun_color)
        rng=random.Random(40+r)
        cloud=mix(bot,top,.24)
        for x in (28,148,278,450):
            y=rng.randrange(32,110)
            # Small blocky cloud clusters; wrapped across tile edges.
            for off in (-W,0,W):
                rect(d,x+off,y+8,58,8,cloud);rect(d,x+off+10,y+2,31,8,cloud);rect(d,x+off+20,y-4,17,9,cloud)
    skyline(d,177 if r not in (4,5) else 136,24 if r!=2 else 40,17+r,fc,4 if r in (2,4,5) else 8)
    skyline(d,214,13,91+r,mix(fc,nc,.35),8)
    if r==2:
        # Discrete distant snow lines, blended into the horizon rather than terrain.
        for x in range(15,500,67):
            y=145+int(8*math.sin(x/20));poly(d,[(x,y),(x+12,y-9),(x+24,y),(x+15,y-2),(x+12,y+4)],mix(bot,fc,.25))
    if r==4:
        for x in range(28,510,64):
            poly(d,[(x-9,0),(x+12,0),(x+4,31+(x%19)),(x,41)],mix(top,fc,.27))
    far.paste(im,(0,r*H))
    im=Image.new('RGBA',(W,128));d=ImageDraw.Draw(im)
    rng=random.Random(123+r)
    # Horizontally repeating silhouette with a continuous base.
    rect(d,0,92,W,36,nc)
    for x in range(0,W,32):
        y=84+rng.randrange(-13,12)
        for off in (-W,0,W):
            xx=x+off
            if r==0:
                rect(d,xx+13,y-29,6,57,nc)
                poly(d,[(xx-7,y-14),(xx+4,y-35),(xx+24,y-42),(xx+40,y-20),(xx+36,y+1),(xx-3,y+5)],nc)
            elif r==1:
                poly(d,[(xx-20,100),(xx+12,y-22),(xx+54,100)],nc)
            elif r==2:
                poly(d,[(xx-5,110),(xx+16,y-37),(xx+37,110)],nc)
            elif r==3:
                rect(d,xx+11,y-24,10,56,nc);rect(d,xx+5,y-28,22,6,nc)
            elif r==4:
                poly(d,[(xx-8,120),(xx+7,y-26),(xx+22,y-10),(xx+43,120)],nc)
            else:
                rect(d,xx+7,y-18,20,65,nc);rect(d,xx+4,y-25,7,9,nc);rect(d,xx+22,y-25,8,9,nc)
    near.paste(im,(0,r*128))
far.save(OUT/'far.png',optimize=True);near.save(OUT/'near.png',optimize=True)

# Hand-shaped pixel architecture. Local coordinates use a 128x112 cell with feet at y=111.
# Shared primitives enforce consistent outlines, lighting and material at native pixel scale.
def building(d,x,y,w,h,p):
    sh,b,hi,det=p
    rect(d,x,y,w,h,sh);rect(d,x+2,y+2,w-4,h-3,b);rect(d,x+3,y+3,w-6,3,hi)
    rect(d,x+w-5,y+5,3,h-6,sh)

def masonry(d,x,y,w,h,p):
    sh,b,hi,det=p
    building(d,x,y,w,h,p)
    for yy in range(y+9,y+h-3,8):
        rect(d,x+3,yy,w-8,1,sh)
        for xx in range(x+3+(0 if (yy//8)%2 else 8),x+w-5,16): rect(d,xx,yy-6,1,6,sh)

def window(d,x,y,w,h,p,lit=False):
    sh,b,hi,det=p
    rect(d,x-2,y-2,w+4,h+4,hi);rect(d,x,y,w,h,sh)
    if lit: rect(d,x+2,y+2,w-4,h-4,det)
    rect(d,x+w//2,y,1,h,b);rect(d,x,y+h//2,w,1,b)

def post(d,x,y,w,h,p):
    sh,b,hi,det=p
    rect(d,x,y,w,h,sh);rect(d,x+2,y+1,w-4,h-2,b);rect(d,x+2,y+2,2,h-4,hi)

def arch(d,x,y,w,h,p):
    sh,b,hi,det=p
    post(d,x,y+18,13,h-18,p);post(d,x+w-13,y+18,13,h-18,p)
    poly(d,[(x,y+24),(x+4,y+10),(x+13,y+2),(x+w-13,y+2),(x+w-4,y+10),(x+w,y+24),(x+w-13,y+24),(x+w-16,y+16),(x+w-23,y+11),(x+23,y+11),(x+16,y+16),(x+13,y+24)],b,sh)
    rect(d,x+17,y+4,w-34,3,hi)

def roof(d,x,y,w,h,p):
    sh,b,hi,det=p
    poly(d,[(x-5,y+h),(x+w//2,y),(x+w+5,y+h),(x+w+5,y+h+4),(x-5,y+h+4)],sh)
    poly(d,[(x,y+h),(x+w//2,y+3),(x+w,y+h)],b)
    d.line([(x+1,y+h-1),(x+w//2,y+3)],fill=hi,width=2)

def battlements(d,x,y,w,p):
    sh,b,hi,det=p
    rect(d,x,y+7,w,7,sh)
    for xx in range(x,x+w-5,14):
        rect(d,xx,y,8,11,sh);rect(d,xx+2,y+2,4,6,b)
    rect(d,x+2,y+8,w-4,2,hi)

def gear(d,x,y,r,p):
    sh,b,hi,det=p
    for a in range(8):
        ang=a*math.tau/8;xx=round(x+math.cos(ang)*r);yy=round(y+math.sin(ang)*r);rect(d,xx-3,yy-3,6,6,sh)
    d.ellipse((x-r,y-r,x+r,y+r),fill=b,outline=sh,width=2)
    d.ellipse((x-r+5,y-r+5,x+r-5,y+r-5),outline=hi,width=2)
    d.ellipse((x-4,y-4,x+4,y+4),fill=sh)

def moss(d,x,y,p):
    sh,b,hi,det=p
    for k in range(4): rect(d,x+k*4,y+(k%2)*2,5,3,hi)

atlas=Image.new('RGBA',(CW*5,CH*6));
for r,palette in enumerate(PALETTES):
    p=palette[4:];sh,b,hi,det=p
    for v in range(5):
        im=Image.new('RGBA',(CW,CH));d=ImageDraw.Draw(im)
        if r==0:
            if v==0: # timber cabin and chimney
                building(d,29,68,65,43,p);roof(d,23,39,77,31,p);post(d,78,45,10,19,p);window(d,38,79,15,14,p,True);building(d,66,87,16,24,p)
                for yy in range(75,109,7): rect(d,31,yy,61,1,sh)
            elif v==1: # tall lookout on braced stilts
                for x in (34,81):post(d,x,35,10,76,p)
                d.line([(39,103),(86,61),(39,61),(86,103)],fill=sh,width=5)
                building(d,24,34,77,32,p);roof(d,19,10,87,25,p);window(d,52,43,22,15,p)
            elif v==2: # overgrown stone ruin
                arch(d,22,39,84,72,p);masonry(d,18,77,22,34,p);masonry(d,88,68,22,43,p);moss(d,23,44,p);moss(d,85,61,p)
            elif v==3: # palisade and raised tower
                for x in range(8,117,12): post(d,x,72+(x%3)*4,10,39-(x%3)*4,p);poly(d,[(x,73),(x+5,62),(x+10,73)],b,sh)
                building(d,44,33,40,57,p);roof(d,38,15,52,20,p);window(d,54,44,19,16,p)
            else: # forest gate
                arch(d,24,33,80,78,p);roof(d,18,12,92,22,p);post(d,12,67,10,44,p);post(d,106,67,10,44,p);window(d,54,23,20,9,p)
        elif r==1:
            if v==0:
                masonry(d,23,57,80,54,p);arch(d,39,66,48,45,p);rect(d,16,53,94,8,hi);rect(d,27,44,72,9,b);window(d,28,78,7,17,p);window(d,93,78,7,17,p)
            elif v==1:
                for x,y,h in [(20,65,46),(49,23,88),(87,51,60)]:
                    poly(d,[(x,y+12),(x+9,y),(x+18,y+12),(x+21,111),(x-3,111)],b,sh);rect(d,x+2,y+16,3,h-19,hi);rect(d,x+6,y+25,7,3,sh)
                rect(d,12,104,103,7,b)
            elif v==2:
                masonry(d,23,42,82,69,p);arch(d,42,68,44,43,p);gear(d,64,52,16,p);rect(d,15,37,98,7,hi);rect(d,32,28,64,9,b)
            elif v==3:
                masonry(d,34,36,60,75,p);battlements(d,30,22,68,p);window(d,58,52,12,27,p);masonry(d,12,87,27,24,p);masonry(d,93,77,25,34,p)
            else:
                for j in range(7): rect(d,6+j*8,101-j*12,116-j*16,12,b);rect(d,6+j*8,101-j*12,116-j*16,2,hi);rect(d,114-j*8,103-j*12,8,10,sh)
                arch(d,48,78,32,33,p)
        elif r==2:
            if v==0:
                building(d,28,66,72,45,p);roof(d,22,29,84,38,p);poly(d,[(24,64),(64,30),(104,64),(92,62),(64,39),(36,62)],det);window(d,38,80,16,14,p,True);building(d,72,85,16,26,p)
            elif v==1:
                arch(d,15,41,98,70,p);rect(d,20,42,88,4,det);poly(d,[(27,46),(35,46),(32,61)],hi);poly(d,[(92,46),(99,46),(95,65)],hi)
            elif v==2:
                for x in (25,95): post(d,x,24,10,87,p)
                rect(d,17,22,94,7,sh);d.line([(30,30),(100,9)],fill=hi,width=2)
                building(d,37,39,49,28,p);window(d,44,45,14,14,p);window(d,63,45,14,14,p);d.line([(61,20),(61,39)],fill=sh,width=3)
                d.line([(30,66),(100,105)],fill=sh,width=3)
            elif v==3:
                masonry(d,24,73,80,38,p);roof(d,18,48,92,26,p);poly(d,[(18,74),(64,48),(110,74),(95,74),(64,57),(34,74)],det);window(d,43,84,15,14,p);building(d,72,90,16,21,p)
            else:
                masonry(d,27,50,74,61,p);battlements(d,23,38,82,p)
                for x in (11,93):masonry(d,x,28,24,83,p);battlements(d,x-2,16,28,p);rect(d,x,33,24,4,det)
                arch(d,49,74,30,37,p)
        elif r==3:
            if v==0:
                for x,y in [(14,56),(42,26),(83,40),(107,72)]:post(d,x,y,12,111-y,p);rect(d,x-3,y,18,6,hi);rect(d,x-3,104,18,7,b)
                rect(d,37,21,62,7,b);moss(d,40,27,p)
            elif v==1: # sunken wooden wreck
                poly(d,[(9,79),(115,65),(99,101),(71,111),(34,108)],b,sh);d.line([(15,80),(111,67)],fill=hi,width=3)
                for yy in (85,91,98): d.line([(24,yy),(100,yy-10)],fill=sh,width=1)
                post(d,58,15,7,61,p);d.line([(36,35),(88,28)],fill=sh,width=4);poly(d,[(64,31),(88,28),(81,52),(65,57)],hi,sh)
            elif v==2:
                poly(d,[(8,111),(17,62),(40,36),(62,31),(91,46),(115,84),(121,111)],b,sh);arch(d,38,58,54,53,p);moss(d,15,85,p);moss(d,96,82,p)
            elif v==3:
                masonry(d,18,55,92,56,p);arch(d,42,58,44,53,p);gear(d,64,45,17,p);post(d,27,30,8,29,p);post(d,92,30,8,29,p);rect(d,21,27,84,6,hi)
            else:
                for x in (16,98):post(d,x,47,14,64,p);rect(d,x-4,43,22,8,hi)
                arch(d,34,35,60,76,p);roof(d,12,10,104,25,p);rect(d,44,99,40,12,b);rect(d,48,95,32,4,hi)
        elif r==4:
            if v==0:
                for x in (15,103):post(d,x,33,10,78,p)
                post(d,11,26,106,10,p);d.line([(23,39),(49,66),(79,39),(107,66)],fill=sh,width=5);post(d,47,65,34,8,p)
            elif v==1:
                for x in (24,92):post(d,x,15,9,96,p)
                rect(d,19,13,87,9,sh);gear(d,64,23,11,p);d.line([(64,34),(64,82)],fill=hi,width=2);building(d,44,80,40,23,p);rect(d,47,84,34,3,hi)
            elif v==2:
                building(d,20,58,88,53,p);gear(d,43,76,15,p);gear(d,79,54,19,p);post(d,25,29,12,30,p);post(d,92,19,12,40,p);rect(d,23,25,16,5,hi);rect(d,90,15,16,5,hi)
            elif v==3:
                post(d,15,43,15,68,p);post(d,98,43,15,68,p);building(d,12,33,104,18,p);rect(d,23,40,82,3,hi)
                for x in (23,105):window(d,x-4,25,8,7,p,True)
                d.line([(31,49),(97,49)],fill=sh,width=2)
            else:
                building(d,14,54,100,57,p);building(d,41,32,45,30,p);post(d,20,16,12,42,p);post(d,96,7,11,51,p);gear(d,39,81,14,p);gear(d,84,81,14,p);window(d,56,40,16,10,p,True)
        else:
            if v==0:
                for x,y,w in [(14,61,23),(43,27,28),(81,47,32)]:
                    poly(d,[(x,y+8),(x+6,y),(x+w-6,y),(x+w,y+8),(x+w+3,111),(x-3,111)],b,sh);rect(d,x+4,y+12,3,111-y-15,hi)
            elif v==1:
                for x in (14,92):masonry(d,x,44,23,67,p)
                poly(d,[(7,41),(49,41),(55,52),(44,55),(7,55)],b,sh);poly(d,[(80,41),(121,41),(121,55),(87,55),(73,49)],b,sh)
                rect(d,11,39,38,4,hi);rect(d,81,39,36,4,hi)
            elif v==2:
                masonry(d,34,24,60,87,p);battlements(d,27,9,74,p);window(d,56,46,15,25,p);masonry(d,14,77,22,34,p);masonry(d,92,65,23,46,p)
            elif v==3:
                masonry(d,15,44,28,67,p);masonry(d,85,44,28,67,p);battlements(d,12,30,34,p);battlements(d,82,30,34,p);arch(d,40,50,48,61,p);rect(d,43,45,42,7,hi)
            else:
                masonry(d,22,39,84,72,p);battlements(d,18,24,92,p)
                for x in (10,96):masonry(d,x,23,22,88,p);battlements(d,x-2,9,26,p)
                arch(d,46,65,36,46,p);window(d,56,43,16,14,p,True)
        atlas.paste(im,(v*CW,r*CH))
atlas.save(OUT/'landmarks.png',optimize=True)

# Place the stage's signature structure at a supported midpoint, plus two
# complementary details. Exact positions are editable independently of gameplay.
placements={}
for f in sorted((ROOT/'levels').glob('*.json')):
    level=json.loads(f.read_text(encoding='utf-8'))
    w,h=level['width'],level['height'];region=level['region'];stage=level['stage']
    grounds=[g for g in level['ground'] if g[3]>1 and g[2]>=7]
    if not grounds: grounds=[g for g in level['ground'] if g[2]>=5]
    # Keep landmarks well within the map, on broad ground and apart from spawn/goal.
    candidates=[]
    for x,y,gw,gh in grounds:
        for center in range(x+4,x+gw-3,3):
            if 4<=center<=w-4 and y>=7: candidates.append((center,y))
    assert candidates, f
    used=[]
    for target,variant in [(.48,stage-1),(.18,(stage+1)%5),(.80,(stage+2)%5)]:
        # Prefer positions away from checkpoints/goal and each other, even though decorative.
        options=[p for p in candidates if all(abs(p[0]-q[0])>=10 for q in used)]
        if not options: continue
        def score(p):
            near_obj=sum(max(0,4-abs(p[0]-q[0]))*3 for q in [level['spawn'],level['goal']]+level.get('checkpoints',[]))
            return abs(p[0]-w*target)+near_obj
        x,y=min(options,key=score);used.append((x,y,variant))
    placements[f.stem]=sorted([list(p) for p in used])
(OUT/'stages.json').write_text(json.dumps(placements,indent=2)+'\n',encoding='utf-8')
print(f'{len(placements)} compositions; {sum(map(len,placements.values()))} landmarks; 30 architecture cells, 12 parallax layers.')
