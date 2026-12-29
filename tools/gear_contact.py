"""Measure a loose piece in an existing atlas. No writes or runtime pixel reads."""
import argparse
import math
from PIL import Image

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("atlas")
parser.add_argument("region", type=int, nargs=4, metavar="XYWH")
parser.add_argument("start", type=float, help="rotation at touchdown, radians")
parser.add_argument("end", type=float, help="rotation at rest, radians")
args = parser.parse_args()
x,y,w,h = args.region
with Image.open(args.atlas) as atlas:
    if min(x,y)<0 or min(w,h)<1 or x+w>atlas.width or y+h>atlas.height:
        parser.error("region outside atlas")
    alpha = atlas.crop((x,y,x+w,y+h)).convert("RGBA").getchannel("A").point(lambda a: 255 if a>=128 else 0)

# A linear projection takes its extrema at the ends of each opaque row.
edge = []
for row in range(h):
    span = alpha.crop((0,row,w,row+1)).getbbox()
    if span:
        edge.extend(((col-w/2)/max(w,h),(row+0.5-h/2)/max(w,h)) for col in (span[0],span[2]))
if not edge:
    parser.error("empty alpha mask")

for spin in (1,-1):
    radius = 0.0
    sole = []
    for step in range(31):
        angle = spin*(args.start+(args.end-args.start)*step/30)
        c,s = math.cos(angle),math.sin(angle)
        radius = max(radius,max(abs(c*u-s*v) for u,v in edge))
        if step%15==0:
            sole.append(max(s*u+c*v for u,v in edge))
    print("spin %+d: Vector4(%.3f,%.3f,%.3f,%.3f)"%(spin,*sole,radius))
