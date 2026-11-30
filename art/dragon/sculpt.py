"""Build the original Ash Wyrm game mesh. Run with Python 3 alongside the GLB."""
from array import array
from collections import defaultdict
import json
import math
from pathlib import Path
import random
import struct

TAU = math.tau
rng = random.Random(32)


def add(a, b): return tuple(x + y for x, y in zip(a, b))
def sub(a, b): return tuple(x - y for x, y in zip(a, b))
def mul(a, k): return tuple(v * k for v in a)
def dot(a, b): return sum(x * y for x, y in zip(a, b))
def mix(a, b, t): return add(mul(a, 1-t), mul(b, t))
def unit(a): return mul(a, 1/max(1e-8, math.sqrt(dot(a, a))))
def cross(a, b): return (a[1]*b[2]-a[2]*b[1], a[2]*b[0]-a[0]*b[2], a[0]*b[1]-a[1]*b[0])


# Colors below are sRGB. glTF vertex colors are linear.
def color(code):
    v = [int(code[i:i+2], 16) / 255 for i in (0, 2, 4)]
    return tuple(((c+0.055)/1.055)**2.4 if c > 0.04045 else c/12.92 for c in v)


hide = color('61594e')
throat = color('807369')
ridge = color('71665a')
plate = color('827b69')
horn = color('998568')
keratin = color('514336')
belly = color('84735f')
leather = color('aa6855')
sinew = color('794d41')
mouth = color('4c1e24')
ivory = color('b5a284')
void = color('24201d')
ember = color('ffc576')
rust = color('a65b3b')


class Surface:
    def __init__(self):
        self.vertices = []
        self.colors = []
        self.indices = []
        self.normals = []

    def vertex(self, p, col):
        self.vertices.append(p)
        self.colors.append(col)
        self.normals.append((0., 0., 0.))
        return len(self.vertices)-1

    def tri(self, a, b, c):
        n = cross(sub(self.vertices[b], self.vertices[a]), sub(self.vertices[c], self.vertices[a]))
        for i in (a, b, c):
            self.normals[i] = add(self.normals[i], n)
        self.indices.extend((a, b, c))


class Part:
    def __init__(self, name, center=(0, 0, 0), parent=None):
        self.name, self.center, self.parent = name, center, parent
        self.surfaces = defaultdict(Surface)
        self.children = []
        if parent: parent.children.append(self)
        parts.append(self)


parts = []
root = Part('WyrmRig')
body = Part('Chest', (0, 3.0, 0.3), root)


def tube(part, points, widths, heights=None, col=hide, segments=12, ridges=0.04, material='scale', ref=(1,0,0)):
    """A tapered continuous sweep. Width and height are perpendicular to its axis."""
    heights = heights if heights is not None else widths
    surf = part.surfaces[material]
    rings = []
    for j, p in enumerate(points):
        tangent = unit(sub(points[min(j+1, len(points)-1)], points[max(0,j-1)]))
        basis_x = unit(sub(ref, mul(tangent, dot(ref,tangent))))
        if dot(basis_x, basis_x)<.5:
            basis_x = unit(cross(tangent,(0,1,0)))
        basis_y = unit(cross(tangent, basis_x))
        ring = []
        for k in range(segments):
            angle = TAU*k/segments
            x, y = math.cos(angle), math.sin(angle)
            relief = 1 + ridges*(math.sin(angle*5+j*.55)*.45+math.cos(angle*3-j*.8)*.55)
            v = add(p, mul(add(mul(basis_x,x*widths[j]),mul(basis_y,y*heights[j])),relief))
            local_color = col(j, k, x, y) if callable(col) else col
            noise = 1+0.07*math.sin(k*13.5+j*32.25)
            ring.append(surf.vertex(v, mul(local_color, noise)))
        rings.append(ring)
    for a,b in zip(rings,rings[1:]):
        for k in range(segments):
            n = (k+1)%segments
            surf.tri(a[k],a[n],b[n])
            surf.tri(a[k],b[n],b[k])
    for ring, reverse, p in ((rings[0],True,points[0]),(rings[-1],False,points[-1])):
        idx = surf.vertex(p, surf.colors[ring[0]])
        for k in range(segments):
            n = (k+1)%segments
            surf.tri(idx,ring[n],ring[k]) if reverse else surf.tri(idx,ring[k],ring[n])


def thorn(part, base, middle, tip, scale, shade=horn, segments=9):
    tube(part, [base,mix(base,middle,.47),middle,mix(middle,tip,.42),tip],
         [scale,scale*.86,scale*.56,scale*.30,.009], col=lambda j,*_: mul(shade,.67+j*.12),
         segments=segments, ridges=.1)


def scute(part, pos, direction, broad, normal, length, width, height, shade=plate):
    """An overlapping keeled shield with a broken angular edge."""
    axis, x, y = unit(direction), unit(broad), unit(normal)
    surface = part.surfaces['scale']
    loc = lambda u,v,h: add(pos,add(mul(axis,u*length),add(mul(x,v*width),mul(y,h*height))))
    pattern = [(-.45,-.50,.03),(-.26,-1,.15),(.17,-.87,.13),(.72,0,.37),
               (.18,.83,.11),(-.29,1,.12),(-.46,.5,.03)]
    center = surface.vertex(loc(-.06,0,1), mul(shade,1.08))
    rim = [surface.vertex(loc(u,v,h),mul(shade,.80+.12*rng.random())) for u,v,h in pattern]
    if dot(cross(sub(surface.vertices[rim[0]],surface.vertices[center]),sub(surface.vertices[rim[1]],surface.vertices[center])),y)<0:
        rim.reverse()
    for i in range(len(rim)):
        surface.tri(center,rim[i],rim[(i+1)%len(rim)])


# Broad uninterrupted torso and flanks. The back carries large interleaved shields.
profiles = [(-3.25,3.45,.60,.60),(-2.86,3.48,1.43,1.40),(-2.15,3.59,2.01,1.95),
            (-1.25,3.70,2.34,2.17),(-.22,3.79,2.46,2.18),(1.0,3.76,2.25,1.92),
            (2.15,3.54,2.06,1.72),(3.35,3.29,1.90,1.55),(4.32,3.1,1.42,1.22),(5.04,3.0,.91,.86)]
tube(body,[(0,y,z) for z,y,_,_ in profiles],[x for _,_,x,_ in profiles],[v for *_,v in profiles],
     col=lambda j,k,x,y:mix(hide,belly,max(0,-y)*.57),segments=36,ridges=.05)
for j in range(1,len(profiles)-1):
    z, center, rx, ry = profiles[j]
    for i in range(-8,9):
        ang = i*.188 + .055*(j%2)
        nx, ny = math.sin(ang), math.cos(ang)
        n = (nx,ny,0)
        p = (nx*rx*.98,center+ny*ry*.98,z+.17*rng.uniform(-1,1))
        scute(body,p,(0,-.04,1),(ny,-nx,0),n,1.12+.13*rng.random(),.30+.1*ny,.17+.1*ny,
              mix(ridge,plate,rng.random()*.72))
    top = (0,center+ry*.97,z)
    thorn(body,top,(.03,top[1]+.73,z+.16),(rng.uniform(-.12,.12),top[1]+1.23-j*.035,z+.55),.4*(1-j*.021),ridge)
    for sign in (-1,1):
        p=(rx*.90*sign,center+ry*.35,z)
        thorn(body,p,add(p,(sign*.42,.28,.45)),add(p,(sign*.7,.4,1)),.27,ridge)


# Imbricated breast armor follows the contour as the body swells away from the necks.
for side in (-1,1):
    for j in range(1,6):
        u=j/6
        for k in range(5):
            a=(-.28+k*.22)
            nz=math.sqrt(max(.055,1-u*u-a*a))
            n=unit((side*u,a,-nz))
            p=(2.16*n[0],3.6+1.98*n[1],-1.35+1.87*n[2])
            broad=unit((abs(n[2]),0,n[0]))
            scute(body,p,(side*.11,-1,.20),broad,n,.76,.29,.16,mix(ridge,plate,.39+rng.random()*.48))
    for j in range(9):
        z=-1.9+j*.52
        p=(side*(2.03+.18*math.sin(j*.54)),3.75+.31*math.cos(j*.51),z)
        scute(body,p,(side*.05,-.72,.68),(0,.68,.72),(side,0,0),.94,.27,.23,plate)


def skull(part, jaw, c, sign):
    x,y,z=c
    def loc(dx,dy,dz):
        # A long wedge of skull projects past a dense, crested occiput.
        return (x+dx*(1+.16*max(-dz,0)), y+dy-.13*max(-dz-.83,0), z+dz*1.22)
    skull_profile=[(-1.70,-.18,.10,.09),(-1.56,-.15,.29,.19),(-1.25,-.10,.42,.22),
                   (-.77,.01,.40,.28),(-.44,.08,.52,.38),(-.07,.16,.64,.47),
                   (.23,.19,.59,.49),(.54,.17,.39,.37),(.65,.14,.17,.18)]
    tube(part,[loc(0,dy,dz) for dz,dy,_,_ in skull_profile],[w for _,_,w,_ in skull_profile],
         [h for *_,h in skull_profile], col=lambda j,k,a,b:mix(ridge,plate,max(0,b)*.7),segments=20)
    jaw_profile=[(-1.61,-.37,.14,.07),(-1.37,-.39,.28,.11),(-.84,-.37,.34,.15),
                 (-.41,-.29,.41,.14),(-.09,-.23,.42,.18),(.17,-.18,.29,.16)]
    tube(jaw,[loc(0,dy,dz) for dz,dy,_,_ in jaw_profile],[w for _,_,w,_ in jaw_profile],
         [h for *_,h in jaw_profile],col=throat,segments=14)
    tube(jaw,[loc(0,-.285,-1.43),loc(0,-.25,-.97),loc(0,-.17,-.42),loc(0,-.14,-.12)],
         [.13,.25,.31,.16],[.035,.045,.045,.03],col=mouth,segments=10)
    for s in (-1,1):
        # Raised brow ridges over recessed glowing eyes and the paired nostrils.
        tube(part,[loc(s*.39,.20,-.73),loc(s*.52,.34,-.52),loc(s*.57,.36,-.27),loc(s*.54,.38,.05)],
             [.07,.16,.18,.13],col=plate,segments=9)
        for shade,size,dx in [(void,1,.0),(ember,.57,.024)]:
            tube(part,[loc(s*(.453+dx),.17,-.72),loc(s*(.505+dx),.18,-.54),loc(s*(.538+dx),.21,-.40)],
                 [.023,.085*size,.018],[.012,.066*size,.009],col=shade,segments=10,
                 material='eye' if shade==ember else 'scale')
        tube(part,[loc(s*.22,-.072,-1.57),loc(s*.244,-.058,-1.48),loc(s*.26,-.05,-1.4)],
             [.02,.053,.016],col=void,segments=8)
        # Forward face tapers, but the temporal horns sweep far behind the skull.
        tube(part,[loc(s*.37,.48,.20),loc(s*.60,.73,.42),loc(s*.79,1.01,.66),
                   loc(s*.96,1.20,1.03),loc(s*1.08,1.32,1.38),loc(s*1.03,1.52,1.64)],
             [.245,.228,.176,.125,.073,.007],col=lambda j,*_:mix(keratin,horn,j*.16),segments=12,ridges=.12)
        for k in range(3):
            p=loc(s*(.44+.04*k),.18-k*.20,.04+k*.035)
            thorn(part,p,add(p,(s*(.35+.08*k),.16-k*.09,.38)),
                  add(p,(s*(.64+.10*k),.15-k*.18,.9-k*.10)),.16+.02*k,plate)
        thorn(jaw,loc(s*.25,-.39,-.3),loc(s*.33,-.60,-.22),loc(s*.35,-.77,-.10),.11,horn)
        for k in range(7):
            dz=-1.44+k*.145
            dx=.25+.12*k/6
            p=loc(s*dx,-.254+.018*k,dz)
            thorn(part,p,add(p,(s*.015,-.085,.012)),add(p,(-s*.035,-(.21 if k in (1,5) else .13),.038)),.046,ivory,6)
        for k in range(3):
            p=loc(s*(.28+k*.03),-.30,-1.17+k*.24)
            thorn(jaw,p,add(p,(0,.055,-.02)),add(p,(-s*.023,.105,-.03)),.033,ivory,6)
    # Overlapping nasal shields, cheek plates and heavy cheek-to-jaw tendons.
    for k in range(6):
        t=k/5
        pos=loc(0,.03+.56*t,-1.51+1.66*t)
        scute(part,pos,(0,.25,1),(1,0,0),(0,1,0),.44,.17+.13*t,.053+.055*t,plate)
    for s in (-1,1):
        for k in range(4):
            pos=loc(s*(.27+.082*k),-.07+.008*k,-1.29+.36*k)
            scute(part,pos,(0,.13,.99),(0,.97,-.12),(s,0,0),.43,.1+.032*k,.048,plate)
        tube(part,[loc(s*.32,-.15,-1.29),loc(s*.38,-.11,-.83),
                   loc(s*.44,-.08,-.46),loc(s*.56,.019,-.03),loc(s*.47,.12,.31)],
             [.04,.045,.066,.084,.07],col=ridge,segments=7)
        for k in range(3):
            p=loc(s*(.27+.045*k),-.37,-.58+.17*k)
            thorn(jaw,p,add(p,(s*.12,-.21,.08)),add(p,(s*.18,-.41-.09*k,.22)),.07+.012*k,keratin,8)
        # A few mineral seams in the temple catch the eye in dark lighting.
        tube(part,[loc(s*.50,.38,-.18),loc(s*.58,.41,-.02),loc(s*.54,.47,.20)],
             [.016,.025,.013],col=rust,segments=6)
    # Hooked premaxilla and fractured nasal crest break the nose outline in profile.
    thorn(part,loc(0,-.16,-1.57),loc(0,-.19,-1.78),loc(0,-.31,-1.83),.17,keratin)
    for flank in (-1,1):
        # Cheek ruff forms a jagged transition into the neck, rather than a ball under the horns.
        for j in range(5):
            dy=.30-j*.12
            dz=.22+j*.025
            p=loc(flank*.43,dy,dz)
            tip=loc(flank*(.69+.09*math.sin(j*1.4)),dy-.20-.08*j,dz+.77+.10*j)
            thorn(part,p,loc(flank*.66,dy-.03,dz+.32),tip,.13+.017*j,keratin,8)
        # Swept superciliary ridges make the sockets overhang in the frontal view.
        brow=[loc(flank*.31,.12,-.97),loc(flank*.40,.25,-.69),
              loc(flank*.50,.37,-.46),loc(flank*.59,.42,-.19),loc(flank*.59,.48,.09)]
        tube(part,brow,[.068,.12,.135,.143,.13],col=mix(plate,keratin,.32),segments=8)
        for j in range(4):
            p=brow[j+1]
            thorn(part,p,add(p,(flank*.10,.13,.12)),add(p,(flank*.14,.21+.06*j,.28)),.09+.01*j,ridge,7)
        # Small crown blades silhouette behind the broken, much taller temporal horns.
        p=loc(flank*.25,.49,.39)
        thorn(part,p,loc(flank*.45,.88,.87),loc(flank*.54,1.09,1.29),.19,keratin)
        if flank == sign:
            p=loc(flank*.40,.59,.48)
            thorn(part,p,loc(flank*.56,1.00,.86),loc(flank*.68,1.10,1.38),.14,horn)
    for k in range(4):
        p=loc(0,.22+.09*k,-.81+k*.32)
        thorn(part,p,add(p,(0,.22,.07)),add(p,(0,.32+k*.065,.25)),.11+k*.035,plate)


def neck(sign):
    # Each pair of adjoining segments overlaps at the pivot, allowing independent posing.
    high = sign>0
    coords = [(sign*.79,4.19,-2.13),(sign*1.20,4.75,-2.65),(sign*1.72,5.15,-2.99),
              (sign*2.08,5.77 if high else 5.30,-3.17),(sign*2.22,6.51 if high else 5.48,-3.34),
              (sign*2.19,7.18 if high else 5.71,-3.67),(sign*2.12,7.57 if high else 5.86,-4.06)]
    if not high:
        coords=[(a*(1.0+i*.045),b-.10*i,c-i*.22) for i,(a,b,c) in enumerate(coords)]
    r=[1.10,.98,.88,.74,.63,.54,.49]
    suffix = 'R' if high else 'L'
    first=Part('NeckBase'+suffix,coords[0],body)
    second=Part('NeckArch'+suffix,coords[3],first)
    for part, beg, end in ((first,0,3),(second,3,6)):
        pts=coords[beg:end+1]
        rr=r[beg:end+1]
        # Insert intermediate annular folds along the neck.
        p2,sz=[],[]
        for i in range(len(pts)-1):
            for t,amp in ((0,1),(.38,1.045),(.55,1.035),(.72,.98)):
                p2.append(mix(pts[i],pts[i+1],t))
                sz.append((rr[i]*(1-t)+rr[i+1]*t)*amp)
        p2.append(pts[-1]);sz.append(rr[-1]*1.02)
        tube(part,p2,sz,[v*.93 for v in sz],col=ridge,segments=18)
        for j in range(1,len(p2),3):
            point=p2[j]; rad=sz[j]
            tang=unit(sub(p2[min(j+1,len(p2)-1)],p2[j-1]))
            side=unit(sub((1,0,0),mul(tang,tang[0])))
            back=unit(cross(tang,side))
            for fac in (-1,0,1):
                n=unit(add(mul(side,fac*.75),back))
                p=add(point,mul(n,rad*.86))
                thorn(part,p,add(p,add(mul(n,rad*.44),mul(tang,-rad*.13))),
                      add(p,add(mul(n,rad*.63),mul(tang,-rad*.49))),rad*.19,plate,8)
            # The lighter transverse throat plates are exposed from the melee camera.
            front=mul(back,-1)
            for q in (-1,0,1):
                n=unit(add(front,mul(side,q*.44)))
                pos=add(point,mul(n,rad*.91))
                scute(part,pos,mul(tang,-1),side,n,rad*.70,rad*.33,rad*.125,
                      mix(throat,belly,.23+.18*rng.random()))
            for s in (-1,1):
                n=mul(side,s)
                scute(part,add(point,mul(n,rad*.94)),mul(tang,-1),back,n,rad*.88,rad*.36,rad*.15,plate)
    c=coords[-1]
    head=Part('Skull'+suffix,c,second)
    jaw=Part('Jaw'+suffix,add(c,(0,-.19,.19)),head)
    skull(head,jaw,c,sign)


for s in (-1,1): neck(s)


def limb(s,front):
    if front:
        points=[(s*1.65,4.0,-1.6),(s*2.38,3.49,-1.69),(s*3.02,2.67,-1.23),
                (s*3.02,2.08,-1.84),(s*3.29,1.19,-2.48),(s*3.60,.51,-3.19)]
        widths=[1.09,1.02,.87,.61,.46,.38]
    else:
        points=[(s*1.33,3.50,2.72),(s*2.08,2.97,2.22),(s*2.39,2.28,1.98),
                (s*2.6,1.72,2.78),(s*2.74,1.05,3.65),(s*2.92,.39,3.19)]
        widths=[1.02,1.01,.83,.64,.43,.30]
    part=Part(('Arm' if front else 'Haunch')+('R' if s>0 else 'L'),points[0],body)
    tube(part,points,widths,[w*.88 for w in widths],col=hide,segments=16,ridges=.09)
    # Fitted rows of joint armor follow the actual surface of the flexed limb.
    # Each outer plate projects past the contour. The underside stays supple.
    axes=[]
    for j,point in enumerate(points):
        along=unit(sub(points[min(j+1,len(points)-1)],points[max(j-1,0)]))
        across=unit(sub((1,0,0),mul(along,along[0])))
        axes.append((along,across,unit(cross(along,across))))
    for j in range(5):
        for row in range(3):
            t=(row+.18)/3
            center=mix(points[j],points[j+1],t)
            r=widths[j]*(1-t)+widths[j+1]*t
            along,u,v=(unit(mix(axes[j][k],axes[j+1][k],t)) for k in range(3))
            for arc in range(9):
                theta=TAU*(arc+(row%2)*.48)/9+.11*math.sin(j*1.7)*s
                normal=unit(add(mul(u,math.cos(theta)),mul(v,math.sin(theta))))
                if normal[2]>.70 and normal[0]*s<.3: continue
                tangent=unit(cross(normal,along))
                p=add(center,add(mul(u,r*.96*math.cos(theta)),mul(v,r*.85*math.sin(theta))))
                prominence=.7+.3*max(normal[0]*s,-normal[2])
                direction=unit(add(along,mul(tangent,.18*math.sin(arc*.95+j))))
                variation=rng.uniform(.82,1.18)
                scute(part,p,direction,tangent,normal,r*(.72+prominence*.20),
                      r*.33*variation,r*.27*prominence*variation,
                      mix(hide,ridge,.42+.55*rng.random()))
                if arc%3==0 and j in (0,1,2) and row==1:
                    thorn(part,p,add(p,add(mul(normal,.29*r),mul(along,-.08))),
                          add(p,add(mul(normal,.51*r),mul(along,-.28))),.125*r,keratin,7)
    # The ulna splits away from the tapered extensor tendons at the outer elbow.
    if front:
        for q in (-1,0,1):
            tendon=[]
            for j in range(2,6):
                along,u,v=axes[j]
                n=unit((s*(.34+q*.40),.1,-.92))
                radial=unit(sub(n,mul(along,dot(along,n))))
                tendon.append(add(points[j],mul(radial,widths[j]*.89)))
            tube(part,tendon,[.17,.15,.10,.048],col=mix(ridge,throat,.3),segments=7)
        for j in range(3):
            p=add(points[1],(s*(.55+.11*j),.39-j*.25,-.32+j*.26))
            thorn(part,p,add(p,(s*.37,.28,.39)),add(p,(s*(.49+.10*j),.28+.10*j,.94)),.24-j*.027,keratin,8)
    elbow=points[2]
    thorn(part,elbow,add(elbow,(s*.26,.32,.66)),add(elbow,(s*.48,.61,1.1)),.27,plate)
    foot=points[-1]
    foot_center=add(foot,(s*.04,-.21,-.37))
    tube(part,[add(foot_center,(0,0,-.68)),add(foot_center,(0,0,-.37)),foot_center,foot],
         [.22,.50,.46,.27],[.12,.20,.22,.25],col=throat,segments=12)
    for d in (-1,0,1,2):
        spread=(d-.5)*.33
        base=add(foot_center,(spread*.72,0,-.34))
        knuckle=add(base,(spread*.28,-.02,-.38+abs(spread)*.10))
        nail=add(base,(spread*.76,-.10,-.78+abs(spread)*.3))
        tube(part,[base,knuckle,mix(knuckle,nail,.58),nail],[.145,.165,.135,.085],col=hide,segments=9)
        thorn(part,nail,add(nail,(spread*.17,.025,-.22)),add(nail,(spread*.35,-.06,-.48+abs(spread)*.2)),.118,horn,8)
    if s>0 and front: Part('StrikeTip',add(foot_center,(0,0,-1.15)),part)


for s in (-1,1):
    limb(s,True)
    limb(s,False)


tail_pts=[(0,3.05,4.32),(.16,2.78,5.38),(.53,2.18,6.56),(1.04,1.41,7.51),
          (1.83,.89,8.30),(2.92,.69,8.85),(4.22,.80,9.03),(5.47,1.02,8.83),
          (6.62,1.27,8.31),(7.67,1.64,7.90),(8.46,1.94,7.93),(9.12,2.28,8.30)]
tail_rad=[1.02,.92,.82,.72,.59,.49,.42,.34,.26,.19,.12,.01]
for lo,hi,name in ((0,5,'TailBase'),(5,len(tail_pts)-1,'TailTip')):
    tail=Part(name,tail_pts[lo],body if lo==0 else tail)
    tube(tail,tail_pts[lo:hi+1],tail_rad[lo:hi+1],col=ridge,segments=15)
    for j in range(lo+1,hi+1):
        r=tail_rad[j]
        p=add(tail_pts[j],(0,r*.90,0))
        thorn(tail,p,add(p,(.13,r*.57,.13)),add(p,(.25,r*.98,.37)),r*.31,plate,8)


def bezier(a,b,c,t): return mix(mix(a,b,t),mix(b,c,t),t)


def wing(s):
    def mirror(v):
        x,y,z=v
        # The older wing is partly furled. The outer sail trails behind the carpus
        # while the membrane attachment along the flanks stays in place.
        span=max(0,(x-1.43)/13.7)
        fold=(.28 if s>0 else .12)*span
        return (s*(x-(x-1.43)*fold), y-(1.42 if s>0 else .56)*span,
                z+(5.2 if s>0 else 2.35)*span**1.18)
    start, elbow, wrist=[mirror(v) for v in [(1.43,4.83,-.28),(4.70,5.58,1.83),(6.44,10.10,1.43)]]
    part=Part('Wing'+('R' if s>0 else 'L'),start,body)
    tube(part,[start,mix(start,elbow,.51),elbow,mix(elbow,wrist,.45),mix(elbow,wrist,.78),wrist],
         [.68,.65,.56,.41,.28,.26],col=ridge,segments=14)
    thorn(part,wrist,add(wrist,(s*.22,.69,-.19)),add(wrist,(s*.45,1.04,-.62)),.25,horn)
    for j in range(15):
        t=j/14
        p=mix(start,elbow,t/.47) if t<.47 else mix(elbow,wrist,(t-.47)/.53)
        n=unit((s*.47,.40,-.79))
        rad=(.69*(1-t)+.27*t)
        for k in (-1,0,1):
            normal=unit(add(n,(s*k*.48,k*.10,0)))
            base=add(p,mul(normal,rad*.91))
            scute(part,base,unit((s*.49,.75,.39)),unit((s*.71,-.51,.45)),normal,
                  rad*1.14,rad*.40,rad*.30, mix(hide,plate,.30+.15*rng.random()))
        if j%3==1:
            base=add(p,(0, .24,-.30))
            thorn(part,base,add(base,(-s*.15,.34,.11)),add(base,(-s*.27,.64,.18)),.16,ridge,7)

    # The complete sail fans out of the carpal joint. Each finger has a distinct profile.
    ends=[mirror(v) for v in [(15.13,6.21,3.8),(13.84,4.78,5.98),(11.37,3.73,7.70),(8.64,3.10,8.81),
                              (5.71,2.75,8.61),(3.13,2.79,7.41),(1.43,3.31,4.02)]]
    mids=[mirror(v) for v in [(11.65,9.51,1.05),(11.23,8.48,3.74),(10.04,7.37,4.52),(8.64,6.68,5.13),
                              (7.05,6.05,5.04),(4.73,5.73,4.51),(3.52,5.94,2.72)]]
    def ray(i,t): return bezier(wrist,mids[i],ends[i],t)
    for i in range(len(ends)):
        pts=[ray(i,j/8) for j in range(9)]
        tube(part,pts,[.17*(1-j/8)+.015 for j in range(9)],col=mix(ridge,keratin,.35),segments=8)
    surf=part.surfaces['sail']
    for bay in range(len(ends)-1):
        steps, ribs=25,20
        ring=[]
        for j in range(steps+1):
            v=.015+.985*j/steps
            row=[]
            for k in range(ribs+1):
                u=k/ribs
                sag=(math.sin(math.pi*u)**.62)
                # Scallops, old rents and fine trailing fray disturb the wing outline.
                serration=abs(math.sin(k*1.73+bay*2.27))**5
                notch=.105*sag+.050*serration*sag
                if bay in (0,2,4) and abs(k-8-bay)<2: notch+=.09*(1-abs(k-8-bay)/2)
                t=v*(1-notch*(v**2))
                p=mix(ray(bay,t),ray(bay+1,t),u)
                p=add(p,(0,-.23*sag*math.sin(math.pi*t),.37*sag*math.sin(math.pi*t)))
                veins=(abs(math.sin(u*math.pi*8+.42*math.sin(v*4)))**8)
                shade=.73+.34*sag+.12*math.sin(v*18+u*3)+.13*veins+.07*math.cos(j*1.32+k*.94)
                row.append(surf.vertex(p,mul(leather,shade)))
            ring.append(row)
        for j in range(steps):
            for k in range(ribs):
                # Slit-shaped holes in selected bays near the trailing edge.
                hole=(bay in (1,3,4) and (j-20.2)**2/8.0+(k-(5.4+bay*.8))**2/1.65 < 1.0)
                if hole: continue
                a,b,c,d=ring[j][k],ring[j][k+1],ring[j+1][k+1],ring[j+1][k]
                if s>0: surf.tri(a,b,c);surf.tri(a,c,d)
                else: surf.tri(a,d,c);surf.tri(a,c,b)
    # Leading-edge muscle connects the shoulder to the sail.
    surf=part.surfaces['sail']
    path=[start,mix(start,elbow,.46),elbow,mix(elbow,wrist,.45),wrist]
    rim=[mirror(v) for v in [(1.43,3.31,4.02),(2.35,4.75,3.61),(3.46,6.41,3.12),(4.82,8.05,2.36),(6.44,10.10,1.43)]]
    for i in range(4):
        quad=[surf.vertex(v,mul(leather,.72)) for v in [path[i],path[i+1],rim[i+1],rim[i]]]
        surf.tri(quad[0],quad[1],quad[2]);surf.tri(quad[0],quad[2],quad[3])


for sign in (-1,1): wing(sign)


def write_glb(destination):
    binary=bytearray()
    views,accessors,meshes,nodes=[],[],[],[]
    mats=[
        {'name':'Scale','pbrMetallicRoughness':{'metallicFactor':.16,'roughnessFactor':.76},'doubleSided':True},
        {'name':'Sail','pbrMetallicRoughness':{'metallicFactor':.04,'roughnessFactor':.85},'doubleSided':True},
        {'name':'Eye','pbrMetallicRoughness':{'metallicFactor':0,'roughnessFactor':.31},'emissiveFactor':[1.,.33,.055]}
    ]
    def accessor(values,kind,dtype,length,bounds=None):
        while len(binary)%4: binary.append(0)
        start=len(binary)
        block=array(dtype,values).tobytes()
        binary.extend(block)
        views.append({'buffer':0,'byteOffset':start,'byteLength':len(block)})
        desc={'bufferView':len(views)-1,'componentType':5126 if dtype=='f' else 5125,'count':length,'type':kind}
        if bounds:desc.update({'min':bounds[0],'max':bounds[1]})
        accessors.append(desc)
        return len(accessors)-1

    for item in parts:
        node={'name':item.name,'translation':sub(item.center,item.parent.center) if item.parent else item.center}
        if item.children: node['children']=[parts.index(child) for child in item.children]
        primitives=[]
        for name,surf in item.surfaces.items():
            coords=[sub(p,item.center) for p in surf.vertices]
            bounds=([min(row) for row in zip(*coords)],[max(row) for row in zip(*coords)])
            flat=lambda rows:(n for row in rows for n in row)
            attr={'POSITION':accessor(flat(coords),'VEC3','f',len(coords),bounds),
                  'NORMAL':accessor(flat(unit(n) for n in surf.normals),'VEC3','f',len(coords)),
                  'COLOR_0':accessor(flat(surf.colors),'VEC3','f',len(coords))}
            indices=accessor(surf.indices,'SCALAR','I',len(surf.indices))
            primitives.append({'attributes':attr,'indices':indices,'material':{'scale':0,'sail':1,'eye':2}[name]})
        if primitives:
            node['mesh']=len(meshes)
            meshes.append({'name':item.name+'Surface','primitives':primitives})
        nodes.append(node)
    gltf={'asset':{'version':'2.0','generator':'Ash Wyrm original procedural sculpt'},
          'scene':0,'scenes':[{'name':'AshWyrm','nodes':[0]}],'nodes':nodes,'meshes':meshes,'materials':mats,
          'buffers':[{'byteLength':len(binary)}],'bufferViews':views,'accessors':accessors}
    payload=json.dumps(gltf,separators=(',',':')).encode()
    payload+=b' '*(-len(payload)%4)
    binary.extend(b'\0'*(-len(binary)%4))
    header=struct.pack('<4sII',b'glTF',2,28+len(payload)+len(binary))
    with destination.open('wb') as file:
        file.write(header+struct.pack('<I4s',len(payload),b'JSON')+payload+
                   struct.pack('<I4s',len(binary),b'BIN\0')+binary)
    print(destination.name, sum(len(surf.indices)//3 for p in parts for surf in p.surfaces.values()), 'triangles')


if __name__=='__main__':
    write_glb(Path(__file__).with_name('ash_wyrm.glb'))
