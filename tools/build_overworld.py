"""Generate original, deterministic pixel-art map background. Requires Pillow."""
from PIL import Image, ImageDraw
from pathlib import Path
import random
ROOT=Path(__file__).resolve().parents[1]
random.seed(64)
im=Image.new('RGB',(240,135),'#192735');d=ImageDraw.Draw(im)
# Sea, rim and irregular island silhouette. All decoration and routes are original.
d.rectangle((4,15,235,112),fill='#1b475b',outline='#668a86')
d.rectangle((6,17,233,110),fill='#347c95')
for y in range(19,110,6):
    for x in range(8,233,11):
        xx=x+random.randrange(0,5); yy=y+random.randrange(0,4)
        d.line((xx,yy,xx+2,yy),fill=random.choice(['#4a9bac','#28627d','#428fa6']))
island=[(15,48),(19,39),(31,34),(36,25),(58,25),(65,19),(103,19),(110,24),(124,23),(131,19),(174,19),(181,25),(204,25),(219,39),(227,58),(223,79),(214,88),(197,89),(190,102),(174,107),(141,107),(131,103),(111,106),(95,109),(62,108),(48,101),(31,94),(20,81),(15,70)]
d.polygon([(x,y+3) for x,y in island],fill='#20485e');d.polygon(island,fill='#cfa66a',outline='#263f48')
inner=[(20,49),(24,42),(35,38),(40,29),(59,30),(68,23),(101,23),(111,28),(125,27),(134,23),(172,23),(183,29),(203,29),(215,42),(222,59),(218,77),(210,83),(193,84),(187,98),(172,103),(143,103),(131,99),(111,102),(94,105),(64,104),(50,97),(34,90),(25,79),(20,69)]
d.polygon(inner,fill='#5e936a')
# Six zones blend around their roads. A central gulf divides the two branches.
d.polygon([(41,29),(60,29),(69,23),(101,23),(111,28),(122,27),(116,51),(94,58),(73,51),(53,51),(44,43)],fill='#a5c7c7')
d.polygon([(125,27),(134,23),(172,23),(183,29),(189,43),(178,50),(145,55),(116,51)],fill='#766c7d')
d.polygon([(45,80),(63,72),(86,74),(113,70),(126,83),(119,101),(94,105),(64,104),(50,97),(34,90)],fill='#d6ad6c')
d.polygon([(126,83),(146,75),(166,75),(184,83),(187,98),(172,103),(143,103),(131,99),(119,101)],fill='#659c9c')
d.polygon([(189,30),(203,29),(215,42),(222,59),(218,77),(210,83),(193,84),(184,73),(185,51)],fill='#ae6b55')
d.polygon([(83,58),(101,51),(116,54),(137,59),(150,57),(167,64),(165,72),(148,78),(125,77),(107,70),(93,72)],fill='#294c60');d.polygon([(88,59),(102,55),(116,58),(136,63),(150,61),(162,66),(159,70),(148,74),(126,73),(107,67),(94,69)],fill='#428da0')
# Small environmental motifs, deliberately outside the travel lanes.
def tree(x,y, snow=False):
    leaf='#c9e3e1' if snow else '#38735c'; shade='#699da0' if snow else '#235a4c'; hi='#e2eeee' if snow else '#7abb74'
    d.rectangle((x-1,y+5,x+1,y+9),fill='#725143');d.polygon([(x,y-5),(x-5,y+3),(x-3,y+3),(x-6,y+7),(x+6,y+7),(x+3,y+3),(x+5,y+3)],fill=shade)
    d.polygon([(x,y-4),(x-4,y+2),(x-2,y+2),(x-4,y+5),(x+4,y+5),(x+2,y+2),(x+4,y+2)],fill=leaf);d.line((x,y-4,x-3,y+1),fill=hi)
def mountain(x,y,snow=False):
    dark='#4c4d63';mid='#8793a4' if snow else '#9a8490';light='#e3f0e5' if snow else '#c5adb0'
    d.polygon([(x-9,y+5),(x-2,y-7),(x+1,y-5),(x+4,y-10),(x+12,y+5)],fill=dark)
    d.polygon([(x-7,y+3),(x-2,y-7),(x+1,y-5),(x+4,y-10),(x+7,y-4),(x+2,y+3)],fill=mid);d.polygon([(x-4,y-3),(x-2,y-7),(x+1,y-5),(x+4,y-10),(x+7,y-4),(x+4,y-5),(x+2,y-2),(x,y-3)],fill=light)
def dune(x,y):
    d.polygon([(x-7,y+3),(x-2,y-3),(x+3,y-5),(x+9,y+3)],fill='#b47e4d');d.line((x-5,y+2,x+2,y-4,x+7,y+2),fill='#f1d18b')
def rock(x,y):
    d.polygon([(x-4,y+3),(x-4,y-1),(x-1,y-4),(x+3,y-3),(x+5,y+2)],fill='#6b5968');d.line((x-3,y-1,x-1,y-3,x+2,y-2),fill='#b29b9a')
for x,y in [(25,48),(35,46),(27,57),(30,80),(40,83),(59,58),(68,65),(58,75),(73,55)]: tree(x,y)
for x,y in [(65,42),(76,43),(98,43),(110,42),(68,25),(96,25)]:
    if y>28: tree(x,y,True)
for x,y in [(91,25),(105,36),(120,37),(136,43),(159,43),(174,39),(168,26)]: mountain(x,y,x<122)
for x,y in [(62,86),(67,100),(92,85),(102,97),(110,84)]: dune(x,y)
for x,y in [(55,87),(102,102),(120,94),(134,88),(165,84),(177,101),(202,79),(194,40)]: rock(x,y)
# Ruin in the southern marsh.
for x in [139,146,153,160]:
    d.rectangle((x,79,x+3,85),fill='#4a666b');d.rectangle((x-1,78,x+4,79),fill='#bac2a2');d.line((x,81,x,84),fill='#8a9b8e')
d.rectangle((137,86,166,87),fill='#435d63');d.rectangle((137,76,165,77),fill='#9fafa0')
# Forge and molten ridges.
d.polygon([(193,54),(201,37),(208,37),(218,55)],fill='#593e4b');d.polygon([(195,53),(202,38),(205,38),(208,43),(207,53)],fill='#a65d55');d.line((201,38,207,38),fill='#f4ad62',width=2);d.line((206,40,210,49,208,56),fill='#e47e48',width=2)
for x,y in [(199,72),(214,75),(216,59)]: rock(x,y)
# Narrow dirt roads with a crisp shadow; coordinates match map script.
links=[[(35,64),(49,64),(49,32),(82,32)],[(35,64),(49,64),(49,95),(82,95)],[(82,32),(151,32)],[(82,95),(151,95)],[(151,32),(183,32),(183,64),(207,64)],[(151,95),(183,95),(183,64),(207,64)]]
for route in links:
    d.line([(x,y+1) for x,y in route],fill='#39474d',width=7,joint='curve');d.line(route,fill='#644d48',width=5,joint='curve');d.line(route,fill='#dfba7d',width=3,joint='curve')
    for (x1,y1),(x2,y2) in zip(route,route[1:]):
        if x1==x2:
            for y in range(min(y1,y2)+3,max(y1,y2),6):d.point((x1,y),fill='#fbdb9c')
        else:
            for x in range(min(x1,x2)+3,max(x1,x2),6):d.point((x,y1),fill='#fbdb9c')
for x,y in [(35,64),(82,32),(151,32),(82,95),(151,95),(207,64)]:
    d.rectangle((x-7,y-7,x+7,y+7),fill='#715c4d',outline='#283d46');d.rectangle((x-5,y-5,x+5,y+5),fill='#e1c68e')
# Pixel border and title/HUD bands.
d.rectangle((0,0,239,134),outline='#72978f');d.line((3,13,236,13),fill='#4e6870');d.line((3,114,236,114),fill='#4e6870')
im.save(ROOT/'assets/ui/overworld.png')
