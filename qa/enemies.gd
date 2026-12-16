extends SceneTree
var scene
var file
func _init():
 call_deferred("studio")
func studio():
 var opts=OS.get_cmdline_user_args()
 file=opts[0]
 var ids=opts[1]
 var angle=float(opts[2])
 root.size=Vector2i(1400,650)
 scene=Node3D.new()
 root.add_child(scene)
 var camera=Camera3D.new()
 camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 camera.size=4.85
 scene.add_child(camera)
 camera.position=Vector3(0,3.75,13)
 camera.look_at(Vector3(0,1.43,0))
 var world=WorldEnvironment.new()
 var env=Environment.new()
 world.environment=env
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("18223a")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("c4d4ff")
 env.ambient_light_energy=.52
 scene.add_child(world)
 var sun=DirectionalLight3D.new()
 sun.rotation_degrees=Vector3(-40,-36,0)
 sun.light_energy=.6
 sun.shadow_enabled=true
 scene.add_child(sun)
 var side=DirectionalLight3D.new()
 side.rotation_degrees=Vector3(-28,131,0)
 side.light_color=Color("9acbff")
 side.light_energy=.69
 scene.add_child(side)
 var font=load("res://assets/russo.ttf")
 for i in range(ids.length()):
  var n=int(ids[i])
  var col=Color(["ff882f","56d4ff","aff056","ac7bff","36fadc","ffa53d","1eeab2"][n])
  var model=load("res://assets/mob%d.glb"%n).instantiate()
  scene.add_child(model)
  model.position.x=(i-1)*2.84
  model.rotation.y=angle-i*.1;model.scale=Vector3.ONE*.95
  for j in range(2):
   var base=MeshInstance3D.new()
   var mesh=CylinderMesh.new()
   mesh.top_radius=1.18;mesh.bottom_radius=1.18;mesh.height=.08
   base.mesh=mesh
   var m=StandardMaterial3D.new()
   m.albedo_color=Color("324366") if j==0 else col
   base.material_override=m
   base.position=Vector3(model.position.x,-.046-j*.08,0)
   scene.add_child(base)
  var caption=Label.new()
  caption.text=["ШЛЯПНИК","ТАРАН","ЛЕТУН","КРАСНЫЙ ЦАРЬ","ЛЕДЯНОЙ ШИП","ОКО БЕЗДНЫ"][n]
  caption.add_theme_font_override("font",font)
  caption.add_theme_font_size_override("font_size",28)
  caption.add_theme_color_override("font_color",col)
  caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
  caption.size=Vector2(404,51);caption.position=Vector2(438+(i-1)*407,636)
  root.add_child(caption)
 await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(file)
 quit()

