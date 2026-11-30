import math, struct, zlib, json, random, os, sys
from array import array
from collections import defaultdict
from math import sin, cos, pi
from pathlib import Path

out=Path(sys.argv[1]); rng=random.Random(14507)
def add(a,b):return tuple(x+y for x,y in zip(a,b))
def sub(a,b):return tuple(x-y for x,y in zip(a,b))
def mul(a,k):return tuple(x*k for x in a)
def cross(a,b):return(a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0])
def unit(a):return mul(a,1/max(1e-9,sum(x*x for x in a)**.5))
def mix(a,b,t):return add(mul(a,1-t),mul(b,t))
def clamp(x):return max(0,min(1,x))
g={'asset':{'version':'2.0','generator':'Original Ash Warden character mesh'},'scene':0,'scenes':[{'nodes':[0]}],'nodes':[],'meshes':[],'materials':[],'textures':[],'samplers':[{'magFilter':9729,'minFilter':9987,'wrapS':10497,'wrapT':10497}],'images':[],'accessors':[],'bufferViews':[]}
blob=bytearray()
def chunk(data,target=None):
 while len(blob)%4:blob.append(0)
 v={'buffer':0,'byteOffset':len(blob),'byteLength':len(data)}
 if target:v['target']=target
 blob.extend(data);g['bufferViews'].append(v);return len(g['bufferViews'])-1
def acc(v,n,kind='f',target=34962):
 flat=array(kind,(x for row in v for x in row)) if n>1 else array(kind,v)
 d={'bufferView':chunk(flat.tobytes(),target),'componentType':{'f':5126,'I':5125}[kind],'count':len(v),'type':{1:'SCALAR',2:'VEC2',3:'VEC3',4:'VEC4'}[n]}
 if n==3:d.update(min=[min(x[i] for x in v) for i in range(3)],max=[max(x[i] for x in v) for i in range(3)])
 g['accessors'].append(d);return len(g['accessors'])-1
def png(n,pixels):
 def ch(t,d):return struct.pack('>I',len(d))+t+d+struct.pack('>I',zlib.crc32(t+d)&0xffffffff)
 raw=b''.join(b'\0'+pixels[y*n*3:(y+1)*n*3] for y in range(n))
 return b'\x89PNG\r\n\x1a\n'+ch(b'IHDR',struct.pack('>IIBBBBB',n,n,8,2,0,0,0))+ch(b'IDAT',zlib.compress(raw))+ch(b'IEND',b'')
def textile_texture(mode):
 n=192;data=bytearray();rnd=random.Random(604)
 for y in range(n):
  for x in range(n):
   coarse=sin(2*pi*x/n*3+sin(2*pi*y/n*4))*sin(2*pi*y/n*2)*.05
   if mode=='wool': micro=(.13 if (x%4==0 and (y//4)%2==0) or (y%4==0 and (x//4)%2==1) else -.035)+rnd.uniform(-.09,.09)
   elif mode=='iron': micro=(max(0,sin(x*2*pi/n*22+sin(2*pi*y/n*2)*.6))**20)*.12+rnd.uniform(-.04,.04)
   else: micro=rnd.uniform(-.11,.11)+sin(2*pi*x/n*29+sin(y*2*pi/n*3))*0.05
   c=int(255*clamp(.85+coarse+micro));data+=bytes((c,c,c))
 idx=len(g['images']);g['images'].append({'bufferView':chunk(png(n,data)),'mimeType':'image/png','name':mode})
 g['textures'].append({'sampler':0,'source':idx});return idx
wool=textile_texture('wool');iron=textile_texture('iron');leather=textile_texture('hide')
def lin(c):
 s=c/255.;return s/12.92 if s<=.04045 else ((s+.055)/1.055)**2.4
def rgb(c):return [lin(int(c[i:i+2],16)) for i in (0,2,4)]
def mat(name,col,rough,metal=0,tx=None):
 p={'baseColorFactor':rgb(col)+[1],'roughnessFactor':rough,'metallicFactor':metal}
 if tx is not None:p['baseColorTexture']={'index':tx}
 g['materials'].append({'name':name,'doubleSided':True,'pbrMetallicRoughness':p});return len(g['materials'])-1
cloth=mat('Weathered indigo wool','3d4b52',.94,0,wool)
clothdark=mat('Faded charcoal skirts','3d3938',.94,0,wool)
velvet=mat('Oxide-red binding','784e43',.82,0,wool)
fur=mat('Ash wolf mantle','70695c',.94,0,leather)
steel=mat('Blued and hammered steel','606969',.51,.62,iron)
edge=mat('Rubbed steel edge','969993',.48,.66,iron)
copper=mat('Aged pale brass','ba9160',.44,.70,iron)
ironmat=mat('Blackened iron','444a4d',.52,.61,iron)
hide=mat('Waxed leather','49362e',.86,0,leather)
dark=mat('Dark lining','282729',.95)
blade=mat('Polished cutting edge','cad4d3',.23,.79,iron)
fuller=mat('Tempered blade','7b8e98',.30,.77,iron)
def node(name,p=None,t=(0,0,0)):
 idx=len(g['nodes']);g['nodes'].append({'name':name,'translation':list(t)})
 if p is not None:g['nodes'][p].setdefault('children',[]).append(idx)
 return idx
geo=defaultdict(lambda:[[],[],[],[],[],[]])
def mesh(p,m,verts,faces,uv=None,colors=None,morph=None):
 a=geo[p,m];offset=len(a[0]);a[0].extend(verts);a[1].extend(tuple(i+offset for i in f) for f in faces)
 a[2].extend(uv or [(v[0]*2.4,v[1]*2.4) for v in verts]);a[3].extend(colors or [(1,1,1)]*len(verts))
 for k in range(2):a[4+k].extend(morph[k] if morph is not None else [(0,0,0)]*len(verts))
def loft(p,m,rows,n=24):
 # rows of y, width radius, depth radius, center z, optional center x
 vs=[];uv=[];fs=[]
 for j,row in enumerate(rows):
  y,rx,rz,cz,*end=row;cx=end[0] if end else 0
  for i in range(n+1):
   a=i/n*2*pi;vs.append((cx+rx*sin(a),y,cz+rz*cos(a)));uv.append((i/n*3,y*2.4))
  if j:
   for i in range(n):
    v=(j-1)*(n+1)+i;fs.extend([(v,v+1,v+n+2),(v,v+n+2,v+n+1)])
 for start,reverse in [(0,True),((len(rows)-1)*(n+1),False)]:
  for i in range(1,n-1):
   tri=(start,start+i,start+i+1);fs.append(tri[::-1] if reverse else tri)
 mesh(p,m,vs,fs,uv)
def pipe(p,m,points,radii,n=8):
 vs=[];uv=[];fs=[]
 for j,pt in enumerate(points):
  direction=unit(sub(points[min(j+1,len(points)-1)],points[max(0,j-1)]));ref=(0,1,0) if abs(direction[1])<.9 else (0,0,1)
  u=unit(cross(direction,ref));v=unit(cross(direction,u))
  for i in range(n+1):
   a=2*pi*i/n;vs.append(add(pt,add(mul(u,cos(a)*radii[j]),mul(v,sin(a)*radii[j]))));uv.append((i/n,j*.2))
  if j:
   for i in range(n):
    v0=(j-1)*(n+1)+i;fs.extend([(v0,v0+1,v0+n+2),(v0,v0+n+2,v0+n+1)])
 mesh(p,m,vs,fs,uv)
def ell(p,m,c,scale,n=18):
 rows=[]
 for j in range(11):
  a=-pi*.5+j*pi/10;rows.append((c[1]+scale[1]*sin(a),max(.0002,cos(a)*scale[0]),max(.0002,cos(a)*scale[2]),c[2],c[0]))
 loft(p,m,rows,n)
def band(p,m,y,rx,rz,h,cz=0):
 loft(p,m,[(y-h*.5,rx*.992,rz*.992,cz),(y-h*.5+.002,rx,rz,cz),(y+h*.5-.002,rx,rz,cz),(y+h*.5,rx*.992,rz*.992,cz)],32)
root=node('AshWarden');hips=node('Pelvis',root,(0,.925,0));body=node('Chest',hips,(0,.045,0))
loft(hips,hide,[(-.11,.155,.118,.018),(-.05,.179,.126,.005),(.055,.166,.117,0),(.12,.145,.107,-.005)])
loft(body,ironmat,[(.015,.133,.111,.004),(.12,.157,.127,.00),(.26,.182,.139,-.015),(.38,.211,.153,-.022),(.48,.200,.13,-.012),(.52,.155,.10,-.005),(.55,.094,.081,0)])
# Overlapping breast and stomach plates, fastened with paired studs.
for j in range(4):
 y=.09+j*.059;rx=.158+j*.009
 loft(body,steel,[(y-.015,rx,.137,-.01),(y+.008,rx+.006,.142,-.01),(y+.046,rx-.002,.124,-.003)])
 for s in (-1,1):ell(body,copper,(s*rx*.74,y+.025,-.11),(.011,.010,.006),10)
loft(body,steel,[(.274,.171,.137,-.012),(.297,.183,.151,-.014),(.407,.211,.16,-.009),(.482,.198,.126,-.005),(.516,.122,.111,0)])
for s in (-1,1):
 pipe(body,edge,[(s*.016,.293,-.164),(s*.071,.357,-.161),(s*.120,.425,-.144),(s*.169,.473,-.095)],[.003,.006,.005,.002],5)
# Leather straps and battered buckles on the outside of the tassets.
band(body,hide,.102,.169,.151,.065,-.003);band(body,copper,.09,.1695,.1515,.006,-.003)
for y in (.079,.116):pipe(body,copper,[(-.034,y,-.155),(.034,y,-.155)],[.006,.006],7)
for x in (-.034,.034):pipe(body,copper,[(x,.079,-.155),(x,.116,-.155)],[.006,.006],7)
for s in (-1,1):
 for j in range(3):
  y=.015-j*.047
  vs=[(s*.062,y+.045,-.138),(s*.166,y+.054,-.105),(s*.188,y+.016,-.067),(s*.183,y-.013,-.095),(s*.087,y-.021,-.144)]
  mesh(hips,steel,vs,[(0,1,2),(0,2,3),(0,3,4)])
# Open-front split coat panels with a real wavy edge.
def coat_panel(a0,a1,drop,offset):
 vs=[];fs=[];uv=[]
 for j in range(7):
  f=j/6
  for i in range(9):
   u=i/8;a=a0+(a1-a0)*u
   r=.012*sin(a*15+j*.13)*f
   vs.append(((.16+.12*f+r)*sin(a),.10-f*(drop+offset*sin(pi*u)+.018*sin(i*1.23)),(.144+.12*f+r)*cos(a)+.01+.051*f))
   uv.append((u*1.1,f*1.6))
   if j and i:
    k=j*9+i;fs.extend([(k-10,k-9,k),(k-10,k,k-1)])
 mesh(hips,clothdark,vs,fs,uv)
for a0,a1,drop,off in [(-2.66,-.70,.63,.01),(-.65,.62,.64,.01),(.68,2.70,.61,.02),(2.78,3.62,.46,.08)]:coat_panel(a0,a1,drop,off)
# Closed, ridged sallet with a swept rear rim, a narrow ocular and a bevor.
head=node('Helm',body,(0,.566,-.009))
loft(head,dark,[(-.055,.081,.085,0),(.06,.095,.086,0),(.15,.1,.09,0)])
loft(head,steel,[(.021,.128,.139,.015),(.07,.140,.149,.018),(.161,.131,.141,.010),(.224,.099,.106,0),(.269,.048,.055,.001),(.282,.008,.014,0)],36)
# Visor eye slit and pointed face plate.
for s in (-1,1):
 v=[(0,.108,-.158),(s*.090,.133,-.119),(s*.122,.125,-.060),(s*.085,.098,-.123),(0,.089,-.162)]
 mesh(head,dark,v,[(0,1,3),(1,2,3),(0,3,4)])
 pipe(head,edge,[v[0],v[1],v[2]],[.006,.008,.004],8)
 v=[(0,.08,-.169),(s*.106,.102,-.111),(s*.115,.048,-.081),(s*.062,-.018,-.103),(0,-.050,-.119)]
 mesh(head,steel,v,[(0,1,2),(0,2,3),(0,3,4)])
 for j in range(4):
  x=.038+j*.014;pipe(head,dark,[(s*x,.047+j*.003,-.158+j*.007),(s*(x+.005),.018+j*.002,-.149+j*.007)],[.0032,.0028],5)
 ell(head,copper,(s*.128,.113,-.021),(.011,.012,.012))
pipe(head,edge,[(0,.104,-.155),(0,.189,-.121),(0,.268,-.049),(0,.29,.013),(0,.243,.086),(0,.12,.157)],[.004,.008,.009,.008,.006,.003],8)
# The collar is made from curved overlapping locks; they wrap around the shoulders.
loft(body,fur,[(.38,.235,.147,.017),(.425,.269,.188,.02),(.49,.264,.184,.015),(.548,.164,.127,.015),(.563,.101,.103,0)])
for layer,(count,rx,rz,height,lng) in enumerate([(37,.236,.158,.458,.175),(39,.246,.166,.494,.155),(38,.212,.153,.521,.131),(31,.166,.126,.55,.115)]):
 for i in range(count):
  a=2*pi*(i+rng.uniform(-.18,.18)+layer*.39)/count
  dr=(sin(a),0,cos(a));tang=(cos(a),0,-sin(a));at=(rx*sin(a),height+rng.uniform(-.012,.014),rz*cos(a)+.018)
  length=lng*rng.uniform(.7,1.34)*(.81+.19*max(0,cos(a)));width=rng.uniform(.016,.028);sweep=rng.uniform(-.018,.018)+.012*sin(a*6)
  vs=[]
  for j,(f,r,w) in enumerate([(0,0,.58),(.27,.023,1),(.62,.04,.65),(.88,.049,.23),(1,.052,.015)]):
   center=add(at,add(mul(dr,r),add((0,-f*length,0),mul(tang,sweep*f))))
   vs.extend([add(center,mul(tang,-width*w)),add(center,mul(dr,.009*w)),add(center,mul(tang,width*w))])
  fs=[]
  for j in range(4):
   k=j*3;fs.extend([(k,k+1,k+4),(k,k+4,k+3),(k+1,k+2,k+5),(k+1,k+5,k+4)])
  shade=rng.uniform(.46,.88);cols=[]
  for j in range(5):
   for f in (.86,1.12,.88):
    k=min(1.35,shade*f*(.66+j*.14));cols.append((k,min(1,k*.997),min(1,k*.984)))
  mesh(body,fur,vs,fs,colors=cols)
# Tattered wool cape with sewn border, back seam and folded hem. Shape keys affect trims too.
cape=node('Mantle',body)
def cape_point(u,v):
 a=u*(1.69+.32*(1-v)) + .035*sin(v*4+3*u)*v
 wave=sin(a*11+.34*sin(v*5)+.34*v)*(.011+.024*v)+sin(a*20-v)*.009*v
 rad_x=.196+.15*v+.07*sin(pi*v*.78)
 rad_z=.132+.095*v+.035*sin(v*pi*.83)
 y=.536-v*(1.25+.052*cos(3*a)+.041*sin(11*a)+.029*sin(21*a)+.018*cos(35*a)+.012*sin(59*a)) +.037*(1-abs(u))
 return ((rad_x+wave)*sin(a)+v*.029*sin(v*5.1),(y),(.010+.151*v+.074*v*v)+(rad_z+wave)*cos(a))
def cape_displace(u,v):
 w=v**1.55
 return [(.09*w*(.5+.5*sin(2.7*u+v*1.9)),.038*w*cos(u*2),.095*w*sin(3.6*u-v)),(.035*w*sin(u*5),.25*w,.67*w*(.83+.17*cos(u*3)))]
vs=[];fs=[];uv=[];d1=[];d2=[];cols=[]
for j in range(23):
 v=j/22
 for i in range(111):
  u=-1+i*2/110;vs.append(cape_point(u,v));uv.append((u*1.5,v*2.5))
  a,b=cape_displace(u,v);d1.append(a);d2.append(b);c=.87+.085*sin(16*u+.1*v)+.04*cos(25*u-v);cols.append((c,c,c))
  if j and i:
   k=j*111+i
   fs.extend([(k-112,k,k-111),(k-112,k-1,k)])
mesh(cape,cloth,vs,fs,uv,cols,(d1,d2))
def trim_line(start,end,m,width,count=55):
 vs=[];fs=[];d1=[];d2=[]
 for j in range(count+1):
  f=j/count;u=start[0]*(1-f)+end[0]*f;v=start[1]*(1-f)+end[1]*f
  for s in (-1,1):
   dx=(end[0]-start[0]);dy=(end[1]-start[1]);length=max(.00001,(dx*dx+(dy*3.1)**2)**.5);du=dy*3.1/length*s*width;dv=-dx/length*s*width*.32;tu=u+du;tv=v+dv
   x,y,z=cape_point(tu,tv);vs.append((x+sin(1.8*tu)*.0035,y,z+cos(1.8*tu)*.0035));a,b=cape_displace(tu,tv);d1.append(a);d2.append(b)
  if j:
   k=j*2;fs.extend([(k-2,k,k+1),(k-2,k+1,k-1)])
 mesh(cape,m,vs,fs,morph=(d1,d2))
for s in (-1,1):
 trim_line((s*.97,.05),(s*.97,.98),velvet,.014)
 trim_line((s*.938,.09),(s*.938,.975),copper,.0035)
 trim_line((s*.46,.04),(s*.49,.935),clothdark,.004)
# A faded broken ring pierced by a vertical needle on the upper back.
for start,end in [(0,pi*.8),(pi,pi*1.78)]:
 for i in range(18):
  a=start+(end-start)*i/18;b=start+(end-start)*(i+1)/18
  trim_line((.09*sin(a),.29+.035*cos(a)),(.09*sin(b),.29+.035*cos(b)),copper,.011,2)
trim_line((-.018,.21),(.013,.39),copper,.007)
# Arms, wrapped grips, ornate swept quillons and long bowed blades.
for s,side in ((-1,'L'),(1,'R')):
 shoulder=node('Shoulder'+side,body,(s*.24,.415,.008))
 loft(shoulder,hide,[(-.267,.064,.076,0),(-.206,.077,.074,0),(-.111,.089,.085,0),(-.056,.094,.091,0),(.022,.088,.084,0)])
 for j in range(3):
  y=-.091+j*.037
  loft(shoulder,steel,[(y-.028,.094-j*.004,.104-j*.006,.002,s*.012),(y-.017,.101-j*.004,.113-j*.005,0,s*.012),(y+.025,.092-j*.003,.090-j*.004,.002,s*.012)])
  band(shoulder,edge,y-.017,.100-j*.004,.112-j*.005,.004)
 elbow=node('Elbow'+side,shoulder,(s*.013,-.264,-.002))
 ell(elbow,ironmat,(0,.008,.001),(.072,.069,.072))
 loft(elbow,steel,[(-.243,.048,.048,-.002),(-.17,.054,.06,-.009),(-.055,.074,.074,.002),(-.01,.064,.069,0)])
 for j in range(2):band(elbow,hide,-.163+j*.092,.061+j*.008,.065+j*.006,.025)
 hand=node('Hand'+side,elbow,(0,-.236,-.012))
 ell(hand,hide,(0,-.029,-.018),(.050,.064,.046))
 for j in range(4):
  ell(hand,ironmat,(s*.01,-.039-j*.012,-.024),(.045,.010,.037),12)
 weapon=node('Sword'+side,hand,(0,-.052,-.014))
 # Grips align with the cutting edge along -Z, with equal length fore and aft of the hand.
 pipe(weapon,hide,[(0,0,.121),(0,0,.107),(0,0,-.101),(0,0,-.115)],[.018,.021,.018,.016])
 for j in range(11):
  z=.105-j*.019
  pipe(weapon,copper,[(0,0,z),(0,0,z-.0025)],[.020,.020],8)
 ell(weapon,copper,(0,0,.134),(.028,.025,.03))
 for q in (-1,1):
  pipe(weapon,copper,[(0,0,-.115),(q*.047,.001,-.114),(q*.092,.006,-.098),(q*.133,.014,-.066)],[.022,.015,.009,.004])
  ell(weapon,steel,(q*.133,.014,-.066),(.008,.007,.007),10)
 length=1.0 if s>0 else .88
 # Cross section has a spine and narrow polished edge separated by a shallow fuller.
 sections=[(0,.023),(.075,.035),(.17,.034),(.42,.031),(.7,.026),(.9,.019),(.98,.008),(1,.0005)]
 for m,k0,k1 in [(edge,-1,-.73),(fuller,-.73,-.24),(steel,-.24,.18),(fuller,.18,.65),(blade,.65,1)]:
  for face in (-1,1):
   vs=[];fs=[]
   for j,(t,w) in enumerate(sections):
    z=-.12-t*length
    for k in (k0,k1):
     vs.append((-.05*t*t+s*.014*t*t+k*w,face*(1-abs(k))*(.0065*(1-t)+.0008),z))
    if j:
     h=j*2;fs.extend([(h-2,h,h+1),(h-2,h+1,h-1)])
   mesh(weapon,m,vs,fs)
 # Leg harness and tall greaves over split boots.
 leg=node('Hip'+side,hips,(s*.111,-.018,-.005))
 loft(leg,clothdark,[(-.405,.066,.071,0),(-.318,.075,.084,0),(-.15,.091,.098,-.005),(-.07,.096,.095,0),(0,.087,.091,0)])
 for j in range(2):band(leg,hide,-.176-j*.15,.089-j*.012,.097-j*.012,.028)
 shin=node('Knee'+side,leg,(0,-.405,.005))
 ell(shin,steel,(0,-.003,-.037),(.081,.079,.070));ell(shin,copper,(s*.068,-.005,-.02),(.012,.013,.01),10)
 loft(shin,ironmat,[(-.369,.059,.071,0),(-.297,.061,.063,.002),(-.135,.071,.079,.018),(-.042,.064,.065,0)])
 for q in (-1,1):
  v=[(0,-.044,-.089),(q*.06,-.058,-.056),(q*.053,-.146,-.056),(q*.042,-.300,-.05),(0,-.341,-.071)]
  mesh(shin,steel,v,[(0,1,2),(0,2,3),(0,3,4)])
 band(shin,hide,-.238,.068,.073,.021,.006)
 foot=node('Foot'+side,shin,(0,-.378,.005))
 loft(foot,hide,[(-.079,.071,.139,-.041),(-.055,.074,.143,-.043),(-.025,.072,.124,-.033),(.027,.065,.088,-.007),(.048,.057,.061,.003)])
 loft(foot,dark,[(-.083,.072,.139,-.041),(-.067,.076,.145,-.043),(-.056,.074,.143,-.043)])
 for j in range(3):
  z=-.091-j*.031
  ell(foot,steel,(0,-.039+j*.002,z),(.064-j*.006,.031-j*.006,.038),14)

# The broken iron halo embroidered in the cape can still be read in motion.
for sign in (-1,1):
 for j in range(3):
  u=.135+.026*j
  trim_line((sign*u,.261+.016*j),(sign*(u+.024),.298+.021*j),velvet,.006,7)
 trim_line((0,.348),(sign*.050,.291),copper,.005,10)
# Recessed detail and raised ribs articulate the shoulder, skirt, visor and boot.
for s,side in ((-1,'L'),(1,'R')):
 nmap={n['name']:i for i,n in enumerate(g['nodes'])}
 arm=nmap['Shoulder'+side];leg=nmap['Hip'+side];shin=nmap['Knee'+side];boot=nmap['Foot'+side];fore=nmap['Elbow'+side]
 for j in range(4):
  y=-.139-j*.025
  band(arm,clothdark,y,.084-.003*j,.078-j*.001,.011)
 for idx in range(4):
  z=.025-idx*.032
  x=.073*(1-(z/.17)**2)**.5
  ell(arm,copper,(s*(x+.020),-.082,z),(.0038,.006,.006),8)
 for j in range(2):
  pipe(shin,edge,[(s*.021,-.336,-.069),(s*.044,-.218,-.065),(s*.054,-.091,-.058)],[.0018,.0033,.0022],6)
 for j in range(4):
  z=-.169+j*.026;w=.045+.004*j
  vs=[(-w,-.058,z-.010),(-w,-.040,z-.021),(0,-.021,z-.027),(w,-.040,z-.021),(w,-.058,z-.010),(-w,-.052,z+.019),(-w,-.034,z+.006),(0,-.013,z+.003),(w,-.034,z+.006),(w,-.052,z+.019)]
  mesh(boot,ironmat,vs,[(i,i+1,i+6) for i in range(4)]+[(i,i+6,i+5) for i in range(4)])
  pipe(boot,edge,vs[:5],[.002]*5,6)
 for j in range(3):
  y=-.07-j*.043
  ell(fore,edge,(s*.044,y,-.051),(.011,.019,.008),10)
for s in (-1,1):
 for j in range(5):
  x=.03+j*.021;z=-.157+.066*(j/4)**1.5
  ell(head,ironmat,(s*x,.168-.002*j,z+.023),(.0024,.0035,.0020),8)
 for j in range(3):
  pts=[(s*.101,-.010,-.093),(s*.122,.025,-.070),(s*.128,.062,-.03)]
  pipe(head,edge,[(x,y+.007*j,z+.008*j) for x,y,z in pts],[.0018,.002,.0018],6)
# A diagonally cropped oxblood shoulder sash breaks up the matching shoulder plates.
strap=[(-.198,.476,-.065),(-.164,.424,-.100),(-.116,.366,-.149),(-.050,.289,-.161),(.024,.215,-.153),(.09,.150,-.131),(.14,.106,-.090)]
vs=[];fs=[]
for j,(x,y,z) in enumerate(strap):
 for side in (-1,1):vs.append((x+side*.017,y+side*.012,z-.007))
 if j:
  k=j*2;fs.extend([(k-2,k,k+1),(k-2,k+1,k-1)])
mesh(body,velvet,vs,fs)
for side in (-1,1):
 pipe(body,hide,[(x+side*.015,y+side*.011,z-.007) for x,y,z in strap],[.0025]*len(strap),6)

# Bake material groups and normals into a single editable glTF with rigid articulation.
for (p,m),(verts,faces,uv,cols,d1,d2) in geo.items():
 if 'mesh' not in g['nodes'][p]:
  g['nodes'][p]['mesh']=len(g['meshes']);g['meshes'].append({'name':g['nodes'][p]['name']+'Mesh','primitives':[]})
 me=g['meshes'][g['nodes'][p]['mesh']];norm=[[0.,0.,0.] for v in verts]
 for ia,ib,ic in faces:
  n=cross(sub(verts[ib],verts[ia]),sub(verts[ic],verts[ia]))
  for i in (ia,ib,ic):
   for j in range(3):norm[i][j]+=n[j]
 norms=[unit(n) for n in norm];pr={'material':m,'attributes':{'POSITION':acc(verts,3),'NORMAL':acc(norms,3),'TEXCOORD_0':acc(uv,2),'COLOR_0':acc([tuple(min(1,max(0,c)) for c in v) for v in cols],3)},'indices':acc([i for f in faces for i in f],1,'I',34963)}
 if p==cape:
  pr['targets']=[{'POSITION':acc(d1,3)},{'POSITION':acc(d2,3)}];me['weights']=[0,0];me['extras']={'targetNames':['Wind','Stride']}
 me['primitives'].append(pr)
while len(blob)%4:blob.append(0)
g['buffers']=[{'byteLength':len(blob)}];js=json.dumps(g,separators=(',',':')).encode()
while len(js)%4:js+=b' '
with out.open('wb') as f:
 f.write(struct.pack('<4sII',b'glTF',2,28+len(js)+len(blob)));f.write(struct.pack('<I4s',len(js),b'JSON'));f.write(js);f.write(struct.pack('<I4s',len(blob),b'BIN\x00'));f.write(blob)
print('Wrote',out,out.stat().st_size,'bytes;',sum(len(v[1]) for v in geo.values()),'triangles')
