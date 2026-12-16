extends RefCounted

const TOON=preload("res://pigment.gdshader")
const INK=preload("res://ink.gdshader")
var library={}

func dress(model,heroes):
 var parts=[]
 for node in model.get_children():
  if not node is MeshInstance3D:continue
  var source=node.mesh.surface_get_material(0)
  if not source or not source.albedo_texture:continue
  var atlas=source.albedo_texture
  if not library.has(atlas):
   var dye=ShaderMaterial.new()
   dye.shader=TOON
   dye.set_shader_parameter("atlas",atlas)
   var edge=ShaderMaterial.new()
   edge.shader=INK
   dye.next_pass=edge
   var flash=dye.duplicate()
   flash.set_shader_parameter("struck",1.0)
   library[atlas]=[dye,flash]
  node.material_override=library[atlas][0]
  if not heroes:parts.append([node,library[atlas]])
 model.set_meta("coats",parts)

func flash(model,value):
 if model.get_meta("flash",false)==value:return
 model.set_meta("flash",value)
 for a in model.get_meta("coats",[]):a[0].material_override=a[1][int(value)]
