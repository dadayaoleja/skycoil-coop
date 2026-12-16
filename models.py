import struct,math,random,json,os,io
from PIL import Image,ImageDraw
from math import sin,cos,pi
os.chdir(os.path.dirname(os.path.abspath(__file__))+'/native/assets')
rng=random.Random(705)
def rgb(hex):
 return tuple(bytes.fromhex(hex))
palette=[]
def color(c):
 if c not in palette:palette.append(c)
 return palette.index(c)
def init():
 global parts,part,origin
 parts={}
 bone('body')
def bone(n,x=0,y=0,z=0):
 global part,origin
 origin=(x,y,z);part=[];parts[n]=(origin,part)
def face(vertices,c):
 a,b,d=vertices[:3]
 u,v=[[p[i]-a[i] for i in range(3)] for p in (b,d)]
 n=[u[1]*v[2]-u[2]*v[1],u[2]*v[0]-u[0]*v[2],u[0]*v[1]-u[1]*v[0]]
 length=math.sqrt(sum(q*q for q in n))
 if length<.000001:return
 n=[q/length for q in n]
 tile=color(c)
 for i in range(1,len(vertices)-1):
  for k in (0,i,i+1):
   uv=[(.065,.94),(.94,.94),(.94,.06),(.065,.06)][k]
   part.append((*[vertices[k][j]-origin[j] for j in range(3)],*n,(tile%16+uv[0])/16,(tile//16+uv[1])/16))
def shape(c,x,y,z,w,h,d,rz=0,rx=0,n=4,top=1,base=1):
 def calc(i,t):
  a=2*pi*(i+.5)/n
  k=(1.414214 if n==4 else 1)*(top if t>0 else base)
  X,Y,Z=sin(a)*w*.5*k,h*t*.5,cos(a)*d*.5*k
  Y,Z=cos(rx)*Y-sin(rx)*Z,sin(rx)*Y+cos(rx)*Z
  return x+cos(rz)*X-sin(rz)*Y,y+sin(rz)*X+cos(rz)*Y,z+Z
 for i in range(n):
  a,b,d1,e=calc(i,-1),calc(i+1,-1),calc(i+1,1),calc(i,1)
  face([a,b,d1,e],c)
  face([a,(x,y-h*.5*cos(rx)*cos(rz),z-h*.5*sin(rx)) if not rz else tuple(sum(calc(j,-1)[l] for j in range(n))/n for l in range(3)),b],c)
  center=tuple(sum(calc(j,1)[l] for j in range(n))/n for l in range(3))
  face([e,d1,center],c)
def crystal(c,x,y,z,w,h):
 shape(c,x,y+h*.25,z,w,h*.5,w,n=5,top=.01)
 shape(c,x,y-h*.25,z,w,h*.5,w,n=5,base=.01)
def export(name):
 buf=bytearray();views=[];acc=[];meshes=[];nodes=[]
 def add(data,kind):
  start=len(buf)
  for v in data:buf.extend(struct.pack('<'+'f'*len(v),*v))
  views.append(dict(buffer=0,byteOffset=start,byteLength=len(buf)-start))
  acc.append(dict(bufferView=len(views)-1,componentType=5126,count=len(data),type=kind,min=list(map(min,zip(*data))),max=list(map(max,zip(*data)))))
  return len(acc)-1
 for key,(pivot,verts) in parts.items():
  if not verts:continue
  p=add([v[:3] for v in verts],'VEC3');n=add([v[3:6] for v in verts],'VEC3');uv=add([v[6:] for v in verts],'VEC2')
  # Average the faces meeting at each corner for a closed outline hull.
  shared={}
  for v in verts:
   group=shared.setdefault(tuple(round(f,5) for f in v[:3]),set())
   group.add(tuple(round(f,5) for f in v[3:6]))
  def hull(v):
   normals=shared[tuple(round(f,5) for f in v[:3])]
   x,y,z=[sum(a) for a in zip(*normals)]
   r=math.sqrt(x*x+y*y+z*z) or 1
   return (.25+.24*x/r+(.5 if z<0 else 0),.5+.49*y/r)
  edge=add([hull(v) for v in verts],'VEC2')
  nodes.append(dict(mesh=len(meshes),name=key,translation=pivot))
  meshes.append(dict(name=key,primitives=[dict(attributes=dict(POSITION=p,NORMAL=n,TEXCOORD_0=uv,TEXCOORD_1=edge),material=0)]))
 atlas=Image.new('RGB',(256,256))
 rand=random.Random(911)
 for i,c in enumerate(palette):
  col=rgb(c)
  for y in range(16):
   for x in range(16):
    # Broad clusters, inset seams and chipped lit edges on each swatch.
    block=((x//3*47+y//3*97+i*13)%19-9)/125
    k=1.12-(y//3)*.047+block+rand.choice([0,0,.018,-.03])
    if y<=2 or x==2:k+=.13
    if x in (0,1,14,15) or y>=14:k*=.79
    if (x+y*2+7*i)%39<2:k+=.081 if y<8 else -.081
    atlas.putpixel((i%16*16+x,i//16*16+y),tuple(min(255,int(v*k)) for v in col))
 out=io.BytesIO();atlas.save(out,'PNG')
 views.append(dict(buffer=0,byteOffset=len(buf),byteLength=len(out.getvalue())))
 buf.extend(out.getvalue());buf.extend(bytes(-len(buf)%4))
 doc=dict(asset=dict(version='2.0',generator='Skycoil Forge'),scene=0,scenes=[dict(nodes=list(range(len(nodes))))],nodes=nodes,meshes=meshes,materials=[dict(doubleSided=True,pbrMetallicRoughness=dict(baseColorTexture=dict(index=0),metallicFactor=0,roughnessFactor=.92))],textures=[dict(source=0,sampler=0)],samplers=[dict(magFilter=9728,minFilter=9728)],images=[dict(bufferView=len(views)-1,mimeType='image/png')],buffers=[dict(byteLength=len(buf))],accessors=acc,bufferViews=views)
 data=json.dumps(doc,separators=(',',':')).encode();data+=b' '*(-len(data)%4)
 open(name+'.glb','wb').write(struct.pack('<4sIIII',b'glTF',2,len(data)+len(buf)+28,len(data),0x4e4f534a)+data+struct.pack('<II',len(buf),0x004e4942)+buf)
B=shape;ink='201e35';night='111425';white='fff6d7';gold='ffbd37';brown='663838';red='ef4324'
def loft(c,x,z,rows,n=8):
 def pts(row):
  y,w,d,*offset=row
  return [(x+(offset[0] if offset else 0)+w*.5*sin(2*pi*(i+.5)/n),y,z+(offset[1] if len(offset)>1 else 0)+d*.5*cos(2*pi*(i+.5)/n)) for i in range(n)]
 levels=list(map(pts,rows))
 for k,(lower,upper) in enumerate(zip(levels,levels[1:])):
  col=c[k] if isinstance(c,list) else c
  for j in range(n):face([lower[j-1],lower[j],upper[j],upper[j-1]],col)
 for idx in (0,-1):
  line=levels[idx];center=tuple(sum(p[i] for p in line)/n for i in range(3))
  for j in range(n):face([line[j-1],line[j],center] if idx else [line[j],line[j-1],center],c[idx] if isinstance(c,list) else c)
def ell(c,x,y,z,w,h,d,n=8):
 loft(c,x,z,[(y+h*f,w*k,d*k) for f,k in [(-.5,.35),(-.27,.86),(.04,1),(.32,.78),(.5,.29)]],n)
def pair(c,x,y,z,w,h,d,ang=0,n=4,top=1,base=1):
 for j in [-1,1]:B(c,j*x,y,z,w,h,d,j*ang,n=n,top=top,base=base)
def build(i):
 init()
 c=['ff7d22','44b7ed','90db3a','ad68ff','20ffd4','ff7825'][i]
 d=['ae3024','204689','117457','55238c','146581','b53620'][i]
 w=[.78,1.18,.71,.70,.88,1.08][i]
 leg=[1.02,.86,.92,1.08,1.04,.81][i]
 y=leg+[.76,.93,.73,.72,.71,.85][i]
 t='202039';br='60303a';blue='293562';iv='fff3c7';dark='131629'
 loft([ink,d,c,d],0,0,[(leg-.1,w*.84,.56),(leg+.14,w,.59),(y-.39,w*.94,.62),(y-.18,w*1.28,.72),(y,w*.75,.52)])
 B(br,0,leg+.096,0,w*1.09,.156,.65,n=8)
 B(gold,0,leg+.096,.317,.233,.165,.078,.785)
 pair(br,w*.38,leg+.065,.227,.199,.22,.187)
 pair(gold,w*.38,leg+.084,.329,.081,.086,.041)
 bone('head',0,y-.06,0)
 if i==0:
  # Red panda outrider. A white muzzle and paired swept ears break the silhouette.
  loft([red,'f33429','ff5830'],0,0,[(y-.22,.88,.74),(y-.12,1.03,.89),(y+.035,.97,.87),(y+.15,.78,.66)])
  loft([iv,c,c,'e4501d'],0,0,[(y+.006,.53,.61),(y+.16,1.18,.91),(y+.47,1.09,1.01),(y+.73,.89,.8),(y+.81,.48,.5)])
  pair(c,.424,y+.797,-.08,.448,.796,.415,-.31,5,.021)
  pair(t,.491,y+1.027,-.08,.196,.35,.194,-.31,5,.018)
  pair('872538',.417,y+.818,.066,.232,.437,.114,-.31,4,.014)
  pair(iv,.422,y+.234,.252,.343,.344,.22,-1.18,5,.115)
  pair(t,.204,y+.396,.444,.193,.211,.093,-.16,6)
  pair(white,.215,y+.435,.492,.06,.061,.035)
  pair(ink,.217,y+.563,.426,.25,.058,.08,.21)
  pair(iv,.111,y+.231,.464,.314,.213,.23,0,7)
  ell(dark,0,y+.316,.594,.158,.113,.104)
  B(gold,0,y+.731,.395,.179,.194,.074,.78)
  for j in [-1,1]:
   B(d,j*.51,y+.297,-.04,.114,.263,.077,j*.76)
  bone('tail',0,leg,-.255)
  loft(['a52f1c',c,iv,c,iv],0,0,[(leg-.15,.18,.26,0,-.31),(leg-.19,.31,.361,.13,-.65),(leg-.1,.441,.45,.34,-.85),(leg+.06,.512,.523,.565,-.943),(leg+.38,.365,.432,.82,-1.04),(leg+.656,.038,.071,.919,-1.05)])
 elif i==1:
  loft([ink,'426092','648aba',gold,'304577'],0,0,[(y-.12,1.0,.88),(y+.07,1.23,1.09),(y+.38,1.33,1.14),(y+.62,1.27,1.12),(y+.68,1.15,1.03),(y+.86,.67,.659)],10)
  B(dark,0,y+.341,.453,1.108,.331,.39,n=8)
  pair('83ffff',.232,y+.336,.642,.253,.074,.095,.18)
  B(gold,0,y+.39,.671,.173,.553,.127,top=1.57)
  pair(dark,.245,y+.031,.502,.077,.244,.087)
  for j in [-1,1]:
   loft([br,gold,iv,iv],0,0,[(y+.186,.27,.335,j*.458),(y+.323,.402,.437,j*.706),(y+.48,.327,.328,j*.885),(y+.725,.236,.211,j*1.022),(y+1.057,.014,.024,j*.95)],7)
   B(gold,j*.28,y-.417,.314,.089,.684,.105,-j*.71)
   B(c,j*.444,y+.32,-.41,.17,.54,.159,-j*.39)
  B('2cdaff',0,y+.897,-.19,.16,.436,.921,rx=-.32,top=.54)
  crystal('51f5ff',0,y-.358,.429,.309,.371)
 elif i==2:
  loft(['095b4d','358a47','96d634'],0,-.08,[(y-.26,.63,.71),(y+.116,1.216,1.06),(y+.601,1.074,1.047),(y+.781,.576,.5)])
  for j in [-1,1]:
   B(c,j*.53,y+.601,-.04,.321,.787,.292,-j*.834,n=5,top=.036)
   B('33a968',j*.567,y+.19,-.14,.259,.663,.364,-j*1.8,n=5,top=.051)
   B(gold,j*.44,y+.147,.348,.148,.235,.125,n=6)
   B(br,j*.284,y+.766,-.185,.142,.653,.169,-j*.392,n=6)
   B(br,j*.48,y+.972,-.18,.11,.488,.117,-j*1.27,n=6)
   B(iv,j*.686,y+1.095,-.18,.125,.367,.118,-.15*j,n=5,top=.015)
  loft([br,'e3ad59',iv],0,.29,[(y-.039,.07,.121),(y+.271,.921,.479),(y+.62,.832,.504),(y+.732,.47,.325)],8)
  pair(ink,.221,y+.388,.501,.246,.266,.087,-.21,8)
  pair('63ffe4',.217,y+.394,.55,.092,.119,.056,0,6)
  B('c23a27',0,y+.619,.554,.135,.137,.043,.785)
  B('a95826',0,y+.237,.539,.132,.243,.082,n=5,base=.012)
  for j in range(8):
   a=j*pi/4;B(c if j%2 else '39a358',sin(a)*.398,y-.171,cos(a)*.351,.305,.451,.262,-sin(a)*.6,n=5,base=.06)

 elif i==3:
  loft([d,'7433ca',c,d],0,0,[(y-.22,.81,.79),(y+.07,1.18,1.04),(y+.58,1.08,1.08),(y+.83,.78,.72,0,-.1),(y+.98,.04,.06,0,-.54)])
  ell(dark,0,y+.345,.341,.99,.868,.5)
  pair('ffedfe',.197,y+.342,.563,.249,.103,.081,.35)
  B('ff367d',0,y+.036,.18,1.056,.196,.827,n=8)
  for j in [-1,1]:
   B(d,j*.427,y+.59,.09,.19,.93,.227,-j*.54,n=5,top=.02)
   B('ff48ac',j*.272,y+.683,.473,.091,.58,.115,-j*.99)
  crystal('81ffff',0,y+.583,.584,.171,.302)
 elif i==4:
  loft([blue,'dff3ff',white],0,0,[(y,.811,.78),(y+.142,1.327,1.02),(y+.735,1.293,.986),(y+.867,.83,.687)])
  B(dark,0,y+.422,.427,1.031,.526,.249)
  for j in [-1,1]:
   for h in [-1,1]:B(c,j*.214,y+.423+h*.063,.566,.216,.066,.052,-j*h*.728)
   B(blue,j*.622,y+.431,0,.215,.398,.449,n=6)
   B(c,j*.665,y+.43,.013,.176,.222,.487,n=6)
   B(white,j*.27,y-.413,-.39,.366,.817,.429,n=6)
   B(c,j*.27,y-.86,-.39,.236,.32,.244,n=6,base=.05)
  B(ink,.33,y+.948,-.19,.065,.444,.067,.34)
  ell(c,.257,y+1.16,-.19,.217,.217,.217)
  B(blue,0,y-.358,.346,.48,.46,.084,.785)
  B(c,0,y-.358,.399,.282,.282,.05,.785)
 else:
  ell('ffbb78',0,y+.334,0,1.07,.978,.959)
  loft([br,d,c],0,.252,[(y-.32,.15,.21),(y+.002,.735,.672),(y+.244,1.083,.691),(y+.312,.97,.54)])
  pair('f7591b',.219,y+.168,.567,.539,.183,.202,-.26)
  ell('ffac75',0,y+.274,.605,.225,.176,.171)
  for j in [-1,1]:
   for col,r,z in [(br,.472,.436),(gold,.402,.51),(blue,.333,.547),('5cdeed',.234,.571)]:
    B(col,j*.245,y+.432,z,r,.088,r,rx=pi/2,n=8)
   B(white,j*.245-.04,y+.485,.626,.068,.076,.024)
   B(br,j*.227,y-.354,-.412,.395,.793,.448,n=6)
   B(gold,j*.227,y-.179,-.412,.414,.101,.47,n=6)
  loft([br,gold,'f98a19'],0,0,[(y+.595,1.36,1.31),(y+.668,1.34,1.35),(y+.745,1.1,1.03),(y+1.01,.672,.626)])
  for col,r,z in [(br,.426,.523),(gold,.343,.583),(iv,.258,.64)]:B(col,0,y+.822,z,r,.104,r,rx=pi/2,n=8)
 bone('kit')
 # Split mantles, boot plates, individual silhouettes.
 for j in (-1,1):
  B(ink,j*w*.33,leg+.28,.267,.13,.33,.105,-.22*j)
  B(gold,j*w*.33,leg+.29,.332,.087,.094,.06,.785)
 if i==0:
  B(br,0,y+.675,-.015,1.154,.146,1.04,n=10)
  for j in [-1,1]:
   for col,r,z in [(br,.365,.402),(gold,.317,.464),('193451',.242,.495),('3bdad6',.182,.515)]:
    B(col,j*.21,y+.733,z,r,.092,r,rx=pi/2,n=8)
   B(iv,j*.21-.03,y+.778,.567,.053,.047,.027)
   for k in range(3):
    B(iv if k<2 else c,j*(.49+.035*k),y+.27-.087*k,.14,.21,.31,.174,-j*(1.5+.3*k),n=5,top=.03)
  B('512638',0,y-.43,.322,.126,.82,.094,-.89)
  B(gold,0,y-.449,.384,.197,.194,.071,.785)
  pair(ink,.233,y+.43,-.439,.106,.285,.098,.63)
 elif i==1:
  for j in [-1,1]:
   for k in range(3):
    B(blue,j*(.35+k*.065),y+.11+k*.07,.449,.105,.298,.151,-j*.43)
   B('8accef',j*.326,y-.365,.319,.25,.23,.136,-j*.56,n=6)
  for k in range(7):
   B('e52e40' if k%2 else 'ff5437',0,y+1.007-.018*(k-2)**2,.119-.153*k,.264,.436,.227,rx=-.26*k,n=5,top=.64)
  B(gold,0,y+.73,.497,.29,.297,.143,.785)
  crystal(c,0,y+.739,.617,.183,.24)
 elif i==2:
  loft(['143245','23876b','f6b937','16785b','1d574b','218d66'],0,0,[(y+.63,2.03,1.83),(y+.7,2.32,1.91),(y+.781,1.077,1.064),(y+.865,1.004,1.015),(y+1.07,.806,.781,-.09,-.052),(y+1.296,.45,.46,-.3,-.12),(y+1.203,.023,.025,-.81,-.2)],10)
  crystal(gold,-.82,y+1.087,-.2,.145,.27)
  for j in [-1,1]:
   B('d9f955',j*.493,y-.48,-.271,.34,.929,.302,j*.498,n=5,base=.05)
  B('602840',0,y+.803,.537,.24,.24,.1,.785)
  crystal('a2ff67',0,y+.821,.6,.17,.228)
 elif i==3:
  for j in (-1,1):
   for k in range(3):
    B(['7128bb','b243ff','ff438b'][k],j*(.552+k*.085),y+.377+k*.157,-.255,.186,.886,.267,-j*(1.13-.219*k),n=5,top=.018)
   B('fa2f73',j*.203,y+.109,.537,.43,.127,.112,j*.346)
   B(ink,j*.17,y-.408,.313,.147,.524,.082,j*.754)
  crystal('ff4bb9',0,y-.443,.386,.168,.29)
 elif i==4:
  for j in (-1,1):
   for k in range(3):
    B(white if k<2 else c,j*(.652-k*.073),y-.199-.195*k,-.441,.216,1.068-.154*k,.232,-j*(.83+.22*k),n=5,top=.13)
   B(blue,j*.45,y+.765,-.146,.213,.372,.257,-j*.297,n=6)
  B(blue,0,y+.421,-.457,.677,.392,.106)
  for k in range(3):B(c,-.179+k*.179,y+.426,-.524,.098,.22,.04,.217)
 else:
  B('743733',0,y-.372,-.506,.898,.813,.581)
  for j in [-1,1]:
   B(gold,j*.29,y-.372,-.506,.108,.896,.661)
   B(br,j*.37,y-.414,.262,.119,.548,.127,j*.18)
   B('f5a421',j*.332,y-.17,.328,.124,.129,.077)
   for k in range(2):B('c63e17',j*(.278+.1*k),y+.051,.531,.175,.438,.142,-j*(1.97+.25*k),n=5,top=.035)
  B(ink,0,y+.048,-.65,.362,1.3,.347,rz=pi/2,n=8)
  for j in [-1,1]:B(gold,j*.551,y+.048,-.65,.393,.091,.379,rz=pi/2,n=8)
 # Distinct back silhouettes are visible throughout the third-person run.
 if i==0:
  for j in (-1,1):
   for k in range(3):
    B(['c63e26','ff6524',iv][k],j*(.335+.048*k),y+.176-.084*k,-.354,.136,.344,.138,-j*1.013,n=5,top=.07)
 elif i==1:
  for r,col,z in [(1.13,ink,-.48),(.99,gold,-.53),(.85,blue,-.58),(.54,ink,-.63)]:
   B(col,0,y-.36,z,r,.114,r,rx=pi/2,n=8)
  B('68ffff',0,y-.36,-.712,.23,.23,.067,.785)
 elif i==2:
  for j in range(5):
   a=j*2*pi/5
   B('fff3a2',.171*sin(a),y-.395+.171*cos(a),-.444,.135,.287,.111,-a,n=6)
  crystal('ff8c27',0,y-.395,-.511,.219,.273)
 elif i==3:
  for j in [-1,1]:
   for k in range(3):B(['7137c0','b335e3','ff5096'][k],j*(.456+k*.047),y-.295-.16*k,-.469,.18,.693-.05*k,.204,-j*1.06,n=5,top=.03)
 elif i==4:
  for r,col,z in [(.633,ink,-.53),(.495,white,-.583),(.372,blue,-.627),(.203,c,-.684)]:
   B(col,0,y-.382,z,r,.097,r,rx=pi/2,n=6)
 elif i==5:
  for k in range(3):B('ffe788',-.17+k*.17,y-.411,-.816,.09,.353,.042,-.38)
 # Secondary motion: a distinct accessory with its own pivot for each class.
 bone('charm',0,y+.56,-.3)
 if i==0:
  for j in [-1,1]:
   B('f94322',.51*j,y+.58,-.37,.16,.4,.16,-.87*j,n=5,top=.03)
   B(gold,.57*j,y+.636,-.38,.093,.31,.11,-.87*j,n=5,top=.03)
  for n in range(3):B(gold,(n-1)*.145,y+.71,-.54,.109,.125,.08,.785)
 elif i==1:
  for j in [-1,1]:
   B(blue,.565*j,y+.43,-.43,.195,.49,.288,-.32*j,n=6)
   B(gold,.613*j,y+.59,-.44,.156,.082,.29,-.32*j)
   crystal('83ffff',.681*j,y+.77,-.45,.14,.4)
 elif i==2:
  for j in range(6):
   a=j*pi/3
   B('ffcf5c',.73*sin(a),y+.804,.69*cos(a),.158,.184,.143,.785)
  for k in range(3):crystal('97fd6b',.755,y+.63-k*.148,-.267,.124,.238)
 elif i==3:
  for j in [-1,1]:
   for n in range(4):
    B(['6729bc','ff369b'][n%2],j*(.29+.114*n),y+.76+.06*n,-.287,.143,.337,.122,-j*.85,n=5,top=.01)
 elif i==4:
  for j in [-1,1]:
   B(ink,.6*j,y+.56,0,.172,.55,.437,n=6)
   B('74ffee',.676*j,y+.57,0,.084,.27,.27,n=6)
   B(white,.725*j,y+.8,-.1,.145,.456,.133,-j*.5,n=5,top=.03)
 else:
  for j in [-1,1]:
   B('b72e19',j*.46,y+.66,-.43,.23,.31,.24,n=6)
   B(gold,j*.46,y+.82,-.43,.24,.075,.25,n=6)
   crystal('fff2a5',j*.46,y+.99,-.43,.167,.314)
 if i in [0,1,3]:
  bone('scarf',0,y,-.31)
  for j in [-1,1]:
   B([red,'244cb3',d,c][i],j*.209,y-.166,-.71,.238 if i==0 else .471,.109,1.06,.12*j,-.41 if i==0 else -.92)
   if i==0:B('f72f25',j*.25,y-.277,-1.36,.205,.098,.523,.14*j,.094)
 for j in [-1,1]:
  x=j*w*.303
  bone('legL' if j<0 else 'legR',x,leg,0)
  B(ink,x,leg*.758,0,w*.426,leg*.596,.35,n=6,top=1.11,base=.81)
  bone('shinL' if j<0 else 'shinR',x,leg*.509,0)
  B(ink,x,leg*.41,0,w*.359,leg*.337,.311,n=6)
  loft([night,br if i!=4 else 'cee0ff',d,gold if i==1 else c],x,0,[(.006,w*.48,.539,0,.088),(.103,w*.529,.569,0,.095),(.248,w*.505,.561,0,.08),(.363,w*.45,.391),(.425,w*.505,.422)],6)
  B(d,x,leg*.465,.17,w*.324,.246,.138,n=6)
  B(gold if i in [1,5] else c,x,leg*.497,.246,w*.245,.078,.065)
  B(ink,x,.092,.338,w*.385,.122,.099)
  x=j*w*.691;ax=x+j*.058
  bone('armL' if j<0 else 'armR',x,y-.237,0)
  B(ink,x,y-.487,.032,.26,.598,.305,.127*j,n=6)
  sz=.618 if i in [1,5] else .402
  loft([ink,c,gold if i in [1,5] else d],x,0,[(y-.46,sz*.92,sz*.96),(y-.39,sz*1.21,sz*1.26),(y-.105,sz,sz),(y-.043,sz*.531,sz*.506)],7)
  B(ink,x,y-.237,-sz*.54,sz*.76,.226,.119,.26*j,n=6)
  B(gold if i!=3 else 'ff4788',x,y-.237,-sz*.54-.066,.131,.131,.064,.785)
  for k in range(2):B(gold if k==0 else d,x,y-.419+k*.085,0,sz*1.23,.047,sz*1.27,n=7)
  bone('foreL' if j<0 else 'foreR',ax,y-.523,.065)
  B(ink,ax,y-.602,.108,sz*.81,.233,sz*.8,n=6)
  B(gold if i!=4 else c,ax,y-.526,.13,sz*.82,.116,sz*.862,n=7)
  ell(br if i!=4 else white,ax,y-.697,.177,sz*.86,.383,sz*.941)
  for k in [-1,1]:
   B(iv if i==4 else br,ax+k*sz*.169,y-.779,.31,sz*.273,.165,.144,n=5)
  if i==1 and j==-1:
   for off,col,r in [(.056,ink,1.23),(.139,gold,1.104),(.179,blue,.89),(.241,c,.516)]:
    B(col,x-off,y-.593,.243,r,.154,r,rz=pi/2,n=8)
 export('hero'+str(i))
for i in range(6):build(i)
def voxel():
 init()
 jade='14c0a8';deep='145072';skin='f6aa70';hair='982d19';copper='ed5922'
 B(deep,0,1.413,0,.85,.94,.546)
 B(jade,0,1.563,0,.89,.683,.565)
 B(ink,0,1.106,0,.92,.16,.613)
 B(gold,0,1.106,.334,.242,.155,.053)
 B(deep,0,1.61,.289,.102,.605,.05)
 B(brick,0,1.536,-.39,.726,.787,.359)
 B(gold,0,1.74,-.584,.74,.096,.049)
 B(ink,0,1.589,-.61,.3,.296,.055)
 B(jade,0,1.589,-.65,.183,.172,.046)
 bone('head',0,1.9,0)
 B(skin,0,2.356,0,1.028,1.002,.959)
 B(hair,0,2.54,-.261,1.067,.726,.579)
 B(copper,0,2.797,0,1.109,.254,1.012)
 B(ink,0,2.728,0,1.141,.16,1.046)
 B(jade,0,2.873,-.028,1.176,.168,1.118)
 B(jade,0,2.995,-.062,.947,.082,.882)
 B(gold,0,2.843,.58,.309,.267,.149)
 B(white,0,2.844,.68,.19,.182,.074)
 B(hair,0,1.973,.484,.581,.237,.075)
 B(ink,0,2.013,.531,.244,.073,.059)
 B('cc6640',0,2.17,.527,.193,.136,.124)
 for j in [-1,1]:
  B(hair,j*.448,2.478,.437,.148,.414,.183)
  B(copper,j*.45,2.27,.465,.142,.157,.128)
  B(white,j*.244,2.346,.498,.249,.134,.049)
  B(ink,j*.191,2.346,.527,.118,.149,.05)
  B(deep,j*.198,2.305,.558,.112,.065,.026)
  B(hair,j*.232,2.501,.501,.266,.071,.046)
  B(hair,j*.351,2.029,.488,.182,.335,.086)
  B('ff9625',j*.547,2.511,0,.144,.316,.342)
 for j in [-1,1]:
  bone('strap'+str(j),0,0,0)
  B(ink,j*.21,1.58,.316,.118,.661,.057)
  B(gold,j*.21,1.44,.36,.127,.123,.04)
  x=j*.224
  bone('legL' if j<0 else 'legR',x,1,0)
  B(deep,x,.77,0,.403,.58,.44)
  bone('shinL' if j<0 else 'shinR',x,.52,0)
  B(deep,x,.403,0,.387,.297,.425)
  B(ink,x,.22,.059,.423,.401,.584)
  B(copper,x,.345,.057,.435,.086,.612)
  B(jade,x,.535,.224,.291,.178,.061)
  x=j*.666
  bone('armL' if j<0 else 'armR',x,1.793,0)
  B(skin,x,1.47,0,.37,.72,.434)
  B(jade,x,1.718,0,.399,.366,.53)
  B(deep,x,1.537,0,.414,.095,.553)
  bone('foreL' if j<0 else 'foreR',x,1.35,0)
  B(ink,x,1.087,.04,.391,.361,.467)
  B(gold,x,1.23,.036,.405,.082,.481)
 bone('charm',0,2.9,-.13)
 for j in [-1,1]:
  B(ink,j*.557,2.73,-.24,.16,.359,.32)
  B(gold,j*.583,2.723,-.28,.17,.242,.225)
  B(copper,j*.627,2.95,-.24,.082,.44,.097,-j*.35)
  B(jade,j*.707,3.176,-.24,.147,.15,.142)
 export('hero6')
brick='854431'
voxel()


def creature(i):
 init()
 c=['da3352','7650dd','09a8a5','b02445','3774b7','8032b6','f67b23','34d3b6','856bee'][i]
 d=['732044','43325b','124b68','581e39','163962','401c65','7c2031','124450','301d5b'][i]
 shine=['ffd041','ff6659','fff693','fff164','69fff9','ff7ed9','fff278','daff8c','ff9ddb'][i]
 metal=['76324a','9390ba','175167','ff8f33','9be4ff','b380ef','ffcd58','72f6ff','ffa756'][i]
 if i==0:
  # Wild puffcap
  loft([d,'f8c78b','fff0b0'],0,0,[(.15,.66,.59),(.26,.98,.84),(.65,.84,.72),(.87,.65,.63)])
  loft([d,c,'fa5344'],0,0,[(.74,1.03,1.05),(.86,1.62,1.56),(1.19,1.211,1.179),(1.38,.58,.58)],9)
  for j in [-1,1]:
   B(ink,j*.194,.595,.375,.088,.287,.063,j*.18)
   B(ink,j*.181,.712,.414,.245,.065,.061,j*.33)
   B(white,j*.298,1.133,.547,.209,.193,.107)
   B(white,j*.568,.993,.335,.144,.105,.107)
  crystal(shine,0,1.39,0,.235,.276)
 elif i==1:
  # Armoured ram
  loft([d,c,metal],0,-.11,[(.21,.79,.87),(.42,1.29,1.29),(1,1.343,1.37),(1.29,.75,.85)])
  B(ink,0,.785,.459,.97,.704,.451,n=8)
  B(d,0,.559,.717,.57,.32,.316,n=6)
  pair(ink,.128,.567,.865,.079,.094,.081)
  pair(shine,.205,.89,.698,.229,.082,.067,.24)
  for j in [-1,1]:
   loft([d,metal,gold,white],0,.244,[(.77,.311,.349,j*.429),(.9,.426,.472,j*.692),(1.164,.349,.412,j*.827),(1.396,.201,.265,j*.71),(1.469,.01,.01,j*.422)])
  for k in range(3):B(metal,0,1.34,-k*.33,.213,.426,.196,rx=-.54,n=5,top=.015)
 elif i==2:
  ell(d,0,.63,0,.967,.962,.776)
  for col,r,z in [(gold,.843,.23),(white,.68,.318),(ink,.413,.394),(shine,.177,.471)]:
   B(col,0,.657,z,r,.158,r,rx=pi/2,n=9)
  for j in [-1,1]:
   B(c,j*.302,1.116,0,.223,.681,.241,-j*.506,n=5,top=.018)
  crystal(shine,0,.116,0,.27,.502)
 else:
  loft([ink,d,c,metal],0,0,[(.112,.23,.21),(.341,.881,.821),(.772,1.211,.997),(1.064,1.378,.985),(1.159,.728,.687)])
  B(ink,0,.955,.386,1.023,.471,.36,n=8)
  pair(shine,.225,.984,.568,.264,.089,.082,.246)
  for j in [-1,1]:
   B(metal,.26*j,.638,.452,.087,.841,.095,-.76*j)
   B(metal,.46*j,1.218,0,.227,.696,.244,-.63*j,n=5,top=.025)
  crystal(shine,0,.582,.538,.324,.487)
  if i==3:
   for j in range(-2,3):B(gold,j*.202,1.365-.047*abs(j),0,.251,.64,.35,-j*.206,n=5,top=.034)
  elif i==4:
   for j in range(-3,4):crystal(shine,j*.283,1.526-.041*j*j,-.313,.313,1.14-.14*abs(j))
  elif i==6:
   # Twin furnace chimneys
   for j in [-1,1]:
    B(d,.49*j,1.35,0,.46,.96,.46,-j*.22,n=6)
    B(gold,.56*j,1.69,0,.56,.18,.56,n=6)
    crystal(shine,.59*j,1.98,0,.33,.62)
    B(metal,.51*j,1.01,.5,.22,.66,.2,-j*.4)
   B(shine,0,1.28,.25,.35,.43,.4,n=5)
  elif i==7:
   # Canopy and hanging lanterns
   loft([d,c,metal],0,0,[(1.18,2.53,1.61),(1.34,2.26,1.54),(1.57,1.1,.85),(1.93,.34,.28)],8)
   for j in [-1,1]:
    for m in range(3):crystal(shine,j*(.72+m*.2),1.09-m*.057,.18,.16,.48)
   crystal(gold,0,1.96,0,.22,.55)
  elif i==8:
   for j in range(3):
    a=2*pi*j/3
    x,z=.73*sin(a),.56*cos(a)
    B(metal,x,1.62,z,.74,.18,.74,n=6)
    crystal(shine,x,1.96,z,.41,.77)
   B(d,0,1.33,0,.4,.63,.4,n=6)
  else:
   for j in range(12):
    a=pi*j/6;B(gold,1.09*sin(a),.986+1.09*cos(a),-.51,.381,.129,.173,-a)
   B(shine,0,1.389,.069,.641,.56,.592,n=9)
   B(ink,0,1.39,.356,.135,.393,.127)
 if i>=3:
  for j in [-1,1]:
   B(ink,.287*j,.771,.498,.119,.442,.143,-.64*j,n=5)
   B(shine,.287*j,.771,.557,.059,.351,.089,-.64*j,n=5)
   for k in range(3):B(metal,j*(.5+.09*k),.56-.084*k,-.17,.24,.52,.3,-j*.93,n=5,base=.03)
 elif i==0:
  for j in range(5):B('ffdc78',(j-2)*.071,.465,.406,.051,.091,.062,n=5,base=.035)
 elif i==2:
  for j in [-1,1]:B(gold,j*.445,.64,.164,.1,.36,.13,j*.29)
 if i==0:
  for j in [-1,1]:
   B('fff3b6',j*.365,.503,.264,.115,.253,.112,-j*.41,n=5,base=.026)
   B(d,j*.32,1.36,-.074,.171,.494,.163,-j*.73,n=5,top=.023)
   B('f98d56',j*.42,1.473,-.073,.129,.226,.14,-j*.73,n=5,top=.01)
 elif i==1:
  for j in [-1,1]:
   B('fa8d46',.252*j,.593,.851,.12,.26,.123,.27*j,n=5,base=.03)
   for n in range(3):B(gold,.77*j,.923+n*.085,.265,.41,.059,.48,-.3*j,n=6)
 elif i==2:
  for k in range(8):
   a=k*pi/4
   B(gold,.59*sin(a),.64+.59*cos(a),0,.145,.345,.109,-a,n=5,top=.014)
 else:
  for j in [-1,1]:
   for k in range(3):
    B([d,metal,shine][k],.743*j,.88+.14*k,.025,.489-.098*k,.17,.55,-.41*j,n=6)
   B(gold,.41*j,.385,.3,.171,.488,.208,-.37*j,n=6,base=.07)
  for k in range(6):
   a=k*pi/3
   crystal(shine,.323*sin(a),.571+.28*cos(a),.57,.081,.155)
 for j in [-1,1]:
  bone('footL' if j<0 else 'footR',.259*j,.313,0)
  if i<2:B(ink,j*.263,.167,.081,.315,.334,.451,n=6)
  else:crystal(metal,j*.262,.256,-.19,.164,.446)
  bone('wingL' if j<0 else 'wingR',j*.48,.773,0)
  if i==2 or i>=3:
   for k in range(3):
    B([metal,c,d][k],j*(.956-k*.114),.854-k*.143,-.121,.23,1.23-k*.15,.268,-j*(.987+.16*k),n=5,top=.031)
   if i>=3:
    ell(metal,j*.72,.784,.162,.42,.488,.543)
    ell(d,j*.891,.469,.241,.583,.558,.612)
    B(metal,j*.891,.619,.246,.651,.167,.669,n=7)
    B(gold,j*.891,.554,.545,.198,.198,.093,.785)
    for k in [-1,0,1]:B(shine,j*.884+k*.143,.264,.454,.105,.342,.112,n=5,base=.02)
  elif i==1:ell(metal,j*.622,.592,.07,.424,.584,.616)
  else:ell(d,j*.513,.475,.06,.273,.337,.293)
 export('mob'+str(i))
for i in range(9):creature(i)

def tiles():
 for key in ['bark','timber','brick','stone','moss','leaf','ice','linen','sand','shale','metal','clay','grass0','grass1','grass2']:
  im=Image.new('RGB',(64,64));g=ImageDraw.Draw(im)
  base={'grass0':'739341','grass1':'d29053','grass2':'83b5d1'}.get(key,'fafafa')
  def shade(k):return tuple(min(255,round(v*k)) for v in rgb(base))
  g.rectangle((0,0,63,63),fill=shade(.94))
  if key in ['brick','stone','clay','metal','timber','bark','shale']:
   step={'metal':32,'timber':16,'bark':8,'clay':8,'shale':8}.get(key,16)
   for y in range(0,64,step):
    for x in range(-32 if key!='metal' else 0,64,32):
     a=x+(16 if y//step%2 and key!='metal' else 0)
     g.rectangle((a,y,a+31,y+step-1),fill=shade(.51))
     g.rectangle((a+1,y+1,a+31,y+step-3),fill=shade(rng.uniform(.83,1.02)))
     g.line((a+1,y+1,a+28,y+1),fill=shade(1.13))
     if key=='metal':
      for j in [3,27]:g.rectangle((a+j,y+3,a+j+2,y+5),fill=shade(.4))
     for j in range(8):
      q=a+rng.randrange(26);v=y+rng.randrange(2,step-1)
      g.line((q,v,q+rng.randrange(2,10),v),fill=shade(rng.uniform(.69,.94)))
   if key=='bark':im=im.transpose(Image.Transpose.ROTATE_90)
  else:
   for i in range(430):
    x,y=rng.randrange(64),rng.randrange(64)
    k=rng.uniform(.76,1.06) if not key.startswith('grass') else rng.uniform(.89,1.13)
    g.rectangle((x,y,x+rng.randrange(2,6),y+rng.randrange(1,5)),fill=shade(k))
   for j in range(53):
    x,y=rng.randrange(64),rng.randrange(64)
    g.line((x,y,x+2,y-2,x+4,y-2),fill=shade(rng.choice([.65,1.19])))
    if key in ['grass0','leaf','moss']:g.line((x,y,x-1,y-2),fill=shade(1.19))
    if key=='ice':g.line((x,y,x+9,y-8),fill=shade(1.26))
   if key=='linen':
    for x in range(0,64,6):g.line((x,0,x,63),fill=shade(.73))
  if key in ['grass0','grass1','grass2','leaf','moss']:
   for y in range(64):
    for x in range(64):
     a,b=x//3,y//3
     v=1+.095*sin(.56*a+sin(b))+.067*cos(.86*b-.71*a)
     if key=='leaf':v*=.91+.21*sin(a*.965+b*.53)
     im.putpixel((x,y),tuple(min(255,int(v*t)) for t in im.getpixel((x,y))))
  if key in ('stone','brick','shale','timber','clay','bark'):
   for j in range(73):
    x,y=rng.randrange(62),rng.randrange(62)
    g.rectangle((x,y,x+rng.randrange(1,4),y+1),fill=shade(rng.choice([.63,.81,1.03])))
  im.save(key+'.png')
tiles()
