# Seamless wind-stretched noise, storing independent large and small scales for the fog sheets.
import numpy as np
from scipy.ndimage import gaussian_filter, map_coordinates
from PIL import Image
from pathlib import Path
n=512
y,x=np.indices((n,n), dtype=float)
rng=np.random.default_rng(87361)
def field(sy,sx):
    data=gaussian_filter(rng.normal(size=(n,n)),(sy,sx),mode='wrap')
    return (data-np.mean(data))/np.std(data)
dx=field(24,24)*23+field(6,10)*4
dy=field(14,35)*12+field(4,9)*2
def curl(z):
    v=map_coordinates(z,[y+dy,x+dx],order=1,mode='grid-wrap')
    return np.clip(0.50+0.203*v,0,1)
broad=curl(field(11,29)*.74+field(5,13)*.52+field(2.5,7)*.23)
fine=curl(field(5,12)*.82+field(2,5)*.46+field(1,2)*.16)
threads=curl(field(6,42)*.84+field(2,10)*.38)
data=np.stack([broad,fine,threads],axis=-1)
Image.fromarray(np.uint8(data*255)).save(Path(__file__).resolve().parents[2] / 'art/arena/weather/turbulence.jpg',quality=94,subsampling=0)
