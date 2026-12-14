"""Rebuild six original region boards (Pillow). Routes are drawn by overworld.gd."""
from PIL import Image, ImageDraw
from pathlib import Path
import random
ROOT=Path(__file__).resolve().parents[1]
# sea, wave, rim, land, dark, mid, light
palettes=[('#28566a','#4b8792','#d6ac76','#729a60','#284f47','#497a54','#99c379'),('#535666','#77768a','#ad7b50','#d9ac64','#785741','#aa7548','#f2d599'),('#33536e','#608ba1','#8497a9','#b6d4d9','#415971','#779dab','#e6eff0'),('#246484','#4e96a6','#d4b386','#77a9a4','#2d6476','#4f8d8b','#c9ded0'),('#39354e','#61576a','#6e6378','#918291','#4b4256','#706479','#c1a9b3'),('#4f3041','#995746','#8a504b','#ac6f56','#543b48','#895349','#edb366')]
for i,p in enumerate(palettes):
    sea,wave,rim,land,dark,mid,light=p; rng=random.Random(47+i*127)
    im=Image.new('RGB',(240,135),'#182735'); d=ImageDraw.Draw(im)
    d.rectangle((4,26,235,111),fill=sea,outline='#526974')
    for y in range(28,111,5):
        for x in range(8,233,9):
            xx=x+rng.randrange(4); yy=y+rng.randrange(3);d.line((xx,yy,xx+2,yy),fill=wave)
    # A distinct coastline, with generous terrain around all playable nodes.
    shore=[(12,43+i%3*3),(20,33),(44,28),(67,30),(89,26),(111,30),(136,27),(158,29),(183,27),(207,33),(226,43),(230,60),(226,88),(211,101),(183,107),(161,103),(142,108),(119,105),(96,109),(71,104),(48,108),(27,99),(14,87),(10,68)]
    d.polygon([(x,y+3) for x,y in shore],fill=dark);d.polygon(shore,fill=rim,outline=dark)
    inner=[(x+(2 if x<120 else -2),y+(3 if y<70 else -3)) for x,y in shore]
    d.polygon(inner,fill=land)
    for _ in range(180):
        x=rng.randrange(15,226);y=rng.randrange(29,106)
        if im.getpixel((x,y))==tuple(bytes.fromhex(land[1:])):
            d.point((x,y),fill=mid if rng.randrange(2) else light)
    def tree(x,y):
        d.rectangle((x-1,y+2,x+1,y+7),fill='#725143')
        d.polygon([(x,y-6),(x-5,y+2),(x-3,y+2),(x-6,y+5),(x+6,y+5),(x+3,y+2),(x+5,y+2)],fill=dark)
        d.polygon([(x,y-5),(x-4,y+1),(x-2,y+1),(x-4,y+3),(x+4,y+3),(x+2,y+1),(x+4,y+1)],fill=mid)
        d.line((x,y-5,x-3,y),fill=light)
    def rock(x,y):
        d.polygon([(x-5,y+3),(x-5,y-1),(x-1,y-5),(x+4,y-2),(x+5,y+3)],fill=dark)
        d.polygon([(x-4,y-1),(x-1,y-4),(x+3,y-2),(x+1,y+1)],fill=mid);d.point((x-1,y-4),fill=light)
    def mountain(x,y):
        d.polygon([(x-12,y+6),(x-4,y-7),(x,y-3),(x+5,y-12),(x+14,y+6)],fill=dark)
        d.polygon([(x-9,y+3),(x-4,y-7),(x,y-3),(x+5,y-12),(x+8,y-5),(x+2,y+3)],fill=mid)
        d.polygon([(x-6,y-3),(x-4,y-7),(x,y-3),(x+5,y-12),(x+8,y-5),(x+4,y-6),(x+1,y-2)],fill=light)
    def ruin(x,y):
        d.rectangle((x-9,y+5,x+9,y+7),fill=dark)
        for a in [-7,0,7]:
            d.rectangle((x+a-1,y-4,x+a+2,y+4),fill=mid);d.line((x+a-1,y-4,x+a-1,y+4),fill=light)
        d.rectangle((x-10,y-6,x+10,y-4),fill=light);d.line((x-10,y-3,x+10,y-3),fill=dark)
    def dune(x,y):
        d.polygon([(x-10,y+4),(x-4,y-3),(x+4,y-6),(x+11,y+4)],fill=mid)
        d.line((x-7,y+3,x+3,y-5,x+8,y+2),fill=light)
    # Scenery clusters; route markers remain the top-most layer in the game.
    positions=[(23,46),(39,35),(53,56),(69,45),(88,35),(102,54),(120,38),(138,51),(160,36),(180,52),(202,38),(215,68),(33,91),(51,99),(80,93),(102,100),(129,94),(153,100),(184,93),(205,96)]
    for j,(x,y) in enumerate(positions):
        if i==0: (tree if j%4 else rock)(x,y)
        elif i==1: (dune if j%4 else ruin)(x,y)
        elif i==2: (mountain if j%3==0 else tree)(x,y)
        elif i==3: (ruin if j%4==0 else rock)(x,y)
        elif i==4: (mountain if j%4==0 else rock)(x,y)
        else: (mountain if j%3==0 else rock)(x,y)
    if i==3:
        d.polygon([(94,60),(111,57),(132,62),(151,59),(168,68),(159,79),(139,83),(119,78),(98,83),(88,73)],fill=sea,outline=dark)
        for x,y in [(103,69),(125,65),(138,75),(153,70)]:d.line((x,y,x+5,y),fill=wave)
    if i==5:
        # A distinct fortress silhouette as the destination landmark.
        x,y=213,53
        d.rectangle((x-15,y-13,x+15,y+14),fill=dark,outline='#342735')
        d.rectangle((x-11,y-9,x+11,y+10),fill=mid)
        for xx in [-15,-5,5,15]: d.rectangle((x+xx-3,y-17,x+xx+3,y-10),fill=dark)
        d.rectangle((x-4,y+1,x+4,y+14),fill='#392c38');d.rectangle((x-2,y-7,x+2,y-3),fill=light)
    d.rectangle((0,0,239,134),outline='#72978f'); d.line((3,25,236,25),fill='#4e6870');d.line((3,111,236,111),fill='#4e6870')
    im.save(ROOT/'assets'/'ui'/f'region_{i+1:02}.png')
