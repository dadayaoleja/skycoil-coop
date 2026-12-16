extends RefCounted
var tex
func make(texture):
 tex=texture
 var root=Node3D.new()
 var modern=tex.get_height()==64
 for a in [
  ["body",0,12,6,8,12,4,16,16,16,32],
  ["head",0,24,4,8,8,8,0,0,32,0],
  ["legL",-2,12,-6,4,12,4,0,16,0,32],
  ["legR",2,12,-6,4,12,4,16 if modern else 0,48 if modern else 16,0,48],
  ["armL",-6,23,-5,4,12,4,40,16,40,32],
  ["armR",6,23,-5,4,12,4,32 if modern else 40,48 if modern else 16,48,48]]:
  var part=Node3D.new()
  part.name=a[0]
  root.add_child(part)
  part.position=Vector3(a[1],a[2],0)*.094
  for layer in range(2 if modern or a[0]=="head" else 1):
   var m=cube(a[4],a[5],a[6],a[7+2*layer],a[8+2*layer],layer)
   m.position.y=a[3]*.094
   part.add_child(m)
 return root
func cube(w,h,d,u,v,layer):
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var x=Vector3.RIGHT*(w+layer*.55)*.047
 var y=Vector3.UP*(h+layer*.55)*.047
 var z=Vector3.BACK*(d+layer*.55)*.047
 for f in [[z,x,y,d,d,w,h],[-z,-x,y,2*d+w,d,w,h],[-x,z,y,0,d,d,h],[x,-z,y,d+w,d,d,h],[y,x,-z,d,0,w,d],[-y,x,z,d+w,0,w,d]]:
  for q in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(0,1)]:
   st.set_normal(f[0].normalized())
   st.set_uv(Vector2(u+f[3]+q.x*f[5],v+f[4]+q.y*f[6])/Vector2(64,tex.get_height()))
   st.add_vertex(f[0]+f[1]*(2*q.x-1)+f[2]*(1-2*q.y))
 var m=MeshInstance3D.new()
 m.mesh=st.commit()
 var mat=StandardMaterial3D.new()
 mat.albedo_texture=tex
 mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
 if layer:mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
 m.material_override=mat
 return m
