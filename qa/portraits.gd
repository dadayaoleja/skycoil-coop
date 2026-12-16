extends SceneTree
func _init():
 call_deferred("bake")
func bake():
 root.content_scale_size=Vector2i(192,192)
 root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
 root.size=Vector2i(192,192)
 root.transparent_bg=true
 var sun=DirectionalLight3D.new()
 sun.rotation_degrees=Vector3(-42,-23,0)
 sun.light_energy=.77
 root.add_child(sun)
 var env=WorldEnvironment.new()
 env.environment=Environment.new()
 env.environment.background_mode=Environment.BG_COLOR
 env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.environment.ambient_light_color=Color("cbd9ff")
 env.environment.ambient_light_energy=.48
 root.add_child(env)
 var camera=Camera3D.new()
 camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 camera.size=1.91
 root.add_child(camera)
 var paint=load("res://paint.gd").new()
 for i in range(7):
  var model=load("res://assets/hero%d.glb"%i).instantiate()
  root.add_child(model)
  paint.dress(model,true)
  var h=[2.19,2.18,2.16,2.22,2.19,2.12,2.36][i]
  camera.position=Vector3(0,h+.67,5)
  camera.look_at(Vector3.UP*h)
  camera.size=2.28 if i==1 or i==2 else 1.89
  model.rotation.y=-.23
  await process_frame
  await RenderingServer.frame_post_draw
  var img=root.get_texture().get_image()
  img.resize(96,96,Image.INTERPOLATE_BILINEAR)
  img.save_png("res://assets/face%d.png"%i)
  model.queue_free()
 quit()
