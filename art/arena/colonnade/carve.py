"""Bake a carved heraldic panel and an original game-ready modular ruined colonnade."""
from array import array
import json
import math
from pathlib import Path
import random
import struct
import sys

HERE = Path(__file__).parent
TAU = math.tau
rng = random.Random(827)


def carved_panel():
    from PIL import Image, ImageDraw, ImageFilter
    import numpy as np
    # Height field for the facing panel. The two beasts grow out of a braided root.
    width, height, scale = 256, 640, 2
    tile = Image.new("L", (width*scale, height*scale), 46)
    draw = ImageDraw.Draw(tile)

    def line(points, w, value):
        draw.line([(round(x*scale), round(y*scale)) for x,y in points], fill=value,
                  width=max(1,round(w*scale)), joint="curve")

    def bez(a,b,c,d,steps=22):
        return [tuple(a[k]*(1-t)**3 + 3*b[k]*t*(1-t)**2 + 3*c[k]*t*t*(1-t) + d[k]*t**3
                      for k in range(2)) for t in (i/steps for i in range(steps+1))]

    def band(pts,w,highlight=152):
        line(pts,w+2,31)
        for factor,value in ((1,83),(.79,114),(.53,highlight),(.21,highlight+15)):
            line(pts,w*factor,value)

    def leaf(a,b,c,d,w):
        # Flared pointed blade, pinched at its base, scored down the central rib.
        centers=bez(a,b,c,d,24)
        edges=[[],[]]
        for i,p in enumerate(centers):
            u=i/(len(centers)-1)
            q=centers[min(i+1,len(centers)-1)]
            prev=centers[max(0,i-1)]
            dx,dy=q[0]-prev[0],q[1]-prev[1]
            length=max(.01,math.hypot(dx,dy))
            radius=w*(math.sin(u*math.pi)**.70)*(1-.38*u)
            for side,edge in zip((-1,1),edges):
                edge.append((p[0]-side*dy/length*radius,p[1]+side*dx/length*radius))
        polygon=edges[0]+edges[1][::-1]
        draw.polygon([(int(x*scale),int(y*scale)) for x,y in polygon], fill=124)
        line(edges[0],1.7,165)
        line(centers,1.9,79)

    # Raised mitered frame, with a bottom sill and an ogee arch above the carving.
    for inset,shade in ((3,101),(7,65),(9,142),(12,98),(16,68)):
        pts=[(inset+11,620-inset*.2),(inset,609-inset*.15),(inset,67+inset*.2),
             (37+inset*.6,34+inset*.4),(110,22+inset*.48),(128,10+inset*.56),
             (146,22+inset*.48),(219-inset*.6,34+inset*.4),(256-inset,67+inset*.2),
             (256-inset,609-inset*.15),(245-inset,620-inset*.2),(inset+11,620-inset*.2)]
        line(pts,2.8,shade)
    for sign in (-1,1):
        flip=lambda p:(128+sign*(p[0]-128),p[1])
        def curve(*points): return [flip(q) for q in bez(*points)]
        # Interlace tapers into an open-mouthed, horned serpent facing the crest.
        trunk=curve((111,590),(62,522),(188,477),(131,409))
        trunk+=curve((131,409),(67,349),(57,322),(80,288))
        trunk+=curve((80,288),(122,237),(114,230),(80,221))
        trunk+=curve((80,221),(43,211),(36,180),(56,157))
        trunk+=curve((56,157),(68,145),(80,151),(85,141))
        band(trunk,12)
        for i in range(12,len(trunk)-4,6):
            x,y=trunk[i]
            line([(x-2.8,y-1.5),(x+.8,y+1.8),(x+3.7,y-.4)],1,94)
        for a,b,c,d,w in [
            ((70,152),(56,137),(49,132),(49,111),7),
            ((72,150),(64,136),(69,122),(58,109),4),
            ((74,148),(75,131),(91,127),(84,116),4.5),
            ((52,168),(45,163),(35,161),(30,150),3),
            ((48,180),(39,180),(32,176),(27,169),3),
            ((54,192),(40,194),(35,191),(28,186),3),
            ((69,205),(55,212),(44,211),(34,209),3.5),
            ((66,296),(44,293),(27,287),(30,262),6),
            ((64,314),(39,319),(25,311),(23,303),5),
            ((75,351),(62,364),(42,371),(28,358),7),
            ((103,384),(73,397),(51,411),(37,402),6),
            ((130,420),(104,439),(71,449),(53,436),6),
            ((128,466),(108,489),(72,500),(49,486),7),
            ((108,518),(87,534),(64,537),(48,528),6)]:
            leaf(*[flip(q) for q in (a,b,c,d)],w)
        band(curve((70,150),(78,141),(84,132),(101,132)),8,171)
        band(curve((77,152),(87,151),(91,142),(101,142)),4,150)
        line([flip((83,141)),flip((87,139)),flip((90,139))],2,36)
        # Small lanceolate secondary foliage fills the narrow recess along its outer border.
        for y in range(207,574,43):
            leaf(*[flip(q) for q in ((30,y+19),(33,y+5),(42,y+1),(44,y-11))],3.6)
        for j in range(16):
            y=80+j*33
            band([flip((21,y)),flip((23,y+3)),flip((21,y+6))],2,118)
        leaf(*[flip(q) for q in ((119,86),(102,75),(92,67),(83,67))],6)
        leaf(*[flip(q) for q in ((122,97),(110,95),(98,91),(93,84))],4)
    # Ember-shaped cartouche between the two facing creatures.
    for cx,cy,rx,ry,w in ((128,124,24,35,4),(128,124,18,27,2),(128,304,15,27,3),(128,562,9,21,2)):
        band([(cx,cy-ry),(cx+rx,cy),(cx,cy+ry),(cx-rx,cy),(cx,cy-ry)],w)
    for y in (121,301): band([(128,y-10),(132,y),(128,y+10),(124,y),(128,y-10)],4,178)
    tile=tile.filter(ImageFilter.GaussianBlur(.72*scale)).resize((width,height),Image.Resampling.LANCZOS)
    relief=np.asarray(tile,dtype=np.float32)/255.
    broad=np.asarray(tile.filter(ImageFilter.GaussianBlur(4.3)),dtype=np.float32)/255.
    rng_np=np.random.default_rng(112)
    weather=rng_np.normal(0,.015,relief.shape).astype(np.float32)
    dx=np.gradient(relief,axis=1)*7.9
    dy=np.gradient(relief,axis=0)*7.9
    length=np.sqrt(1+dx*dx+dy*dy)
    # R/G hold tangent-space normals; B is the occluded face tone.
    result=np.stack((.5-.5*dx/length,.5+.5*dy/length,
                     np.clip(.40+relief*.68+(relief-broad)*.30+weather,0,1)),axis=-1)
    Image.fromarray(np.uint8(np.clip(result*255,0,255))).save(HERE/'carved_serpents.png')


def sub(a,b): return tuple(x-y for x,y in zip(a,b))
def add(a,b): return tuple(x+y for x,y in zip(a,b))
def mul(a,t): return tuple(x*t for x in a)
def mix(a,b,t): return add(mul(a,1-t),mul(b,t))
def cross(a,b): return (a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0])
def unit(a):
    mag=math.sqrt(sum(v*v for v in a))
    return mul(a,1/max(.00001,mag))


class Mesh:
    def __init__(self):
        self.position=[]; self.normal=[]; self.uv=[]; self.ornament=[]; self.colors=[]; self.index=[]
    def face(self,ps,shade,ornament=False,fire=0,uv2=None):
        normal=unit(cross(sub(ps[1],ps[0]),sub(ps[2],ps[0])))
        dx=unit(sub(ps[1],ps[0]))
        dy=unit(cross(normal,dx))
        index=len(self.position)
        for i,v in enumerate(ps):
            self.position.append(v);self.normal.append(normal)
            if abs(normal[1])>.66: uv=(v[0]*.39,v[2]*.39)
            elif abs(normal[0])>abs(normal[2]): uv=(v[2]*.41,-v[1]*.41)
            else: uv=(v[0]*.41,-v[1]*.41)
            self.uv.append(uv)
            self.ornament.append(uv2[i] if uv2 else (0,0))
            self.colors.append((shade,float(ornament),fire))
        for i in range(1,len(ps)-1): self.index.extend([index,index+i,index+i+1])


def band(mesh, bottom, top, sides, shade, yaw=math.pi/8,seed=0,breakage=0,center=(0,0,0)):
    # Row tuples are y/radius. Tapered facets and broken arrises catch grazing light.
    def ring(row):
        y,r=row
        out=[]
        for i in range(sides):
            a=TAU*i/sides+yaw
            offset=.019*math.sin(a*7+seed)+.012*math.cos(a*11+seed*.67)
            crack=breakage*(.49*math.cos(a*3+seed)+.27*math.sin(a*5-seed))
            out.append(add(center,((r+offset)*math.cos(a),y+crack*(1 if row==top else 0),(r+offset)*math.sin(a))))
        return out
    low,high=ring(bottom),ring(top)
    for i in range(sides):
        j=(i+1)%sides
        mesh.face([low[i],high[i],high[j],low[j]],shade*(.95+.046*math.sin(i*19+seed)**2))
    return high


def profile(mesh, rows, n,shade,seed=0,center=(0,0,0),yaw=math.pi/8, cap=False,broken=0):
    for i,(a,b) in enumerate(zip(rows,rows[1:])):
        band_shade=shade*(.73 if b[1]<a[1]-.08 else 1)
        ring=band(mesh,a,b,n,band_shade,yaw,seed,broken if i==len(rows)-2 else 0,center)
    if cap: mesh.face(ring[::-1],shade*.88)


def plaque(m,p,r0,r1,y0,y1,sides,shade,seed):
    # Each ashlar has a weathered stone bead, a recessed field and a fine raised inner lip.
    theta=(p+.5)*TAU/sides+math.pi/8
    outward=(math.cos(theta),0,math.sin(theta)); tangent=(-math.sin(theta),0,math.cos(theta))
    w0=r0*math.sin(math.pi/sides); w1=r1*math.sin(math.pi/sides)
    def point(u,t,raised):
        r=(r0*(1-t)+r1*t)*math.cos(math.pi/sides)+raised
        return add(mul(outward,r),add((0,y0*(1-t)+y1*t,0),mul(tangent,(w0*(1-t)+w1*t)*u)))
    def rect(u0,u1,t0,t1,off):
        return [point(u0,t0,off),point(u0,t1,off),point(u1,t1,off),point(u1,t0,off)]
    outer=rect(-.89,.89,.045,.965,.004)
    bead=rect(-.85,.85,.056,.951,.047)
    lip=rect(-.74,.74,.073,.927,.039)
    inner=rect(-.69,.69,.085,.913,.007)
    for lo,hi,tone in ((outer,bead,shade*.85),(bead,lip,shade*1.02),(lip,inner,shade*.66)):
        for i in range(4): m.face([lo[i],hi[i],hi[(i+1)%4],lo[(i+1)%4]],tone)
    m.face(inner,shade,True,0,[(0,1),(0,0),(1,0),(1,1)])
    # Raised corner arrises trace vertical edges between the relief faces.
    m.face([point(-.997,.02,.018),point(-.997,.98,.018),point(-.948,.98,.038),point(-.948,.02,.038)],shade*.90)


def crest(m,p,r,y,shade):
    a=(p+.5)*TAU/8+math.pi/8
    out=(math.cos(a),0,math.sin(a)); across=(-math.sin(a),0,math.cos(a))
    def at(u,h,d): return add(mul(out,r+d),add(mul(across,u),(0,y+h,0)))
    # Lancets hang beneath the outer cornice, with a narrow shadow cast by the corbel.
    outline=[(-.23,.05),(-.18,.38),(-.10,.47),(0,.42),(.12,.48),(.20,.34),(.23,.05),(0,-.32)]
    center=at(0,.12,.15)
    rim=[at(u,h,.036) for u,h in outline]
    for i in range(len(rim)): m.face([center,rim[i],rim[(i+1)%len(rim)]],shade*(.84+.16*(i%3)/2))


def column(variant,broken=False):
    m=Mesh()
    s=variant*.63
    # The lowest plinth is eight-sided and scarcely wider than the shaft. The weathered
    # crown has deep dark undercuts and a massive polygonal abacus rather than scrolls.
    profile(m,[(-1.9,1.46),(-.26,1.46),(-.18,1.65),(.05,1.65),(.11,1.56),(.32,1.55),
               (.38,1.44),(.43,1.46),(.54,1.46),(.63,1.23),(.82,1.25),(.96,1.17),(1.15,1.15)],
            8,.62,s)
    count=(3 if variant%2 else 2) if broken else 8
    r0=1.15; y=1.15
    for row in range(count):
        h=(2.18+.16*math.sin(row*1.58+s))*(1+.035*math.sin(variant*1.4))
        r1=r0-(.28/8)
        shade=.64+.10*math.sin(variant*.73+row*1.7)**2
        shattered=broken and row==count-1
        profile(m,[(y,r0-.055),(y+.045,r0-.055),(y+.082,r0),(y+.15,r0),
                   (y+h-.13,r1+.008),(y+h-.058,r1+.019),(y+h-.020,r1-.042)],
                8,shade,s,cap=shattered,broken=.88 if shattered else 0)
        if not shattered:
            for i in range(8):
                plaque(m,i,r0+.061,r1+.061,y+.12,y+h-.105,8,shade,s)
        y+=h; r0=r1
    if not broken:
        profile(m,[(y,r0-.04),(y+.045,r0+.04),(y+.15,r0+.06),(y+.20,r0+.02),
                   (y+.46,r0+.15),(y+.69,r0+.23),(y+.72,r0+.32),(y+.84,r0+.34),
                   (y+.86,r0+.25),(y+.94,r0+.25),(y+1.01,r0+.43),
                   (y+1.25,r0+.45),(y+1.29,r0+.51),(y+1.40,r0+.51),(y+1.43,r0+.43)],
                8,.68,s,cap=True)
        for i in range(8): crest(m,i,r0*.924,y+.38,.73)
    return m


def ashlar(m,a0,a1,ri,ro,low,high,s,tone):
    # Separate stones leave narrow mortar breaks around each course of the ring.
    def arc(r,h,a): return (r*math.cos(a),h,r*math.sin(a))
    h0=high+.032*math.sin(s*3.1)
    h1=high+.029*math.sin(s*6.7)
    mids=(a0,(a0+a1)*.5,a1)
    front=[arc(ri,h,a) for h,a in zip((h0,high,h1),mids)]
    back=[arc(ro,h,a) for h,a in zip((h0,high,h1),mids)]
    front_low=[arc(ri,low,a) for a in mids]
    back_low=[arc(ro,low,a) for a in mids]
    for k in range(2):
        m.face([front[k],front_low[k],front_low[k+1],front[k+1]],tone*.83)
        m.face([front[k],front[k+1],back[k+1],back[k]],tone)
        m.face([back[k],back[k+1],back_low[k+1],back_low[k]],tone*.9)
    m.face([front[0],back[0],back_low[0],front_low[0]],tone*.68)
    m.face([front[-1],front_low[-1],back_low[-1],back[-1]],tone*.7)


def perimeter():
    m=Mesh()
    for layer,(count,ri,ro,low,high) in enumerate([
            (97,34.57,38.1,-.37,-.045),(85,34.87,38.03,-.84,-.39),
            (89,34.98,37.92,-1.53,-.86),(79,35.18,37.83,-2.31,-1.56),
            (61,35.5,37.77,-3.05,-2.35)]):
        extent=TAU/count
        for i in range(count):
            origin=(i+layer*.49)*extent
            ashlar(m,origin+.0007,origin+extent-.0007,ri,ro,low,high,i+layer,
                   .58+rng.random()*.18)
    # A short broken curb around the outside of the pillars emerges above the low mist.
    for section in range(12):
        start=TAU*(section+.33)/12
        for row in range(2):
            blocks=rng.randint(3,8)-row
            for k in range(blocks):
                a=start+(k+row*.47)*.033
                ashlar(m,a+.0004,a+.0323,37.36,38.11,-.05+row*.38,.32+row*.38,k,.51+rng.random()*.14)
    return m


def lantern():
    m=Mesh()
    profile(m,[(-.05,.35),(.08,.35),(.19,.26),(.26,.20),(.36,.17),(1.64,.105),
               (1.71,.16),(1.78,.14),(1.87,.22),(1.97,.32),(2.04,.34),(2.08,.32)],
            12,.60,7)
    # Burnished lip rolls around a shallow dish. The bronze gets hotter toward the coals.
    for i in range(12):
        a=TAU*i/12; b=TAU*(i+1)/12
        def at(angle,r,h):return (math.cos(angle)*r,h,math.sin(angle)*r)
        for ro,ho,ri,hi,glow in ((.32,2.08,.30,2.10,.21),(.30,2.10,.27,2.07,.29),
                                   (.27,2.07,.18,2.015,.38),(.18,2.015,.01,2.01,.44)):
            m.face([at(a,ro,ho),at(a,ri,hi),at(b,ri,hi),at(b,ro,ho)],.70,False,glow)
    char_rng=random.Random(71)
    for i in range(14):
        theta=i*2.401; r=.19*math.sqrt(i/13)
        center=(r*math.cos(theta),2.038,r*math.sin(theta))
        size=char_rng.uniform(.047,.073)
        n=char_rng.choice((5,6))
        rim=[add(center,(math.cos(TAU*j/n)*size,.012*char_rng.random(),math.sin(TAU*j/n)*size*.87)) for j in range(n)]
        hot=char_rng.uniform(.53,.91)
        tip=add(center,(.009,size*.58,-.001))
        for j in range(n):
            m.face([rim[j],tip,rim[(j+1)%n]],.22,False,hot*char_rng.uniform(.57,1.))
    # Stubby iron lugs are separate from the live flame.
    for i in range(4):
        angle=i*TAU/4+.35
        out=(math.cos(angle),0,math.sin(angle)); tan=(-math.sin(angle),0,math.cos(angle))
        def lug(h,r,t):return add(add(mul(out,r),mul(tan,t)),(0,h,0))
        low=[lug(2.055,.31,-.035),lug(2.055,.345,-.032),lug(2.055,.345,.032),lug(2.055,.31,.035)]
        top=[lug(2.136,.295,-.024),lug(2.148,.323,-.021),lug(2.148,.323,.021),lug(2.136,.295,.024)]
        for j in range(4):m.face([low[j],top[j],top[(j+1)%4],low[(j+1)%4]],.50,False,.19)
        m.face(top,.45,False,.22)
    return m


def ruin():
    m=Mesh()
    # A remnant of battered rampart, kept low enough to vanish into the outer cloud bank.
    for i in range(8):
        h=.9+rng.random()*1.6
        w=1.05+rng.random()*.4
        center=(i*2.04-7,-2.0,0)
        profile(m,[(-3.5,1.13*w),(-.62,1.14*w),(h-.25,.94*w),(h,1.0*w)],
                5,.44,seed=3+i,center=center,cap=True,broken=.37)
    return m


def write_meshes():
    binary=bytearray(); views=[]; acc=[]; meshes=[]; nodes=[]
    def accessor(rows,kind,dtype,count,bounds=None):
        while len(binary)%4: binary.append(0)
        start=len(binary); block=array(dtype,rows).tobytes();binary.extend(block)
        views.append({'buffer':0,'byteOffset':start,'byteLength':len(block)})
        d={'bufferView':len(views)-1,'componentType':5126 if dtype=='f' else 5125,'count':count,'type':kind}
        if bounds:d.update({'min':bounds[0],'max':bounds[1]})
        acc.append(d);return len(acc)-1
    def bake(m,name):
        flat=lambda rows:(v for p in rows for v in p)
        size=len(m.position)
        bounds=([min(s) for s in zip(*m.position)],[max(s) for s in zip(*m.position)])
        attrs={'POSITION':accessor(flat(m.position),'VEC3','f',size,bounds),
               'NORMAL':accessor(flat(m.normal),'VEC3','f',size),
               'TEXCOORD_0':accessor(flat(m.uv),'VEC2','f',size),
               'TEXCOORD_1':accessor(flat(m.ornament),'VEC2','f',size),
               'COLOR_0':accessor(flat(m.colors),'VEC3','f',size)}
        idx=accessor(m.index,'SCALAR','I',len(m.index))
        meshes.append({'name':name,'primitives':[{'attributes':attrs,'indices':idx}]})
        return len(meshes)-1
    def node(name,mesh,position=(0,0,0),yaw=0,scale=(1,1,1),lean=0):
        # Unit quaternion for yaw followed by a slight local lean.
        cy,sy=math.cos(yaw/2),math.sin(yaw/2)
        cv,sv=math.cos(lean/2),math.sin(lean/2)
        nodes.append({'name':name,'mesh':mesh,'translation':position,'scale':scale,
                      'rotation':[cy*sv,sy*cv,-sy*sv,cy*cv]})
    columns=[bake(column(i),'Seal shaft '+str(i+1)) for i in range(3)]
    stumps=[bake(column(i,True),'Fractured shaft '+str(i+1)) for i in range(2)]
    drum=bake(perimeter(),'Outer ashlar courses')
    fire=bake(lantern(),'Censer')
    remnant=bake(ruin(),'Fragmented curtain')
    node('Outer drum',drum)
    for i in range(19):
        a=TAU*(i+.18)/19
        r=35.94+rng.uniform(-.22,.24)
        w=rng.uniform(.97,1.06)
        h=rng.uniform(1.0,1.12)
        mesh=stumps[i%2] if i in (5,12) else columns[i%3]
        node('Carved pier '+str(i+1),mesh,(r*math.cos(a),-.12,r*math.sin(a)),a+.08*rng.random(),
             (w,h,w),rng.uniform(-.013,.013))
        # The sparse shorter posts are on the outermost paving.
        if i%5!=3:
            la=a+TAU/38
            node('Votive post '+str(i+1),fire,(34.01*math.cos(la),-.05,34.01*math.sin(la)),la)
    for i in range(7):
        a=TAU*(i+.51)/7
        r=rng.uniform(75,110)
        node('Distant masonry '+str(i+1),remnant,(r*math.cos(a),rng.uniform(-1.8,-.2),r*math.sin(a)),1.57-a,
             (rng.uniform(.8,1.6),rng.uniform(.6,1.1),1.0))
    doc={'asset':{'version':'2.0','generator':'The Hollow Tempest | original ruined colonnade'},
         'scene':0,'scenes':[{'nodes':list(range(len(nodes)))}],'nodes':nodes,'meshes':meshes,
         'buffers':[{'byteLength':len(binary)}],'bufferViews':views,'accessors':acc}
    js=json.dumps(doc,separators=(',',':')).encode(); js+=b' '*(-len(js)%4)
    binary.extend(b'\0'*(-len(binary)%4))
    with (HERE/'storm_piers.glb').open('wb') as out:
        out.write(struct.pack('<4sII',b'glTF',2,28+len(js)+len(binary))+struct.pack('<I4s',len(js),b'JSON')+js+
                  struct.pack('<I4s',len(binary),b'BIN\0')+binary)
    print(len(meshes),'shared meshes,',len(nodes),'instances,',len(binary),'bytes')


if __name__=='__main__':
    if "--mesh-only" not in sys.argv:
        carved_panel()
    write_meshes()
