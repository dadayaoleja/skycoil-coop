extends Node3D

var biome = 0
var radius = 150.0
var rng = RandomNumberGenerator.new()
var batches = {}
var surfaces = {}
var rock = ["555772","783945","47587b","493e68"]
var leaves = ["19775d","bd3422","287494","e85244"]
var sky_top = ["0764ba","b9455d","33338c","266bdb"]
var sky_far = ["90e5ff","ffcd72","93ceff","ffd1a1"]
var glow = ["ffc744","65ffff","ff82ab","fff766"]
var decor = []
var hidden_items = {}
var is_menu = false
var light:DirectionalLight3D
var vanes=[]
var local_time=0.0
var skyboats=[]

func skyship(pos,index):
 var ship=Node3D.new()
 add_child(ship)
 skyboats.append([ship,pos,index])
 ship.position=pos
 var fabric=["dc3652","3283ac","764362","de6a28"][biome]
 for j in range(-3,4):
  var width=sqrt(1.0-pow(j/3.8,2))*7.3
  var rib=MeshInstance3D.new()
  rib.mesh=shape("drum")
  rib.material_override=surface(fabric if j%2==0 else "fff1c3")
  rib.position=Vector3(j*1.69,0,0)
  rib.rotation.z=PI/2
  rib.scale=Vector3(width,1.73,width)
  ship.add_child(rib)
 for j in [-1,1]:
  for k in [-1,1]:
   var cable=MeshInstance3D.new()
   cable.mesh=shape("box")
   cable.material_override=surface("583641")
   cable.position=Vector3(2.5*j,-4,1.07*k)
   cable.scale=Vector3(.18,3.7,.18)
   cable.rotation.z=-j*.24
   ship.add_child(cable)
 for j in range(3):
  var boat=MeshInstance3D.new()
  boat.mesh=shape("box")
  boat.material_override=surface(["583641","ffc259","693c37"][j])
  boat.position=Vector3(0,-6.82+j*.55,0)
  boat.scale=Vector3(4.52+j*.61,.59,2.2+j*.24)
  ship.add_child(boat)

func landmark(origin,size):
 var stone=["555772","8a403e","47587b","764362"][biome]
 var accent=["dc3652","33dddd","97ebff","ffbd60"][biome]
 for i in range(4):
  stamp("drum",stone,origin+Vector3.UP*size*(1.5+i*3),Vector3(6.4-i*.44,3.05,6.4-i*.44)*size)
  stamp("drum","343450",origin+Vector3.UP*size*(3+i*3),Vector3(6.7-i*.44,.37,6.7-i*.44)*size)
 for j in range(8):
  var a=TAU*j/8
  var dir=Vector3(sin(a),0,cos(a))
  for h in [4.6,10.6]:
   stamp("box","211c36",origin+(dir*(2.99 if h<6 else 2.54)+Vector3.UP*h)*size,Vector3(.83,1.94,.26)*size,0,a)
   stamp("box","ffc259",origin+(dir*(3.13 if h<6 else 2.68)+Vector3.UP*h)*size,Vector3(.39,1.29,.11)*size,0,a)
  stamp("box",stone,origin+(dir*2.94+Vector3.UP*13.1)*size,Vector3(1.33,1.85,1.25)*size,0,a)
 stamp("drum",stone,origin+Vector3.UP*12.38*size,Vector3(7.44,.73,7.44)*size)
 if biome==0:
  stamp("tip","b63c2a",origin+Vector3.UP*15.6*size,Vector3(5.86,6.2,5.86)*size)
  stamp("stump","583641",origin+Vector3.UP*19.4*size,Vector3(.24,3.9,.24)*size)
  for n in range(5):
   stamp("box",accent,origin+Vector3(.34+n*.63,20.32-.08*n,.3*sin(n))*size,Vector3(.71,1.76-.17*n,.28)*size)
 else:
  stamp("isle",accent,origin+Vector3.UP*15.16*size,Vector3(3.23,3.34,3.23)*size)
  stamp("shard",accent,origin+Vector3.UP*19.1*size,Vector3(3.23,4.55,3.23)*size)

func _process(delta):
 local_time+=delta
 for entry in skyboats:
  var phase=entry[2]+local_time*.21
  entry[0].position=entry[1]+Vector3(sin(phase*.43)*16,cos(phase)*2.3,0)
  entry[0].rotation=Vector3(.07*cos(phase),entry[2]*.56+.13*sin(phase),.048*sin(phase))
 var spin=Basis(Vector3.BACK,local_time*.43)
 for item in vanes:
  var tr=item[2]
  item[0].set_instance_transform(item[1],Transform3D(spin*tr.basis,item[3]+spin*(tr.origin-item[3])))

func meadow():
 var grass=ArrayMesh.new()
 var points=PackedVector3Array()
 for j in range(7):
  var a=j*2.4
  var base=Vector3(sin(a),0,cos(a))*.36
  var side=Vector3(cos(a),0,-sin(a))*.104
  var tip=base*1.7+Vector3.UP*(.59+.4*abs(cos(a*1.37)))
  points.append_array(PackedVector3Array([base-side,base+side,tip]))
 var data=[]
 data.resize(Mesh.ARRAY_MAX)
 data[Mesh.ARRAY_VERTEX]=points
 grass.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
 var dye=ShaderMaterial.new()
 dye.shader=preload("res://brush.gdshader")
 dye.set_shader_parameter("root_tone",Color(["284027","9e3b2e","4e7099"][biome]))
 dye.set_shader_parameter("light_tone",Color(["cbea55","ffbf4c","ecffff"][biome]))
 grass.surface_set_material(0,dye)
 var patches=[]
 var scatter=RandomNumberGenerator.new()
 scatter.seed=903+biome
 for j in range(76 if is_menu else 1850):
  var a=scatter.randf_range(0,TAU)
  var r=scatter.randf_range(2.1,7.7) if is_menu else sqrt(scatter.randf())*radius
  var base=Vector2(sin(a),cos(a))*r
  for k in range(6):
   var v=base+Vector2(scatter.randf_range(-1.7,1.7),scatter.randf_range(-1.7,1.7))
   if is_menu and v.length()<2.04:continue
   var p=Vector3(v.x,.0,v.y) if is_menu else point(v.x,v.y,-.05)
   var size=scatter.randf_range(.23,.75)
   patches.append(Transform3D(Basis(Vector3.UP,a+k).scaled(Vector3.ONE*size),p))
 var mm=MultiMesh.new()
 mm.transform_format=MultiMesh.TRANSFORM_3D
 mm.mesh=grass
 mm.instance_count=patches.size()
 for j in range(patches.size()):mm.set_instance_transform(j,patches[j])
 var inst=MultiMeshInstance3D.new()
 inst.multimesh=mm
 inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(inst)

func height(x:float,z:float)->float:
 if biome==3:
  if is_menu:return 0.0
  var a=floori(x/20)
  var b=floori(z/20)
  if abs(x-a*20-10)>6.5 or abs(z-b*20-10)>6.5:return 0.0
  return 3.5+absi(7*a+3*b)%4*1.55
 var h = sin(x*.065+biome)*cos(z*.055)*3.9 + sin(z*.104+x*.036)*1.6+sin((x-z)*.147)*.55
 if biome==1:h+=3*tanh(sin(x*.079+sin(z*.071))*3)
 if biome==2:h+=2.1*abs(sin((x+z)*.085))
 return h*smoothstep(6.0,32.0,Vector2(x,z).length())*(1.0+biome*.19)

func actor(x,z,y):
 return Vector3(x,y,z) if biome==3 else point(x,z,y)

func city():
 if not is_menu:stamp("box","6e6891",Vector3(0,-.52,0),Vector3(370,1,370))
 for i in range(-9,10):
  for j in range(-9,10):
   var p=Vector3(i*20+10,0,j*20+10)
   if p.length()>182:continue
   var h=height(p.x,p.z)
   if is_menu:
    if j>=-1:continue
    p.y=-13
    h=rng.randf_range(4,17)
   var trim=["da4439","3283ac","844e9a","e17431"][absi(3*i+j)%4]
   var wall=["ffce8b","f39a6a","edb97b","e07855","ffddb0"][posmod(i*37+j*17,5)]
   stamp("box",wall,p+Vector3.UP*h*.5,Vector3(12.96,h,12.96))
   stamp("box",trim,p+Vector3.UP*(h-.55),Vector3(13.12,.88,13.12))
   stamp("box","ffe4a2",p+Vector3.UP*(h-.13),Vector3(13.19,.26,13.19))
   stamp("box",trim,p+Vector3.UP*h,Vector3(12.48,.04,12.48))
   for q in range(4):
    var rot=q*PI*.5
    var dir=Vector3.FORWARD.rotated(Vector3.UP,rot)
    var side=Vector3.RIGHT.rotated(Vector3.UP,rot)
    var edge=p+dir*6.49
    if (i+j+q)%3==0:
     var post=edge+side*5.8+Vector3.UP*h
     stamp("box","483454",post+Vector3.UP*1.38,Vector3(.12,2.9,.12))
     stamp("box",trim,post+Vector3.UP*2.24+side*1.09,Vector3(2.21,.95,.11),0,rot)
     stamp("box","ffdb43",post+Vector3.UP*2.24+side*.6,Vector3(.48,.48,.14),.785,rot)
     stamp("rock","ffca47",post+Vector3.UP*2.91,Vector3(.31,.34,.31))
    if h>5:
     stamp("box",trim,edge+Vector3.UP*1.81,Vector3(2.8,3.62,.17),0,rot)
     stamp("box","413356",edge+Vector3.UP*1.6,Vector3(2.35,3.2,.23),0,rot)
    stamp("box","463658",edge+Vector3.UP*.38,Vector3(13,.76,.14),0,rot)
    for a in [-1,1]:
     stamp("box","54416a",edge+side*a*5.76+Vector3.UP*h*.5,Vector3(.51,h,.3),0,rot)
     stamp("box","ffdf51",edge+side*a*.46+Vector3.UP*(h-1.53),Vector3(1.24,.29,.21),-.59*a,rot)
    for k in [-4,-2,2,4]:
     var v=edge+side*k+Vector3.UP*(h-2)
     stamp("box","353456",v,Vector3(1.34,1.46,.16),0,rot)
     stamp("box","ffb83f" if (i+j+k)%3==0 else "5aa6bb",v+dir*.09,Vector3(.93,1.02,.05),0,rot)
     stamp("box","764362",v+Vector3.UP*.77,Vector3(1.75,.21,.62),0,rot)
     if (i+j+q)%2==0:
      stamp("box","fff1c3",v+dir*.14,Vector3(.081,1.04,.073),0,rot)
      stamp("box",trim,v+Vector3.DOWN*.76+dir*.13,Vector3(1.56,.25,.54),0,rot)
    if h>5 and (i+j+q)%2==0:
     for stripe in range(7):
      var brim=edge+Vector3.UP*3.38+side*(stripe-3)*.51+dir*.51
      stamp("box",trim if stripe%2==0 else "fff1c3",brim,Vector3(.514,.17,1.11),0,rot)
      stamp("box",trim if stripe%2==0 else "fff1c3",brim+dir*.54-Vector3.UP*.17,Vector3(.514,.4,.11),0,rot)
    if (i*3+j+q)%7==0:
     for m in range(3):
      var ledge=edge+Vector3.UP*(h-.94)-dir*.06+side*(m-1)*1.2
      stamp("box",trim,ledge+Vector3.DOWN*1.51,Vector3(1.03,2.1-abs(m-1)*.38,.26),0,rot)
      stamp("box","ffca31",ledge+Vector3.DOWN*1.6+dir*.17,Vector3(.44,.44,.064),.785,rot)
    stamp("box","ffbd60",p+dir*9.9,Vector3(.32,.04,2.66),0,rot)
    for k in range(4):
     stamp("box","ffffff" if k==0 else "f59b64",p+dir*(5.77-k*.48)+Vector3.UP*(h+.026),Vector3(11.6-k*.96,.024,.085),0,rot)
 for i in range(54):
  var a=TAU*i/54
  var p=Vector3(sin(a),0,cos(a))*(74 if is_menu else 194)
  var h=rng.randf_range(21,76)
  if i%5==0:landmark(p+Vector3.UP*(h+5),.88)
  stamp("box","575288",p+Vector3.UP*h*.5,Vector3(16,h,16))
  stamp("stump","ff9351",p+Vector3.UP*(h+2),Vector3(21,4,21))
  if i%3==0:
   for j in range(4):
    stamp("stump","923a68",p+Vector3.UP*(h+5+j*3.4),Vector3(23-j*4,3.6,23-j*4))
   stamp("tip","ffca31",p+Vector3.UP*(h+21),Vector3(6,14,6))
  elif i%3==1:
   for j in [-1,1]:
    stamp("tip","923a68",p+Vector3(j*5,h+10,0),Vector3(10,21,10))
  else:stamp("tip","923a68",p+Vector3.UP*(h+11),Vector3(16,17,16))
 if is_menu:
  stamp("box","cb4d36",Vector3(0,-.58,0),Vector3(15,1,15))
  stamp("drum","342647",Vector3(0,.1,0),Vector3(3.9,.5,3.9))
  stamp("drum","ffca31",Vector3(0,.37,0),Vector3(3.74,.08,3.74))
  stamp("drum","5c4b73",Vector3(0,.41,0),Vector3(3.47,.03,3.47))

func point(x,z,offset=0.0):
 return Vector3(x,height(x,z)+offset,z)

func surface(hex,bright=false):
 var k=str(hex)+str(bright)
 if not surfaces.has(k):
  var m=StandardMaterial3D.new()
  m.albedo_color=Color(hex)
  m.roughness=.98
  if biome==3 and not bright and hex in ["ffce8b","f39a6a","edb97b","e07855","ffddb0","6e6891","da4439","3283ac","844e9a","e17431","cb4d36"]:
   var img=Image.create(64,64,false,Image.FORMAT_RGB8)
   for y in range(64):
    for x in range(64):
     var col=.96+.033*sin(floor(x/4.0)*52+floor(y/4.0)*24)
     if y%16==0 or (x+8*floori(y/16.0))%32==0:col=.69
     elif y%16==1:col=1.0
     img.set_pixel(x,y,Color(col,col,col))
   img.generate_mipmaps()
   m.albedo_texture=ImageTexture.create_from_image(img)
   m.uv1_triplanar=true
   m.uv1_world_triplanar=true
   m.uv1_scale=Vector3.ONE*.23
   m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
  if not bright:
   var texture_key=""
   if hex in rock or hex in ["464562","343450","646484","433e6f"]:texture_key=["brick","shale","ice","stone"][biome]
   elif hex in ["de6a28","7e3727","693c37"]:texture_key="timber"
   elif hex=="583641":texture_key="bark"
   elif hex in leaves or hex in ["53a86b","236639","7ca834","103c3c","1e6743","579432","309276","67bc79","d75325","f99522","c33131"]:texture_key="leaf"
   elif hex in ["84ffe6","e3ffff","97ebff","71b1c9","5f8ac5","94bccf"]:texture_key="ice"
   elif hex in ["dc3652","fff6c5","fff1c3","fff4df"]:texture_key="linen"
   elif hex in ["8a403e","c96842","c66839","ed9253"]:texture_key="sand"
   elif hex in ["b63c2a","923a68","764362"]:texture_key="clay"
   elif hex in ["ffca46","ffc259","413356","343450","54416a","483454"]:texture_key="metal"
   elif hex=="ede2ad":texture_key="stone"
   elif hex=="353953":texture_key="moss"
   if texture_key!="":
    m.albedo_texture=load("res://assets/"+texture_key+".png")
    m.uv1_triplanar=true
    m.uv1_world_triplanar=true
    m.uv1_scale=Vector3.ONE*(.67 if texture_key in ["timber","metal","bark"] else .24)
    m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
    m.albedo_color=Color(hex)*1.09
  if bright: m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  surfaces[k]=m
 return surfaces[k]

func shape(kind):
 var mesh
 if kind=="box":
  mesh=BoxMesh.new()
 elif kind=="rock":
  mesh=SphereMesh.new()
  mesh.radial_segments=6
  mesh.rings=2
  mesh.height=1
 else:
  mesh=CylinderMesh.new()
  mesh.top_radius={"tip":0.0,"stump":.35,"drum":.5,"shard":.04,"isle":.5}.get(kind,.5)
  mesh.bottom_radius=.04 if kind=="isle" else .5
  mesh.height=1
  mesh.radial_segments=16 if kind=="drum" else 6
 return mesh

func stamp(kind,c,pos,sz,tilt=0.0,turn=0.0):
 var k=kind+c
 if not batches.has(k):
  var mesh=shape(kind)
  mesh.material=surface(c)
  batches[k]=[mesh,[]]
 var b=Basis.from_euler(Vector3(0,turn,tilt))*Basis.from_scale(sz)
 batches[k][1].append(Transform3D(b,pos))

func flush():
 for a in batches.values():
  var mm=MultiMesh.new()
  mm.transform_format=MultiMesh.TRANSFORM_3D
  mm.mesh=a[0]
  mm.instance_count=a[1].size()
  for i in range(mm.instance_count):mm.set_instance_transform(i,a[1][i])
  if a[0].has_meta("rotors"):
   for i in a[0].get_meta("rotors"):vanes.append([mm,i,a[1][i],a[0].get_meta("rotors")[i]])
  if not is_menu and biome!=3:
   for i in range(mm.instance_count):
    var tr=a[1][i]
    var size=tr.basis.get_scale()
    if a[0].has_meta("rotors") and a[0].get_meta("rotors").has(i):continue
    if max(size.x,size.y)<.86 or size.y>24:continue
    var p=tr.origin
    var key=Vector2i(floor(p.x/14),floor(p.z/14))
    if not hidden_items.has(key):hidden_items[key]=[]
    hidden_items[key].append([mm,i,tr,max(size.x,size.z)*.54+1.15,size.y*.55+1.75,false])
  var inst=MultiMeshInstance3D.new()
  inst.multimesh=mm
  add_child(inst)
 batches.clear()

func tree(p,s):
 stamp("stump","583641",p+Vector3.UP*s*.35,Vector3(.22,.91,.22)*s)
 if biome==0:
  if s>3.32:
   for j in range(3):stamp("tip",["103c3c","1e6743","579432"][j],p+Vector3.UP*s*(.85+.34*j),Vector3(1.1-.18*j,1.11,1.1-.18*j)*s)
   return
  for j in [-1,0,1]:
   var b=p+Vector3(j*.41,1.21-abs(j)*.28,j*.18)*s
   if j!=0:stamp("stump","583641",p+Vector3(j*.24,.67,j*.1)*s,Vector3(.144,.74,.144)*s,-j*.66)
   stamp("rock","236639",b,Vector3(1.08,.86,1.04)*s)
   stamp("rock","7ca834",b+Vector3.UP*.16*s,Vector3(.98,.76,.97)*s)
   stamp("rock","579432",b+Vector3(.15,.043,.34)*s,Vector3(.61,.53,.49)*s)
   if s<2.4:stamp("rock","dc3652",b+Vector3(.14,-.19,.49)*s,Vector3.ONE*.147*s)
 elif biome==1:
  for j in range(3):
   stamp("rock",["d75325","f99522","c33131"][j],p+Vector3(.24*(j-1),.99+j*.09,0)*s,Vector3(.91,.87,.94)*s,0,j)
 else:
  for j in range(3):
   var c=[leaves[biome],"309276" if biome==0 else "71b1c9","67bc79" if biome==0 else "e3ffff"][j]
   stamp("tip",c,p+Vector3.UP*s*(.78+.35*j),Vector3(1.05-.19*j,.98,1.05-.19*j)*s,0,j*.21)

func spire(p,s):
 for j in [-1,0,1]:
  var h=s*(1.0 if j==0 else .62)
  stamp("shard",glow[biome] if j==0 else ["ff7435","34beb8","be69ef"][biome],p+Vector3(j*s*.27,h*.37,0),Vector3(.36*s,h,.36*s),-.32*j,.04)

func mill(p,s):
 stamp("stump","ede2ad",p+Vector3.UP*4*s,Vector3(4.4,9,4.4)*s)
 stamp("tip","b63c2a",p+Vector3.UP*10*s,Vector3(5.4,4,5.4)*s)
 for h in [1.7,5.6,8.25]:
  stamp("drum","693c37",p+Vector3.UP*h*s,Vector3(4.7-h*.12,.3,4.7-h*.12)*s)
 var hub=p+Vector3(0,7.35,2.54)*s
 var offsets={}
 for col in ["613534","fff1c3","bb6545"]:
  var key="box"+col
  offsets[key]=batches[key][1].size() if batches.has(key) else 0
 for i in range(4):
  var a=PI*.5*i+.65
  var dir=Vector3(-sin(a),cos(a),0)
  stamp("box","613534",hub+dir*2.57*s,Vector3(.27,5.35,.29)*s,a)
  stamp("box","fff1c3",hub+(dir*3.55+Vector3(.41*cos(a),.41*sin(a),0))*s,Vector3(.84,3.26,.16)*s,a)
  for k in [2,3,4,5]:stamp("box","bb6545",hub+(dir*k+Vector3(.41*cos(a),.41*sin(a),.1))*s,Vector3(.85,.095,.11)*s,a)
 for key in offsets:
  var mesh=batches[key][0]
  var refs=mesh.get_meta("rotors",{})
  for j in range(offsets[key],batches[key][1].size()):refs[j]=hub
  mesh.set_meta("rotors",refs)
 stamp("rock","eb8c29",hub,Vector3(1.34,1.34,1.34)*s)

func arch(p,s):
 var c=rock[biome]
 for j in [-1,1]:
  for i in range(4):
   stamp("box",c,p+Vector3(3*j,1.0+2*i,0)*s,Vector3(1.63,1.94,1.61)*s,.0,.06*i)
  for i in [1.8,6.3,7.9]:
   stamp("box","ffc259" if i==6.3 else "353953",p+Vector3(3*j,i,0)*s,Vector3(1.85,.29,1.92)*s)
 stamp("box",c,p+Vector3.UP*8.52*s,Vector3(8.5,1.0,2.08)*s)
 stamp("box",leaves[biome],p+Vector3.UP*9.14*s,Vector3(8.69,.34,2.25)*s)
 stamp("box",glow[biome],p+Vector3.UP*7.53*s,Vector3(1.15,1.15,1.15)*s,.785)
 stamp("box","302742",p+Vector3(0,7.53,.59)*s,Vector3(.69,.69,.11)*s,.785)

func terrain():
 var mesh=ArrayMesh.new()
 var v=PackedVector3Array()
 var uv=PackedVector2Array()
 var colors=PackedColorArray()
 var nn=PackedVector3Array()
 var indices=PackedInt32Array()
 var step=2.0
 var n=int(radius/step)+2
 var stride=2*n+1
 for iz in range(-n,n+1):
  for ix in range(-n,n+1):
   var x=ix*step
   var z=iz*step
   var y=height(x,z)
   var dv=Vector2(x,z)
   var pos=dv.limit_length(radius+2.0)
   v.push_back(point(pos.x,pos.y))
   uv.push_back(dv*.079)
   var dx=height(x-.5,z)-height(x+.5,z)
   var dz=height(x,z-.5)-height(x,z+.5)
   nn.push_back(Vector3(dx,1,dz).normalized())
   var lane=abs(sin((x+sin(z*.071)*6.0)*.068)*sin((z+cos(x*.083)*8)*.065))
   var mul=.86+.06*sin(x*.17)*cos(z*.14)+.023*y+rng.randf_range(-.045,.045)
   var tint=Color(mul*.95,mul,mul*.94)
   var path=1.0-smoothstep(.038,.156,lane+.026*sin(.97*x+.36*z))
   var earth=[Color(1.26,.76,.62),Color(.82,.73,.73),Color(1.13,1.09,1.04)][biome]
   tint=tint.lerp(earth,path*.94)
   var wash=sin(.43*x+.16*z)*cos(.32*z)
   tint*=1+.08*wash
   colors.push_back(tint)
   if iz<n and ix<n and dv.length()<radius+5:
    var k=v.size()-1
    indices.append_array(PackedInt32Array([k,k+1,k+stride,k+1,k+stride+1,k+stride]))
 var data=[]
 data.resize(Mesh.ARRAY_MAX)
 data[Mesh.ARRAY_VERTEX]=v
 data[Mesh.ARRAY_NORMAL]=nn
 data[Mesh.ARRAY_COLOR]=colors
 data[Mesh.ARRAY_TEX_UV]=uv
 data[Mesh.ARRAY_INDEX]=indices
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
 var mat=StandardMaterial3D.new()
 mat.albedo_texture=load("res://assets/grass%d.png"%biome)
 mat.vertex_color_use_as_albedo=true
 mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
 mesh.surface_set_material(0,mat)
 var field=MeshInstance3D.new()
 field.mesh=mesh
 add_child(field)

func build(mapid,preview=false):
 biome=mapid
 is_menu=preview
 radius=170.0 if biome==3 else 150.0+biome*30.0
 rng.seed=2511+mapid*25517
 var world=WorldEnvironment.new()
 var env=Environment.new()
 world.environment=env
 add_child(world)
 env.background_mode=Environment.BG_SKY
 env.sky=Sky.new()
 var sky=ProceduralSkyMaterial.new()
 sky.sky_top_color=Color(sky_top[biome]).darkened(.06)
 sky.sky_horizon_color=Color(sky_far[biome])
 sky.sky_curve=.205
 sky.ground_horizon_color=sky.sky_horizon_color
 sky.ground_bottom_color=Color("7094aa")
 env.sky.sky_material=sky
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color(["b0bcff","dab2ff","9da9ff","b6bdff"][biome])
 env.ambient_light_energy=.275
 env.fog_enabled=true
 env.fog_density=.012 if preview else .0085
 env.fog_light_color=Color(sky_far[biome]).lerp(Color(sky_top[biome]),.52)
 env.fog_sky_affect=.02
 light=DirectionalLight3D.new()
 light.rotation_degrees=Vector3(-43,-36,0)
 light.light_energy=.56
 light.light_color=Color("ffe9ce")
 light.shadow_enabled=true
 light.directional_shadow_max_distance=61
 light.shadow_bias=.044
 light.shadow_opacity=.88
 add_child(light)
 if preview:
  skyship(Vector3(-17,4,-35),2)
 else:
  for j in range(6):
   var a=TAU*j/6+.41
   skyship(Vector3(sin(a)*73,14+(j%3)*6,-cos(a)*73),j)
  if biome!=3:
   for j in range(7):
    var a=TAU*j/7+.57
    var range_m=57+j%3*22
    landmark(point(sin(a)*range_m,-cos(a)*range_m,-1.55),.76+.12*(j%4))
 for i in range(64):
  var a=i*2.39996
  var p=Vector3(sin(a),0,cos(a))*rng.randf_range(radius+25,radius+83)
  var h=rng.randf_range(28,77) if not preview else rng.randf_range(14,35)
  stamp("tip",rock[biome],p+Vector3.UP*(h*.5-23),Vector3(74,h,74))
  stamp("tip","fff1dc" if biome!=1 else "ffc189",p+Vector3.UP*(h*.875-23),Vector3(19,h*.25,19))
  var cloud=Vector3(116*sin(a),rng.randf_range(22,54),116*cos(a))
  for j in range(3):stamp("rock","fff8e9",cloud+Vector3(j*6,rng.randf_range(-3,3),0),Vector3(21,6,12))
 if biome==3:
  city()
  flush()
  return
 if preview:
  stamp("drum",rock[biome],Vector3(0,-1.04,0),Vector3(19,2,19))
  stamp("drum",["53a86b","c66839","94bccf"][biome],Vector3(0,-.13,0),Vector3(19,.27,19))
  stamp("drum","343450",Vector3(0,.095,0),Vector3(3.64,.32,3.64))
  stamp("drum","ffc951",Vector3(0,.277,0),Vector3(3.53,.061,3.53))
  stamp("drum","646484",Vector3(0,.357,0),Vector3(3.35,.116,3.35))
  for i in range(10):
   var a=i*2.4
   var q=Vector3(sin(a)*rng.randf_range(13,48),rng.randf_range(-10,-2),-rng.randf_range(19,45))
   stamp("isle",rock[biome],q+Vector3.DOWN*5,Vector3(16,10,16))
   stamp("drum",leaves[biome],q,Vector3(16,.6,16))
   if i%4==0:arch(q,.72)
   else:tree(q,4)
  if biome==0:mill(Vector3(-11,-6,-15),1.17)
  else:arch(Vector3(-9,-4,-16),1.14)
  tree(Vector3(5,0,-6),3.4)
  spire(Vector3(2.77,0,-2.04),2.33)
  spire(Vector3(-3.2,0,-1.3),1.44)
 else:
  terrain()
  if biome==0:
   for loc in [Vector2(-13,-37),Vector2(74,32),Vector2(-99,49),Vector2(81,-90)]:mill(point(loc.x,loc.y,-.3),1.49)
  for i in range(148):
   var a=i*TAU/148
   var x=sin(a)*radius
   var z=cos(a)*radius
   stamp("rock",rock[biome],point(x,z,-2),Vector3(11,6,11))
   if i%3==0:spire(point(x,z),3.3)
  for i in range(17):
   var a=TAU*i/17+.23+biome*1.17
   var r=radius*rng.randf_range(.26,.92)
   var p=point(r*sin(a),r*cos(a))
   if biome==1 and i%3!=0:
    for j in range(3):
     var ht=rng.randf_range(8,16)
     var q=p+Vector3((j-1)*5,0,j*1.2)
     stamp("stump","8a403e",q+Vector3.UP*(ht*.46-1.8),Vector3(6,ht,5))
     stamp("box","c96842",q+Vector3.UP*(ht*.96-1.44),Vector3(5.33,1.6,5.28),.05,.19)
     stamp("stump","ed9253",q+Vector3.UP*(ht*.96-.49),Vector3(5.29,.51,5.27))
   elif biome==2 and i%3!=0:
    for j in [-1,0,1]:
     stamp("shard","5f8ac5",p+Vector3(j*3.9,4,0),Vector3(4.8,18.0-abs(j)*5,4.8),-j*.31)
     stamp("shard","97ebff",p+Vector3(j*3.9,7,0),Vector3(3.9,16.0-abs(j)*6,3.9),-j*.31)
   else:arch(p-Vector3.UP,1.38)
  for i in range(560 if biome==0 else 390):
   var a=rng.randf()*TAU
   var r=rng.randf_range(18,radius)
   var p=point(r*sin(a),r*cos(a))
   var near_beacon=false
   for beacon in [Vector2(0,-24),Vector2(21,-38),Vector2(-3,-55),Vector2(-24,-38)]:
    for turn in range(4):
     if Vector2(p.x,p.z).distance_to(beacon.rotated(turn*PI*.5))<6.5:near_beacon=true
   if near_beacon:
    if i%4==0 or i%3!=0:rng.randf()
    continue
   if i%4==0:spire(p,rng.randf_range(.92,3.75))
   elif i%3==0:stamp("rock",rock[biome],p,Vector3(1.9,1.6,1.59))
   else:tree(p,rng.randf_range(1.4,3.95))
 for i in range(200 if preview else 4200):
  var a=rng.randf()*TAU
  var r=rng.randf_range(2.08,8.8) if preview else sqrt(rng.randf())*radius
  var p=point(r*sin(a),r*cos(a))
  if preview:p.y=0
  var s=rng.randf_range(.13,.48)
  for j in [-1,1]:
   stamp("tip",leaves[biome] if j==1 else ["b3d959","f3a549","eaffff"][biome],p+Vector3(j*s*.12,s*.345,0),Vector3(.137,s,.12),-.34*j)
  if i%5==0:stamp("rock","ffcd45" if i%2 else "fff2dc",p+Vector3.UP*s*.82,Vector3(.19,.145,.189))
 meadow()
 flush()


# Hide only the instances between the local avatar and its chase camera.
func clear_view(eye,look):
 for a in decor:
  a[0].set_instance_transform(a[1],a[2])
 decor.clear()
 var dir=eye-look
 var length2=maxf(.01,dir.length_squared())
 var grid=Vector2i(floor(look.x/14),floor(look.z/14))
 for x in range(grid.x-1,grid.x+2):
  for z in range(grid.y-1,grid.y+2):
   for a in hidden_items.get(Vector2i(x,z),[]):
    var v=a[2].origin-look
    var t=clampf(dir.dot(v)/length2,0,1)
    var gap=v-dir*t
    if abs(gap.y)<a[4] and Vector2(gap.x,gap.z).length()<a[3]:
     var tr=a[2]
     tr.origin.y-=300
     a[0].set_instance_transform(a[1],tr)
     decor.append(a)

