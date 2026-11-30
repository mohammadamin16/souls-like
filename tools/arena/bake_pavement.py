from pathlib import Path
import argparse
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter, distance_transform_edt, maximum_filter
from scipy.interpolate import make_interp_spline
parser = argparse.ArgumentParser(description="Bake the scroll and fracture atlases from Rock Boulder Cracked 2K maps.")
parser.add_argument("maps", type=Path, help="Directory containing Diffuse.jpg, AO.jpg and nor_gl.jpg")
work = parser.parse_args().maps
out = Path(__file__).resolve().parents[2] / "art/arena"
W,H=1024,512
rng=np.random.default_rng(731)
def canvas(): return Image.new('L',(W*3,H))
def curve(points,closed=False):
 arr=np.array(points)
 p=np.concatenate(([0],np.cumsum(np.sqrt(np.sum(np.diff(arr,axis=0)**2,axis=1)))))
 return make_interp_spline(p,arr,k=min(3,len(arr)-1))(np.linspace(0,p[-1],max(24,int(p[-1]*W*1.5))))
def path(im, points, width, fill=255, closed=False):
 q=curve(points)
 for off in range(-1,4):
  xy=[((x+off)*W,(.5-y)*H) for x,y in q]
  draw=ImageDraw.Draw(im)
  if closed: draw.polygon(xy,fill=fill)
  else: draw.line(xy,fill=fill,width=width,joint='curve')
def sculpt(im,width,depth):
 mask=np.asarray(im)>127
 d=distance_transform_edt(mask)
 return np.minimum(1,d/width)**.72 *depth
def ripple(shape,step):
 a=rng.normal(size=(max(3,shape[0]//step), max(3,shape[1]//step)))
 return np.asarray(Image.fromarray(a.astype('float32')).resize((shape[1],shape[0]),Image.Resampling.BICUBIC))
def panel(variant):
 ribbons=canvas();leaves=canvas();tool=canvas();buds=canvas()
 if variant==0:
  # Acanthus scrolls sprout from a serpentine stem, with cut-away curling tips.
  path(ribbons,[(-.22,-.06),(0,.08),(.18,.19),(.41,.065),(.55,-.14),(.73,-.17),(1,.08),(1.18,.19)],17)
  for dx,sign in [(0,1),(.5,-1)]:
   def q(pts): return [(dx+x,sign*y) for x,y in pts]
   path(ribbons,q([(-.045,.047),(.068,-.035),(.13,-.18),(.22,-.232),(.30,-.17),(.31,-.070),(.26,-.024),(.225,-.043),(.236,-.083)]),18)
   for pts in [
    [(.055,-.042),(.092,-.112),(.078,-.203),(.041,-.258),(.12,-.242),(.165,-.178),(.141,-.111),(.055,-.042)],
    [(.12,.155),(.161,.21),(.184,.268),(.20,.284),(.248,.263),(.255,.213),(.207,.173),(.12,.155)],
    [(.25,.15),(.295,.18),(.338,.242),(.34,.272),(.389,.226),(.372,.15),(.32,.116),(.25,.15)],
    [(.31,.103),(.38,.128),(.442,.171),(.47,.211),(.484,.157),(.455,.102),(.391,.072),(.31,.103)]]:
    path(leaves,q(pts),1,closed=True)
   for pts in [[(.064,-.057),(.113,-.14),(.088,-.206)],[(.154,.17),(.22,.213),(.219,.25)],[(.28,.155),(.343,.192),(.352,.228)],[(.35,.10),(.407,.122),(.45,.161)]]:
    path(tool,q(pts),3)
   path(buds,q([(.235,-.079),(.246,-.103),(.262,-.093),(.264,-.07),(.251,-.057),(.235,-.079)]),1,closed=True)
 else:
  # Crossed double-strand endless knot with interrupted underpasses.
  for k in range(2):
   phase=k*.5
   for side in [-1,1]:
    points=[(x,.18*np.sin(2*np.pi*(x+phase))+side*.041) for x in np.linspace(-.08,1.08,41)]
    path(ribbons,points,17)
   path(tool,[(x,.18*np.sin(2*np.pi*(x+phase))) for x in np.linspace(-.08,1.08,41)],3)
  for mid in [.23,.73]:
   for sign in [-1,1]:
    p=[(mid+.002,sign*.034),(mid+.05,sign*.086),(mid+.002,sign*.128),(mid-.05,sign*.086),(mid+.002,sign*.034)]
    path(buds,p,1,closed=True)
 # Beaded borders alternate with a twisted cable and narrow chisel tracks.
 for off in range(16):
  x=off/16
  for sign in (-1,1):
   path(buds,[(x-.021,sign*.327),(x,sign*.351),(x+.021,sign*.327),(x,sign*.304),(x-.021,sign*.327)],1,closed=True)
   path(tool,[(x-.014,sign*.318),(x+.006,sign*.342)],2)
 yy=np.linspace(.5,-.5,H)[:,None]; ay=np.abs(yy)
 height=np.zeros((H,W*3),np.float32)
 height += .030*np.exp(-((ay-.455)/.021)**2)+.015*np.exp(-((ay-.392)/.013)**2)
 height -= .016*np.exp(-((ay-.425)/.009)**2)
 height += .011*np.exp(-((ay-.286)/.008)**2)
 height+=sculpt(ribbons,7,.035)+sculpt(leaves,18,.034)+sculpt(buds,9,.031)
 height-=np.asarray(tool)/255.*.013
 height+=.005*(ay>.375)
 v=height[:,W:2*W]
 erosion=ripple((H,W),42)*.20 + ripple((H,W),15)*.08 + ripple((H,W),5)*.04
 # Blend at seam. A different world-space wear layer varies consecutive carvings.
 soft=np.sin(np.pi*(np.arange(W)+.5)/W)**.38
 wear=np.clip(.83+erosion*soft[None,:],.31,1.)
 v=v*wear+ripple((H,W),5)*.0016
 v=gaussian_filter(v,.82,mode='wrap')
 slope_x=np.clip((np.roll(v,-1,axis=1)-np.roll(v,1,axis=1))*W/(2*2.6),-2,2)
 slope_y=np.clip((np.roll(v,-1,axis=0)-np.roll(v,1,axis=0))*H/(2*1.3),-2,2)
 horizon=gaussian_filter(maximum_filter(v,13,mode='wrap'),4,mode='wrap')-v
 return np.stack([.5+slope_x*.24,.5+slope_y*.24,np.clip((v+.019)/.08,0,1),np.clip(horizon*15,0,1)],axis=2)
packed=np.concatenate([panel(0),panel(1)],axis=0)
Image.fromarray(np.uint8(np.clip(packed,0,1)*255),'RGBA').save(out/'pavement_carving.png',optimize=True)
diff=np.asarray(Image.open(work/'Diffuse.jpg').convert('L'),dtype='float32')/255.
ao=np.asarray(Image.open(work/'AO.jpg').convert('L'),dtype='float32')/255.
normal=np.asarray(Image.open(work/'nor_gl.jpg').convert('RGB'),dtype='float32')/255.
# Keep visible geological creases and separate the original ochre hue from our basalt palette.
lum=np.clip(.51+(diff-np.percentile(diff,52)) * 2.15,0,1)
tex=np.dstack((lum,normal[:,:,0],normal[:,:,1],ao))
Image.fromarray(np.uint8(np.clip(tex,0,1)*255),'RGBA').save(out/'pavement_fracture.png',optimize=True)
