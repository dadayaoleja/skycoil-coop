extends Node3D
const Land=preload("res://land.gd")
const Hud=preload("res://hud.gd")
const ENDPOINT="wss://play.elycraft.ru:8443/native10"
var paint=preload("res://paint.gd").new()
var cam=Camera3D.new()
var hud=Hud.new()
var phase="home"
var weapon=0
var mapid=0
var career=preload("res://career.gd").new()
var page="main"
var expedition=true
var endless=false
var tier=0
var options=[4,8,72,2,1,1,0]
var saved_at=0
var skin_tex
var skin_dialog
var chain_time=0.0
var chain_count=0
var hero=0
var world
var figure
var arena
var me={}
var state={}
var seat={}
var pause=false
var muted=false
var sense=4
var yaw=0.0
var pitch=.39
var clock=0.0
var ws
var pending={}
var next_try=0
var dial_time=0
var last_send=0
var held=0
var zoom=0.0
var recoil=0.0
var confirm=0.0
var aim_target=false
var focus=true
var people={}
var mobs={}
var course=[]
var portals=[]
var gems=[]
var pair_until=0
var pair_list=[]
var mix_timer=0.0
var mix_id=-1
var bank=0.0
var sites=[]
var lines=[]
var wards=[]
var hazards=[]
var numbers=[]
var models=[]
var enemies=[]
var preview_angle=0.0
var session=ConfigFile.new()
var sounds={}
var args=OS.get_cmdline_user_args()
var qa=false
var qa_elapsed=0.0
var qa_file=""
var qa_starts=false
var qa_capture=false
var qa_frames=0

func _ready():
 Engine.max_fps=120
 for i in range(7):models.append(load("res://assets/hero%d.glb"%i))
 for i in range(9):enemies.append(load("res://assets/mob%d.glb"%i))
 add_child(cam)
 cam.current=true
 cam.far=620
 add_child(hud)
 if session.load("user://prefs.cfg")==OK:
  hero=clampi(int(session.get_value("prefs","hero",0)),0,6)
  mapid=clampi(int(session.get_value("prefs","map",0)),0,3)
  weapon=clampi(int(session.get_value("prefs","weapon",0)),0,7)
  hud.nickname.text=str(session.get_value("prefs","name",hud.nickname.text))
  sense=clampi(int(session.get_value("prefs","sense",4)),1,10)
  muted=session.get_value("prefs","mute",false)
 if args.has("--qa"):
  qa=true
  career.path=""
  page=arg("--page","main")
  Engine.max_fps=30
  hero=int(arg("--hero","0"))
  mapid=int(arg("--map","0"))
  weapon=int(arg("--weapon",str(hero)))
  qa_file=arg("--out","")
  if args.has("--endless"):endless=true
  if args.has("--play"):hud.nickname.text=hud.NAMES[hero].capitalize()
  hud.code.text=arg("--code","")
  preview_angle=float(arg("--angle","0"))
 career.read()
 if not qa:
  options=session.get_value("prefs","options",options)
  endless=session.get_value("prefs","endless",false)
  expedition=session.get_value("prefs","long",true)
  tier=clampi(session.get_value("prefs","tier",0),0,career.stats.tier)
  if FileAccess.file_exists("user://avatar.png"):load_skin("user://avatar.png")
 apply_options()
 preview()
 if qa and args.has("--play"):dial(hud.code.text)

func arg(key,fallback):
 var idx=args.find(key)
 return args[idx+1] if idx>=0 and idx+1<args.size() else fallback

func save_settings():
 if qa:return
 for k in {"name":hud.nickname.text,"hero":hero,"weapon":weapon,"map":mapid,"sense":sense,"mute":muted}.keys():
  session.set_value("prefs",k,{"name":hud.nickname.text,"hero":hero,"weapon":weapon,"map":mapid,"sense":sense,"mute":muted}[k])
 session.set_value("prefs","options",options)
 session.set_value("prefs","endless",endless)
 session.set_value("prefs","long",expedition)
 session.set_value("prefs","tier",tier)
 session.save("user://prefs.cfg")

func apply_options():
 sense=int(options[0])
 if qa:return
 Engine.max_fps=[60,90,120,165,240][options[3]]
 var mode=Window.MODE_FULLSCREEN if options[6] else Window.MODE_WINDOWED
 if get_window().mode!=mode:get_window().mode=mode
 if is_instance_valid(world) and world.light:world.light.shadow_enabled=bool(options[4])

func send_build():
 if phase=="lobby":send({"t":"profile","build":career.loadout(hero,weapon)})

func persist():
 if not career.save():hud.flash("Не удалось записать прогресс")

func clear_world():
 if is_instance_valid(world):
  remove_child(world)
  world.queue_free()
 if is_instance_valid(arena):arena.queue_free()
 people.clear()
 mobs.clear()
 gems.clear()
 course.clear()
 portals.clear()
 mix_timer=0.0
 bank=0.0
 sites.clear()
 lines.clear()
 wards.clear()
 hazards.clear()
 numbers.clear()
 arena=Node3D.new()
 add_child(arena)
 world=Land.new()
 add_child(world)
 figure=null

func preview():
 clear_world()
 world.build(mapid,true)
 apply_options()
 cam.fov=37
 cam.position=Vector3(-1.89,2.53,7.55)
 cam.look_at(Vector3(-1.89,.959,0))
 put_hero()

func put_hero():
 if is_instance_valid(figure):figure.queue_free()
 figure=avatar(hero,true)
 arena.add_child(figure)
 figure.position=Vector3(0,.424,0)
 figure.scale=Vector3.ONE*.81

func pose(actor,phase_time,speed,lift,lean,landing,aiming,slide,flight,twist,kick,dt):
 var head=actor.get_node_or_null("head")
 if not head:return
 var blend=1.0-exp(-dt*16.0)
 var breath=sin(clock*2.9)
 var idle=(1.0-speed)*(0.0 if flight or aiming else 1.0)
 var pitch_angle=.11*lift-.16*landing+.24*slide-.12*kick+.038*breath*idle
 var yaw_angle=.23*sin(clock*1.55)*idle+.11*sin(phase_time)*speed-.54*lean
 var rot=Vector3(pitch_angle,yaw_angle,-lean*.64+.036*idle*cos(clock*2.2))
 head.rotation=head.rotation.lerp(rot,blend)
 var charm=actor.get_node_or_null("charm")
 if charm:
  charm.rotation=head.rotation+Vector3(.11*speed*sin(phase_time*2.0)+.12*landing,.06*sin(clock*4),.056*sin(clock*3.9)+lean*.33)
 var kit=actor.get_node_or_null("kit")
 if kit:kit.rotation=head.rotation
 for suffix in ["L","R"]:
  var arm=actor.get_node("arm"+suffix)
  var fore=arm.get_node("fore"+suffix)
  var sign_side=1.0 if suffix=="R" else -1.0
  var swing=sin(phase_time)*sign_side
  var flex=.18+idle*.075*breath+speed*(.48+.23*swing)
  var spread=.11+.043*breath*idle+.14*speed+.8*twist
  if flight:
   flex=.38+.3*lift
   spread+=.29-.23*lift
  if slide>.01:spread+=.5*slide
  if aiming:
   spread=.09
   flex=.42 if suffix=="L" else .71
  if suffix=="L" and actor.has_node("Emitter"):
   flex=.38+.24*kick
   spread*=.36
  arm.rotation.z=lerpf(arm.rotation.z,sign_side*spread,blend)
  fore.rotation.x=lerpf(fore.rotation.x,-flex,blend)
  fore.rotation.z=lerpf(fore.rotation.z,-sign_side*(.08+.24*float(aiming)),blend)
 var tail=actor.get_node_or_null("tail")
 if tail:
  tail.rotation.x=.14*sin(clock*4.6)-.21*lift+.23*speed
  tail.rotation.z=.13*cos(phase_time*.5)+lean*.67
 var scarf=actor.get_node_or_null("scarf")
 if scarf:
  scarf.rotation.x=.095*sin(clock*6.1)+speed*(.45+.14*sin(clock*15.0))+.19*lift
  scarf.rotation.y=.14*sin(clock*4.4)+lean*.79
  scarf.rotation.z=.16*cos(clock*5.8)+.3*twist

func footfall(pos,dir,amount):
 if not options[5]:return
 var tint=["e8d8a5","ffb66a","ceffff","d3bbe4"][mapid]
 for i in range(amount):
  var a=TAU*i/amount+randf_range(-.28,.28)
  var drift=Vector3(sin(a),0,cos(a))*randf_range(.24,.79)-dir*.33
  var start=pos+Vector3.UP*.11+drift*.25
  var puff=piece(arena,"rock",tint,start,Vector3.ONE*.08,true)
  var tween=puff.create_tween()
  var size=randf_range(.13,.28)
  tween.tween_property(puff,"scale",Vector3(size,.68*size,size),.075)
  tween.tween_property(puff,"scale",Vector3.ONE*.006,.22)
  var motion=puff.create_tween()
  motion.tween_property(puff,"position",start+drift+Vector3.UP*randf_range(.13,.5),.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
  motion.tween_callback(puff.queue_free)

func animate(actor,pace,moving,air,knocked):
 var stride=sin(pace)*(.78 if moving else .036)
 for name in ["legL","legR","armL","armR","tail","scarf"]:
  var limb=actor.get_node_or_null(name)
  if not limb:continue
  match name:
   "legL":limb.rotation.x=-.62 if air else stride
   "legR":limb.rotation.x=.64 if air else -stride
   "armL":limb.rotation.x=-stride*.86
   "armR":limb.rotation.x=stride*.86
   "tail":limb.rotation.y=.32*sin(pace*.48)
   "scarf":limb.rotation.x=sin(pace*.52)*.12+(.38 if moving else 0.0)
 actor.rotation.z=1.42 if knocked else 0.0

func command(id):
 beep(530,.088)
 if id.begins_with("page_"):
  page=id.substr(5)
  return
 if id=="skin":
  pick_skin()
  return
 if id=="defaultskin":
  skin_tex=null
  if FileAccess.file_exists("user://avatar.png"):DirAccess.remove_absolute("user://avatar.png")
  put_hero()
  return
 if id.begins_with("buy"):
  if career.buy(int(id.substr(3))):beep(900,.14)
  else:hud.flash("Проверь баланс или сохранение")
  return
 if id=="mode":
  if endless:
   endless=false
   expedition=false
  elif expedition:endless=true
  else:expedition=true
  save_settings()
  return
 if id=="tier":
  tier=(tier+1)%(career.stats.tier+1)
  if not career.stats.tier:hud.flash("Пройди экспедицию, чтобы открыть сложность")
  save_settings()
  return
 if id.begins_with("opt"):
  var i=int(id.substr(3,1))
  options[i]=clampi(options[i]+(1 if id.ends_with("+") else -1)*[1,1,2,1,1,1,1][i],[1,0,60,0,0,0,0][i],[10,10,94,4,1,1,1][i])
  if i==1:muted=false
  apply_options()
  save_settings()
  return
 if id=="leave":
  if phase=="home":
   save_settings()
   get_tree().quit()
  else:home()
 elif id=="menu":set_menu(true)
 elif id=="resume":set_menu(false)
 elif id=="plus" or id=="minus":
  options[0]=clampi(sense+(1 if id=="plus" else -1),1,10)
  apply_options()
  save_settings()
 elif id=="copy":
  DisplayServer.clipboard_set(seat.code)
  hud.flash("Код комнаты скопирован")
 elif id.begins_with("hero"):
  hero=int(id.substr(4))
  put_hero()
  if phase=="lobby":send({"t":"hero","hero":hero})
  send_build()
 elif id.begins_with("gear"):
  weapon=(weapon+(1 if id=="gear+" else 7))%8
  if phase=="lobby":send({"t":"weapon","weapon":weapon})
  send_build()
  save_settings()
 elif id.begins_with("map"):
  var v=(mapid+(1 if id=="map+" else 3))%4
  if phase=="lobby":send({"t":"map","map":v})
  else:
   mapid=v
   preview()
 elif id=="create" and phase=="home":dial("")
 elif id=="join" and phase=="home":
  var code=hud.code.text.strip_edges().to_upper()
  if code.length()!=6:hud.flash("Введи 6 символов кода")
  else:dial(code)
 elif id in ["start","lobby"]:send({"t":id})
 elif id.begins_with("pick"):send({"t":"pick","index":int(id.substr(4))})

func is_host():
 return not seat.is_empty() and not state.is_empty() and seat.id==state.host

func set_menu(on):
 pause=on
 held=0
 Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if not on and phase=="play" and not qa else Input.MOUSE_MODE_VISIBLE
 if phase=="play":transmit()

func _notification(what):
 if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
  focus=false
  held=0
  if phase=="play" and not qa:set_menu(true)
 elif what==NOTIFICATION_APPLICATION_FOCUS_IN:focus=true
 elif what==NOTIFICATION_WM_CLOSE_REQUEST:
  save_settings()
  persist()

func _input(e):
 if e is InputEventMouseMotion and phase=="play" and not pause and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
  yaw-=e.relative.x*.00069*sense*(1-.44*zoom)
  pitch=clampf(pitch+e.relative.y*.00055*sense*(1-.44*zoom),-.73,1.27)
 if e is InputEventMouseButton and phase=="play" and not pause and e.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
  var mask=64 if e.button_index==MOUSE_BUTTON_LEFT else 128
  if e.pressed:held|=mask
  else:held&=~mask
  transmit()
 if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
  if phase=="play" and not pause:
   if not qa:Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
  elif hud.click(e.position):
   get_viewport().set_input_as_handled()
   hud.nickname.release_focus()
   hud.code.release_focus()
 if not e is InputEventKey or e.echo:return
 var k=e.physical_keycode
 if e.pressed and k==KEY_ESCAPE:
  if phase=="home" and page!="main" and not pause:page="main"
  elif phase=="dial":home()
  else:set_menu(not pause)
  return
 if pause:return
 if hud.nickname.has_focus() or hud.code.has_focus():
  if e.pressed and k==KEY_ENTER:command("join" if hud.code.has_focus() else "create")
  return
 if e.pressed and k==KEY_F11:
  options[6]=1-options[6]
  apply_options()
  save_settings()
 if e.pressed and k==KEY_M:
  muted=not muted
  hud.flash("Звук выключен" if muted else "Звук включён")
  save_settings()
 if phase=="home" and page!="setup":
  if e.pressed and k==KEY_ENTER and page=="main":page="setup"
  if page!="main" or k==KEY_ENTER:return
 if phase in ["lobby","home"] and e.pressed:
  if k in [KEY_A,KEY_LEFT,KEY_D,KEY_RIGHT]:command("hero"+str((hero+(1 if k in [KEY_D,KEY_RIGHT] else 6))%7))
  if k==KEY_ENTER:command("start" if phase=="lobby" else "create")
 if phase!="play":return
 if e.pressed and k>=KEY_1 and k<=KEY_3:
  send({"t":"legacy" if state.draft else "pick","index":k-KEY_1})
  return
 if e.pressed and k==KEY_R:send({"t":"reroll"})
 if e.pressed and k>=KEY_F1 and k<=KEY_F3:send({"t":"vote","index":k-KEY_F1})
 var bit={KEY_B:256,KEY_CTRL:32,KEY_SHIFT:1,KEY_SPACE:2,KEY_Q:4,KEY_E:8,KEY_G:512,KEY_F:16}.get(k,0)
 if bit:
  if e.pressed:held|=bit
  else:held&=~bit
  transmit()

func sight():
 var ray=-cam.global_basis.z
 var eye=cam.global_position
 var best=56.0
 aim_target=false
 for i in range(1,113):
  var q=eye+ray*(i*.5)
  if q.y<world.height(q.x,q.z):
   best=i*.5
   break
 for e in state.enemies:
  if not mobs.has(e[0]):continue
  var k=int(e[1])
  var fac=1.6 if e[11] else (.71 if e[12] else 1.0)
  var v=mobs[e[0]].position+Vector3.UP*([.81,1.2,.46,3.1][k]*fac)-eye
  var d=v.dot(ray)
  if d>0 and d<best and (v-ray*d).length()<[.94,1.43,.95,3.3][k]*fac:
   best=d
   aim_target=true
 return eye+ray*best

func transmit():
 var d=Vector2.ZERO
 if focus and not pause:
  d=Vector2(int(Input.is_physical_key_pressed(KEY_D))-int(Input.is_physical_key_pressed(KEY_A)),int(Input.is_physical_key_pressed(KEY_S))-int(Input.is_physical_key_pressed(KEY_W))).normalized().rotated(-yaw)
 var b=held if focus and not pause else 0
 if qa and phase=="play":
  d=Vector2(0,-1) if state.time>1.8 else Vector2.ZERO
  if mapid==3 and state.time<1.8:d=Vector2(1,-1).normalized()
  b=1 if (.28<state.time and state.time<.47) else (4 if state.time>2.4 else 0)
  if mapid==3 and state.time>.5 and state.time<.69:b=2
  if mapid==3 and state.time>2.05 and state.time<2.24:b|=2
  if args.has("--aim"):
   b|=192
   held=192
  if args.has("--slide") and state.time>2.1:b|=32
  if args.has("--slam"):
   if state.time<.3:b=2
   elif state.time>.53:b=32
  if args.has("--route"):
   d=Vector2(0,-1)
   b=2 if state.time>.68 and state.time<.85 else 0
  if args.has("--leap"):
   d=Vector2(.12,-.98)
   b=2 if (.42<state.time and state.time<.55) or (1.0<state.time and state.time<1.14) else (1 if 1.81<state.time and state.time<1.96 else 0)
  if args.has("--race") and state.baton:
   var route=state.baton
   d=Vector2.ZERO
   b=0
   if route.index<4 and (state.players.size()==1 or me.id==route.index+1):
    var pad=route.pads[int(route.index)]
    d=Vector2(pad.x-me.x,pad.z-me.z).normalized()
   if route.wins>0:
    b=16 if me.id==1 else (512 if me.beacon else 0)
  if args.has("--auto") and me.offer.size():send({"t":"pick","index":0})
 var dir=-cam.global_basis.z
 if phase=="play" and not me.is_empty() and people.has(me.id):
  var origin=world.actor(me.x,me.z,me.y)+Vector3.UP*(.75 if me.slide else 1.31)
  var diff=sight()-origin
  if diff.dot(dir)>.1:dir=diff.normalized()
 send({"t":"input","x":d.x,"z":d.y,"buttons":b,"ax":dir.x,"ay":dir.y,"az":dir.z})
 last_send=Time.get_ticks_msec()

func home():
 if phase=="play":persist()
 page="main"
 send({"t":"leave"})
 if ws:ws.close()
 ws=null
 seat={}
 pending={}
 state={}
 me={}
 phase="home"
 set_menu(false)
 preview()

func dial(code):
 save_settings()
 phase="dial"
 var username=hud.nickname.text.strip_edges()
 if username=="":username="Странник"
 pending={"t":"join","version":10,"endless":endless,"long":expedition,"tier":tier,"build":career.loadout(hero,weapon),"name":username,"hero":hero,"weapon":weapon,"code":code,"map":mapid}
 handshake()

func handshake():
 ws=WebSocketPeer.new()
 ws.inbound_buffer_size=1048576
 ws.outbound_buffer_size=65536
 dial_time=Time.get_ticks_msec()
 var err=ws.connect_to_url(ENDPOINT)
 if err!=OK:
  ws=null
  phase="home"
  hud.flash("Не удалось подключиться")
func send(data):
 if ws and ws.get_ready_state()==WebSocketPeer.STATE_OPEN:
  ws.send_text(JSON.stringify(data))

func poll_socket():
 var now=Time.get_ticks_msec()
 if not ws:
  if not seat.is_empty() and now>=next_try:handshake()
  return
 ws.poll()
 var st=ws.get_ready_state()
 if st==WebSocketPeer.STATE_OPEN:
  if not pending.is_empty():
   send(pending)
   pending={}
  while ws and ws.get_available_packet_count()>0:
   var msg=JSON.parse_string(ws.get_packet().get_string_from_utf8())
   if msg is Dictionary:handle(msg)
  if phase=="play" and now-last_send>49:transmit()
 elif st==WebSocketPeer.STATE_CLOSED or (st==WebSocketPeer.STATE_CONNECTING and now-dial_time>9000):
  ws=null
  if not seat.is_empty():
   pending={"t":"resume","code":seat.code,"key":seat.key}
   next_try=now+1050
   hud.flash("Восстанавливаем соединение…",2)
  else:
   phase="home"
   hud.flash("Сервер недоступен. Проверь подключение.",4)

func handle(msg):
 if msg.t=="error":
  home()
  hud.flash(msg.message)
  return
 if msg.t=="welcome":
  seat=msg
  print("JOINED ",seat.code," ID ",seat.id)
  hud.until=0
  return
 if msg.t!="state" or seat.is_empty():return
 state=msg
 me={}
 for p in state.players:
  if p.id==seat.id:me=p
 if me.is_empty():return
 var changed=phase!=state.phase
 var map_changed=mapid!=int(state.map)
 mapid=int(state.map)
 if changed:
  phase=state.phase
  print("PHASE ",phase," MEMBERS ",state.players.size()," MAP ",mapid)
  set_menu(false)
  if phase=="play":
   pair_until=0
   chain_time=0.0
   career.begin()
   yaw=0.0
   pitch=.24 if mapid==3 else .34
   if qa and args.has("--aim"):pitch=.12
   clear_world()
   world.build(mapid,false)
   apply_options()
   cam.fov=68
   hud.flash("WASD   Бег    /    Пробел ×2   Прыжок    /    Shift   Рывок    /    Q   Умение",4.5)
   beep(320,.26)
  elif phase=="lobby":
   page="setup"
   hero=int(me.hero)
   send_build()
   preview()
  else:
   beep(825 if phase=="won" else 115,.66)
 if phase in ["play","won","lost"] and (changed or phase=="play"):
  for alert in career.update(state,me):hud.flash(alert)
  if changed or Time.get_ticks_msec()-saved_at>5000:
   saved_at=Time.get_ticks_msec()
   persist()
 if phase=="lobby" and not changed and map_changed:preview()
 if phase=="play":
  sync_actors()
  for fx in state.fx:event(fx)

func beep(freq,duration,vol=-16):
 if muted or not options[1] or DisplayServer.get_name()=="headless":return
 if not sounds.has(freq):
  var stream=AudioStreamWAV.new()
  stream.format=AudioStreamWAV.FORMAT_16_BITS
  stream.mix_rate=22050
  var data=PackedByteArray()
  var samples=int(22050*duration)
  data.resize(samples*2)
  for i in range(samples):
   var t=i/22050.0
   var a=t*freq*TAU*(1+.32*t/duration)
   data.encode_s16(i*2,int((sin(a)+.26*sin(a*2))*23500*pow(1-t/duration,2)))
  stream.data=data
  sounds[freq]=stream
 var player=AudioStreamPlayer.new()
 add_child(player)
 player.stream=sounds[freq]
 player.volume_db=vol+linear_to_db(options[1]/10.0)
 player.finished.connect(player.queue_free)
 player.play()

func _process(delta):
 clock+=delta
 mix_timer=maxf(0,mix_timer-delta)
 chain_time=maxf(0,chain_time-delta)
 poll_socket()
 if phase in ["home","dial","lobby"] and figure:
  var title=phase=="home" and page=="main"
  var px=-2.82 if title else -1.89
  cam.position=Vector3(px,2.27 if title else 2.53,7.55)
  cam.look_at(Vector3(px,1.69 if title else .959,0))
  figure.rotation.y=-.31+sin(clock*.71)*.195+preview_angle
  figure.position.y=.42+.019*sin(clock*3)
  animate(figure,clock*3,false,false,false)
  pose(figure,clock*3,0.0,0.0,.0,.0,false,.0,false,.0,.0,delta)
  figure.scale.y=.81+.009*sin(clock*2.9)
  figure.get_node("armR").rotation.x=-.19-.09*sin(clock*2.9)
 elif phase=="play" and not me.is_empty():
  render_battle(delta)
 if qa:run_qa(delta)

func run_qa(delta):
 qa_elapsed+=delta
 qa_frames+=1
 if args.has("--play"):
  if phase=="lobby" and is_host() and not qa_starts and state.players.size()>=int(arg("--members","1")):
   qa_starts=true
   send({"t":"start"})
  if phase=="play" and state.time>float(arg("--time","3")) and not qa_capture:
   print("RAID ",state.scout," SEAL ",state.seal," DRAFT ",state.draft)
   print("FLOW ",state.reactions," GATES ",me.flights," DUETS ",state.duets)
   print("EXPEDITION ",state.long," LINKS ",state.bonds)
   print("QA PLAY ",state.players.size()," POS ",me.x," ",me.z," HP ",me.hp)
   capture()
  if qa_elapsed>25 and not qa_capture:
   print("QA FAIL ",phase)
   get_tree().quit(2)
 elif qa_frames>14 and not qa_capture:
  capture()

func capture():
 qa_capture=true
 if DisplayServer.get_name()!="headless" and qa_file!="":
  await RenderingServer.frame_post_draw
  get_viewport().get_texture().get_image().save_png(qa_file)
  for i in range(7):
   if not OS.has_feature("editor"):break
   var svg="res://assets/badge%d.svg"%i
   var png=hud.badges[i].get_image().save_png_to_buffer()
   print("SVG ",i," ",FileAccess.get_file_as_bytes(svg).size()," / ",png.size())
 send({"t":"leave"})
 if ws:ws.poll()
 await get_tree().create_timer(.1).timeout
 get_tree().quit()

func piece(parent,kind,c,p,sz,bright=false):
 var obj=MeshInstance3D.new()
 obj.mesh=world.shape(kind)
 obj.material_override=world.surface(c,bright)
 obj.position=p
 obj.scale=sz
 obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(obj)
 return obj

func halo(parent,pos,r,c,weight=.07):
 var obj=MeshInstance3D.new()
 var mesh=TorusMesh.new()
 mesh.inner_radius=max(.01,r-weight)
 mesh.outer_radius=r
 mesh.rings=42
 mesh.ring_segments=5
 obj.mesh=mesh
 obj.material_override=world.surface(c,true)
 parent.add_child(obj)
 obj.position=pos
 obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 return obj

func attach_beam(m,a,b,w):
 var vec=b-a
 m.position=(a+b)*.5
 m.visible=vec.length()>.02
 if not m.visible:return
 m.basis=Basis(Quaternion(Vector3.UP,vec.normalized())).scaled_local(Vector3(w,vec.length(),w))

func beam(a,b,c,w,life):
 var obj=piece(arena,"stump",c,a,Vector3.ONE,true)
 attach_beam(obj,a,b,w)
 var tween=obj.create_tween()
 tween.tween_property(obj,"scale:x",.002,life)
 tween.parallel().tween_property(obj,"scale:z",.002,life)
 tween.tween_callback(obj.queue_free)

func wave(pos,r,c,duration):
 var o=halo(arena,pos,1,c,.046)
 o.scale=Vector3.ONE*.25
 var tween=o.create_tween()
 tween.tween_property(o,"scale",Vector3(r,1,r),duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
 tween.tween_callback(o.queue_free)

func sparks(pos,c,count):
 if not options[5]:return
 for i in range(count):
  var m=piece(arena,"box",c,pos,Vector3.ONE*randf_range(.065,.19),true)
  var v=Vector3(randf_range(-1.5,1.5),randf_range(.31,1.86),randf_range(-1.5,1.5))
  var t=m.create_tween()
  t.tween_property(m,"position",pos+v,.33).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
  t.parallel().tween_property(m,"rotation",v*3,.35)
  t.parallel().tween_property(m,"scale",Vector3.ONE*.01,.39)
  t.tween_callback(m.queue_free)

func event(f):
 match f[0]:
  "rally":
   var a=world.point(f[3],f[4],1.0)
   var b=world.point(f[5],f[6],1.0)
   beam(a,b,"ff78db",.28,.32)
   wave(b,3.3,"87fffa",.41)
   sparks(b,"fff987",14)
   if people.has(f[1]):people[f[1]].position=b-Vector3.UP
   if me.id in [f[1],f[2]]:hud.flash("ПОДМОГА    /    ЩИТ",1.1)
   if qa:print("RALLY ",f[1]," ",f[2])
  "baton":
   var spot=world.point(f[3],f[4],.9)
   wave(spot,5,"ff5ef7",.49)
   sparks(spot,"ffbd26",17)
   beep(412+int(f[2])*86,.38)
   hud.flash("ЭСТАФЕТА    /    +40 ЗОЛОТА    •    ЗАМЕНА    •    ЯРОСТЬ" if f[2]==4 else "ФАКЕЛ   %d / 4    •    СЛЕДУЮЩИЙ!"%f[2],1.65)
   if qa:print("BATON ",f[2])
  "resetRoute":hud.flash("Время вышло    /    Вернитесь к первому факелу",1.8)
  "crack":
   var center=world.point(f[1],f[2],1.5)
   wave(center,4.5,"66ffff",.43)
   sparks(center,"ffce52",12)
   hud.flash("БРОНЯ РАЗБИТА    /    3 с заморозки")
  "mix":
   var k=int(f[1])
   var v=world.point(f[2],f[3],1.05)
   var hue=hud.MIX_COLOR[k]
   wave(v,5.4,hue,.34)
   for id in [f[4],f[5]]:
    if people.has(id):beam(people[id].position+Vector3.UP,v,hue,.105,.28)
   sparks(v,hue,8)
   if me.id in [f[4],f[5]]:
    mix_timer=1.65
    mix_id=k
    beep(540+k*52,.12,-23)
  "gate":
   if me.id==f[1]:
    hud.flash(("ЭСТАФЕТА" if f[2]>7 else "КОЛЬЦО")+"   +%d золота"%f[2],1.4)
    beep(930,.18)
  "wake":
   if people.has(f[1]) and people.has(f[2]):
    beam(people[f[1]].position+Vector3.UP,people[f[2]].position+Vector3.UP,"83ffed",.16,.32)
  "duet":
   var start=world.point(f[1],f[2],.5)
   var end=world.point(f[3],f[4],.5)
   beam(start,end,"ff9449",.57,.46)
   wave((start+end)*.5,13,"ffcc42",.52)
   hud.flash("ДВОЙНОЙ ОБВАЛ   •   ЩИТ И СБРОС",1.7)
  "pulse":
   if not people.has(f[1]):return
   var a=people[f[1]].get_node("Emitter/Orb").global_position
   var b=Vector3(f[2],f[3],f[4])
   beam(a,b,"53eaff",.122,.145)
   beam(a,b,"ffffff",.069,.087)
   sparks(a,"95ffff",4)
   sparks(b,"ffe87b" if f[5] else "64dbff",5)
   if f[1]==me.id:
    recoil=1.0
    beep(184,.1,-22)
    if qa:print("QA pulse ",f[5])
    if f[5]:
     confirm=.18
     numbers.append([b+Vector3.UP*.52,int(f[5]),0.0])
  "cast":
   var k=int(f[2])
   var c=hud.TINT[k]
   var a=world.point(f[4],f[5],1.2)
   if people.has(f[1]) and k!=3:a=people[f[1]].position+Vector3.UP*1.34
   var b=world.point(f[6],f[7],.86)
   if k in [2,6]:b=a
   if k==0:a=b+Vector3(3,11,2)
   if k==3:
    var mid=(a+b)*.5+Vector3.UP
    beam(a,mid,c,.16,.21)
    beam(mid,b,c,.16,.21)
   elif a.distance_to(b)>.2:beam(a,b,c,.11+f[3]*.042,.19)
   if f[8]>.5:wave(b,f[8],c,.38)
   sparks(b,c,6)
  "elite":hud.flash("ЭЛИТА   /   Ищи золотой венец")
  "slain":hud.flash("Элита повержена!")
  "talent":hud.flash("ОТРЯД   +   "+hud.TEAM[int(f[1])]+"   "+str(int(f[2])))
  "resonate":wave(world.point(f[1],f[2],.7),2.5,"ffec64",.24)
  "equip":
   if f[1]==me.id:hud.flash(hud.PERKS[int(f[2])+9]+"   "+("ЭВОЛЮЦИЯ" if f[3]>=4 else str(int(f[3]))))
  "shot":
   if not people.has(f[1]):return
   var a=people[f[1]].position+Vector3.UP*1.32
   var b=world.point(f[2],f[3],[.81,1.2,2.2,3.1][int(f[6])])
   var c=hud.HUES[int(f[4])]
   beam(a,b,c,.126,.136)
   if f[1]==me.id:
    numbers.append([b+Vector3.UP*.5,int(f[5]),0.0])
    beep(390,.082,-29)
    sparks(b,c,3)
  "up":
   hud.flash("УРОВЕНЬ ПОВЫШЕН   /   Выбери усиление   1  2  3")
   beep(760,.31)
  "arc":
   var a=world.point(f[1],f[2],1.1)
   var b=world.point(f[3],f[4],1.1)
   beam(a,b,"fff674",1.06,.49)
   wave((a+b)*.5,6,"ffcd51",.45)
   hud.flash("КОМАНДНЫЙ РАЗРЯД!",1.46)
   beep(176,.31)
  "pop":sparks(world.point(f[1],f[2],.73),"ffcc7d",5)
  "skill":
   wave(world.point(f[1],f[2],.63),12,hud.HUES[int(f[3])],.49)
   beep(248,.29)
  "blast":wave(world.point(f[1],f[2],.53),f[3],"ff5459",.2)
  "trade":
   if f[1]==me.id:
    hud.flash("КУПЛЕНО    "+hud.ITEMS[int(f[2])])
    beep(792,.23)
  "relay":
   hud.flash("ЭСТАФЕТА   /   Разгон и заряд отряда")
  "bounce":
   if f[1]==me.id:hud.flash("ПРЫЖОК НА ВОЛНЕ")
  "slam":
   var hit=world.point(f[2],f[3],.16)
   wave(hit,f[4],"fff154",.38)
   wave(hit+Vector3.UP*.22,f[4]*.83,"ff6735",.51)
   sparks(hit,"ffec54",17)
   beep(99,.25)
  "spring":
   if f[1]==me.id:beep(480,.42)
  "loot":
   hud.flash("СУНДУК   /   "+hud.PERKS[int(f[1])]+" для всего отряда")
   beep(901,.38)
  "shrine":
   hud.flash("СВЯТИЛИЩЕ   /   Отряд восстановлен!   +15 ОЗ")
   beep(670,.64)
  "stage":hud.flash("ЭТАП %d   /   Сундуки и святилища восстановлены"%f[1])
  "rank":
   hud.flash("СЫГРАННОСТЬ   /   "+["","РАДИУС","ИМПУЛЬС","РИТМ"][int(f[1])])
   beep(1020,.45)
  "pair":
   if qa:print("HERO PAIR ",f[3])
   if seat.id==f[1] or seat.id==f[2]:
    if Time.get_ticks_msec()>pair_until:pair_list.clear()
    pair_until=Time.get_ticks_msec()+3000
    if not pair_list.has(int(f[3])):pair_list.append(int(f[3]))
    if people.has(f[1]) and people.has(f[2]):
     beam(people[f[1]].position+Vector3.UP,people[f[2]].position+Vector3.UP,"ffcf42",.32,.19)
  "fusion":
   chain_count=int(f[2])
   chain_time=2.25
   if qa:print("FUSION x",f[2])
   if f[2]==4:
    for a in people.values():
     var start=a.position+Vector3.UP*.3
     wave(start,7.5,"ffdc35",.67)
     beam(start,start+Vector3.UP*16,"fff878",.38,.62)
     sparks(start,"59ffdf",9)
   hud.flash("СВЯЗКА ×%d"%f[2]+("   ЛЕЧЕНИЕ" if f[3] else "")+("   ЗАРЯД" if f[4] else "")+("   УРОН" if f[5] else ""))
   if people.has(f[1]):wave(people[f[1]].position,18,"64fff5",.69)
   beep(780,.28)
  "boss":hud.flash(hud.BOSSES[int(state.cleared)%3])
  "scout":hud.flash(hud.WARDENS[int(f[1])])
  "legacy":hud.flash("ОТРЯД    /    "+hud.GIFTS[int(f[1])]+"   +"+str(int(f[2])),3.5)
  "seal","pass":beep(540,.16)
  "break":
   hud.flash("ЩИТ РАЗБИТ    /    Бейте босса!    8 сек.",2)
   beep(950,.45)
   for v in people.values():wave(v.position,5,"62ffe4",.52)
  "ping":beep(830,.28)
  "save":
   hud.flash("Союзник вернулся в бой")
   beep(550,.6)
  "ouch":
   if f[1]==me.id:
    hud.hurt=1
    beep(113,.19,-14)

func objective(a):
 var o=Node3D.new()
 arena.add_child(o)
 o.position=world.point(a[1],a[2],.1)
 if a[0]==0:
  piece(o,"box","7e3727",Vector3(0,.45,0),Vector3(1.54,.86,1))
  piece(o,"box","de6a28",Vector3(0,.96,0),Vector3(1.61,.36,1.07))
  for x in [-.56,.56]:piece(o,"box","ffca46",Vector3(x,.59,0),Vector3(.151,1.2,1.12))
  for y in [.13,.65]:
   piece(o,"box","343450",Vector3(0,y,0),Vector3(1.59,.086,1.065))
  piece(o,"box","fff699",Vector3(0,.78,0),Vector3(.38,.47,1.17),true)
  piece(o,"box","343450",Vector3(0,.78,0),Vector3(.18,.18,1.19)).rotation.z=.785
  for side in [-1,1]:
   piece(o,"box","ffca46",Vector3(side*.33,1.14,0),Vector3(.061,.087,1.02))
  var token=piece(o,"box","ffdb53",Vector3(0,2.42,0),Vector3.ONE*.48,true)
  token.rotation.z=.785
  token.name="Token"
  halo(o,Vector3.ZERO,2.3,"ffcf45")
 elif a[0]==3:
  var k=int(a[5])
  piece(o,"box","7e3727",Vector3(0,.59,0),Vector3(3,1.18,1.44))
  for sign_x in [-1,1]:
   piece(o,"box","583641",Vector3(sign_x*1.28,1.72,0),Vector3(.19,3.48,.18))
  for j in range(-3,4):
   var c="fff6c5" if j%2 else "dc3652"
   piece(o,"box",c,Vector3(j*.51,3.22,0),Vector3(.52,.16,2.42)).rotation.x=.19
   piece(o,"box",c,Vector3(j*.51,2.88,1.16),Vector3(.52,.4,.16))
  piece(o,"box","ffc742",Vector3(0,4.03,0),Vector3(.87,.87,.18),true).rotation.z=.785
  piece(o,"box","b34c29",Vector3(0,4.03,0),Vector3(.39,.39,.25)).rotation.z=.785
  var sign_icon=Sprite3D.new()
  sign_icon.texture=hud.gears[k]
  sign_icon.position=Vector3(0,2.01,.31)
  sign_icon.billboard=BaseMaterial3D.BILLBOARD_ENABLED
  o.add_child(sign_icon)
  halo(o,Vector3.UP*.1,3.92,"ff9933",.14)
 elif a[0]==1:
  piece(o,"drum","464562",Vector3(0,.23,0),Vector3(3,.52,3))
  piece(o,"isle","30ebcb",Vector3(0,1.61,0),Vector3(1.2,1.97,1.2),true)
  piece(o,"tip","92ffec",Vector3(0,3.26,0),Vector3(1.2,1.34,1.2),true)
  piece(o,"stump","84ffe6",Vector3(0,7.4,0),Vector3(.1,8,.1),true)
  halo(o,Vector3.UP*.49,7,"54fcca",.17)
  for i in range(12):
   var p=Vector3(sin(i*TAU/12),0,cos(i*TAU/12))*6.85
   p.y=world.height(p.x+o.position.x,p.z+o.position.z)-o.position.y
   piece(o,"stump","77ffda",p,Vector3(.25,1.25,.25),true)
  halo(o,Vector3.UP*1.1,1.56,"fffbaf",.15).name="Capture"
 else:
  piece(o,"drum","433e6f",Vector3.ZERO,Vector3(4.95,.43,4.95))
  for i in range(3):halo(o,Vector3.UP*(.3+i*.34),2.43-i*.48,"d590ff",.19)
 return o

func make_gate(g):
 var ring=Node3D.new()
 arena.add_child(ring)
 ring.position=world.actor(g[0],g[1],g[2])
 ring.rotation.y=atan2(g[0],g[1])
 var outer=halo(ring,Vector3.ZERO,2.12,"16325c",.24)
 outer.rotation.x=PI*.5
 halo(ring,Vector3.BACK*.029,2.04,"41f7ed",.115).rotation.x=PI*.5
 halo(ring,Vector3.ZERO,2.39,"ffdf43",.11).rotation.x=PI*.5
 ring.get_child(2).name="Bonus"
 var rotor=Node3D.new()
 rotor.name="Rotor"
 ring.add_child(rotor)
 for j in range(8):
  var a=TAU*j/8
  var pos=Vector3(cos(a),sin(a),0)*2.09
  piece(rotor,"box","ffb92d" if j%2==0 else "fff8d1",pos,Vector3(.29,.29,.3),true).rotation.z=a+PI*.25
 return ring

func torch():
 var base=Node3D.new()
 arena.add_child(base)
 halo(base,Vector3.UP*.35,3.6,"ff70d3",.2)
 halo(base,Vector3.UP*.28,3.1,"fff3a0",.086)
 for j in [-1,1]:
  var pos=Vector3(3.25*j,0,0)
  for i in range(4):
   piece(base,"stump","343450" if i%2==0 else "54416a",pos+Vector3.UP*(.55+i),Vector3(1.04,1,1.04))
   piece(base,"drum","ffb727",pos+Vector3.UP*(1+i),Vector3(.96,.13,.96))
  piece(base,"isle","f03e92",pos+Vector3.UP*4.31,Vector3(1.38,.63,1.38),true)
  piece(base,"shard","ffd633",pos+Vector3.UP*5.17,Vector3(.99,1.66,.99),true)
  piece(base,"box","fee593",pos+Vector3.UP*2.68,Vector3(.26,.36,1.01),true).rotation.z=PI*.25
 var jewel=piece(base,"box","ff48b2",Vector3.UP*3.1,Vector3.ONE*1.14,true)
 jewel.name="Jewel"
 jewel.rotation.z=PI*.25
 piece(jewel,"box","fffab1",Vector3.ZERO,Vector3(.59,.59,1.05),true)
 piece(jewel,"box","fffab1",Vector3.ZERO,Vector3(1.05,.59,.59),true)
 return base

func sync_actors():
 var visible_people={}
 for p in state.players:
  if not p.online:continue
  visible_people[p.id]=true
  if not people.has(p.id):
   var actor=avatar(int(p.hero),p.id==me.id)
   arena.add_child(actor)
   actor.position=world.actor(p.x,p.z,p.y)
   actor.scale=Vector3.ONE*.86
   people[p.id]=actor
   var gun=Node3D.new()
   gun.name="Emitter"
   actor.add_child(gun)
   piece(gun,"box","222341",Vector3(0,0,.39),Vector3(.42,.41,.89))
   for j in [-1,1]:
    piece(gun,"box",hud.HUES[int(p.hero)],Vector3(.21*j,.04,.36),Vector3(.1,.28,.71))
    piece(gun,"box","6effff",Vector3(.25*j,.05,.46),Vector3(.04,.071,.31),true)
   for z in [.04,.72,.99]:
    piece(gun,"drum","ffae27" if z<.9 else "383864",Vector3(0,0,z),Vector3(.47,.14,.47)).rotation.x=PI*.5
   piece(gun,"rock","75ffff",Vector3(0,0,1.09),Vector3(.34,.34,.34),true).name="Orb"
   var marker=halo(actor,Vector3.UP*.13,1.26,"ffcf4f",.12)
   marker.name="Target"
   halo(actor,Vector3.UP*.21,1.11,"63feff",.07).name="Guard"
   piece(actor,"stump","fff473",Vector3.UP*3.85,Vector3(.086,7,.086),true).name="Ping"
  var h=people[p.id]
  h.get_node("Target").visible=me.get("target",0)==p.id
  h.get_node("Guard").visible=p.guard>0
  h.get_node("Ping").visible=p.ping>0 or p.hp<=0
 for id in people.keys():
  if not visible_people.has(id):
   people[id].queue_free()
   people.erase(id)
 var live={}
 for e in state.enemies:
  var id=e[0]
  var k=int(e[1])
  live[id]=true
  if not mobs.has(id):
   var actor=enemies[(6 if e[12] else 3)+int(state.cleared)%3 if k==3 else k].instantiate()
   arena.add_child(actor)
   actor.position=world.point(e[2],e[3])
   paint.dress(actor,false)
   mobs[id]=actor
   if e[11]:
    halo(actor,Vector3.UP*2.1,1.05,"ffbd16",.15)
    var armor=Node3D.new()
    actor.add_child(armor)
    armor.name="Armor"
    for j in range(3):
     var part=piece(armor,"box","51f3f7",Vector3(sin(j*TAU/3)*1.17,.81,cos(j*TAU/3)*1.17),Vector3(.78,1.03,.12),true)
     part.rotation.y=j*TAU/3
     piece(part,"box","1b3563",Vector3.ZERO,Vector3(.76,.8,1.1),true)
     piece(part,"box","fff598",Vector3.ZERO,Vector3(.43,.33,1.27),true).rotation.z=.785
   halo(actor,Vector3.UP*.45,.78,"8affff",.12).name="Frost"
   if k==1:piece(actor,"box","ff2438",Vector3(0,.11,3.6),Vector3(.36,.095,7.1),true).name="Charge"
  var o=mobs[id]
  if e[11]:
   var armor=o.get_node("Armor")
   armor.rotation.y=clock*2.8
   for j in range(3):armor.get_child(j).visible=j<e[13]
  paint.flash(o,e[6]>0 and options[5]>0)
  o.get_node("Frost").visible=bool(e[10])
  o.scale=Vector3.ONE*(1.6 if e[11] else (.71 if e[12] else 1.0))*[.92,1.42,.89,3.81][k]*(1.09 if e[6] else 1.0)
  if k==1:o.get_node("Charge").visible=e[7]>.48
 for id in mobs.keys():
  if not live.has(id):
   mobs[id].queue_free()
   mobs.erase(id)
 while gems.size()<state.gems.size():
  var obj=piece(arena,"isle","65fff1",Vector3.ZERO,Vector3(.41,.38,.41),true)
  piece(obj,"tip","a5ffdc",Vector3.UP,Vector3.ONE,true)
  gems.append(obj)
 for i in range(gems.size()):
  gems[i].visible=i<state.gems.size()
  if gems[i].visible:gems[i].position=world.point(state.gems[i][0],state.gems[i][1],.48)
 if state.baton:
  var b=state.baton
  for j in range(b.pads.size()):
   if course.size()<=j:course.append(torch())
   var obj=course[j]
   var pad=b.pads[j]
   obj.position=world.point(pad.x,pad.z)
   obj.visible=j>=b.index and not b.ready
   obj.scale=Vector3.ONE*(1.0 if j==b.index else .48)
   obj.get_node("Jewel").visible=j==b.index
 var seal=state.seal
 for w in wards:w.visible=false
 if seal:
  for i in range(seal.pads.size()):
   var pad=seal.pads[i]
   if wards.size()<=i:
    var w=Node3D.new()
    arena.add_child(w)
    wards.append(w)
    halo(w,Vector3.UP*.23,3.7,"ffe453",.26)
    halo(w,Vector3.UP*.33,3.21,"ff8f30",.11)
    for j in range(12):
     var a=j*TAU/12
     piece(w,"box","ffe260",Vector3(sin(a)*3.47,.44,cos(a)*3.47),Vector3(.22,.8,.22),true)
    piece(w,"rock","ffcb36",Vector3.UP*3.25,Vector3(.81,1.6,.81),true).name="Rune"
    halo(w,Vector3.UP*2.95,1.12,"75ffdc",.13).name="Done"
   var node=wards[i]
   node.visible=seal.mode!=2 or i==seal.index
   node.position=world.point(pad.x,pad.z,.12)
   node.get_node("Done").visible=pad.lit
   node.get_node("Rune").rotation.y=clock*3
   node.get_node("Rune").position.y=3.3+sin(clock*4)*.28
 for i in range(state.gates.size()):
  var g=state.gates[i]
  if portals.size()<=i:portals.append(make_gate(g))
  var ring=portals[i]
  ring.visible=not me.id in g[3]
  if ring.visible:
   ring.get_node("Bonus").visible=g[4]>0
   ring.get_node("Rotor").rotation.z=clock*(1.6 if g[4]>0 else .62)
 for i in range(state.sites.size()):
  var a=state.sites[i]
  if sites.size()<=i:sites.append(objective(a))
  sites[i].visible=not a[4]
  if a[0]==1:sites[i].get_node("Capture").position.y=.68+3*a[3]
 while hazards.size()<state.hazards.size():hazards.append(halo(arena,Vector3.ZERO,1,"ff3645",.096))
 for i in range(hazards.size()):
  hazards[i].visible=i<state.hazards.size()
  if hazards[i].visible:
   var a=state.hazards[i]
   var r=maxf(.06,a.r*(1-a.left/a.delay if a.type else 1.0))
   hazards[i].scale=Vector3(r,.86,r)
   hazards[i].position=world.point(a.x,a.z,.37)
 while lines.size()<state.links.size():lines.append(piece(arena,"stump","68ffff",Vector3.ZERO,Vector3.ONE,true))
 for o in lines:o.visible=false

func render_battle(delta):
 for obj in course:
  if obj.visible:
   var stone=obj.get_node("Jewel")
   stone.rotation.y=clock*2.3
   stone.position.y=3.2+.29*sin(3.9*clock)
 var alpha=1.0-exp(-delta*21.0)
 if not people.has(me.id):return
 for p in state.players:
  if not people.has(p.id):continue
  var actor=people[p.id]
  var pos=world.actor(p.x,p.z,p.y)
  # The server resolves a point against the roof grid. Keep the visible shoulders outside it.
  if mapid==3:
   for axis in [Vector3.RIGHT,Vector3.LEFT,Vector3.FORWARD,Vector3.BACK]:
    var probe=pos+axis*.96
    if world.height(probe.x,probe.z)>pos.y+.29:
     var mid=Vector3(floor(probe.x/20)*20+10,0,floor(probe.z/20)*20+10)
     pos-=axis*maxf(0,7.46-(mid-pos).dot(axis))
  actor.position=actor.position.lerp(pos,alpha)
  var aiming=p.aim or p.pulse>0
  var face=atan2(p.ax,p.az) if aiming else atan2(p.dx,p.dz)
  if p.wall==1 and not aiming:
   var along=Vector2(-p.nz,p.nx)
   if along.dot(Vector2(p.vx,p.vz))<0:along=-along
   face=atan2(along.x,along.y)
  if p.id==me.id and (held&192):face=yaw+PI
  var heading=lerp_angle(actor.get_meta("heading",face),face,alpha)
  actor.set_meta("heading",heading)
  var spin=actor.get_meta("spin",1.0)
  if p.jumps==2 and actor.get_meta("jumps",0)<2 and p.air and not aiming:
   spin=0.0
   wave(pos+Vector3.UP*.12,1.61,hud.HUES[int(p.hero)],.3)
  actor.set_meta("jumps",p.jumps)
  spin=minf(1.0,spin+delta*2.25) if p.air and not p.wall and not p.dive and not aiming else 1.0
  actor.set_meta("spin",spin)
  var twist=sin(spin*PI)
  actor.rotation.y=heading+TAU*smoothstep(.0,1.0,spin)
  var run=clampf(p.velocity/10.0,0,1)
  var pace=actor.get_meta("pace",0.0)+delta*(3.0+minf(18,p.velocity*1.06))
  actor.set_meta("pace",pace)
  animate(actor,pace,run>.13,p.air,p.hp<=0)
  var crouch=lerpf(actor.get_meta("crouch",0.0),1.0 if p.slide>0 else 0.0,alpha)
  actor.set_meta("crouch",crouch)
  var land=actor.get_meta("land",0.0)
  var motion_dir=Vector3(p.vx,0,p.vz).normalized()
  if actor.get_meta("air",false) and not p.air:
   land=1.0
   footfall(pos,motion_dir,7)
  var foot=int(floor((pace+PI*.5)/PI))
  if foot!=actor.get_meta("foot",foot) and not p.air and run>.6 and crouch<.15 and p.hp>0:
   footfall(pos+Vector3(motion_dir.z,0,-motion_dir.x)*(.24 if foot%2 else -.24),motion_dir,2)
  actor.set_meta("foot",foot)
  actor.set_meta("air",p.air)
  actor.set_meta("land",maxf(0,land-delta*6))
  var stride=abs(sin(pace))*run if not p.air else 0.0
  var lift=clampf(p.vy/13.0,-1,1)
  var step=sin(pace)
  for side in ["L","R"]:
   var leg=actor.get_node("leg"+side)
   var bend=leg.get_node_or_null("shin"+side)
   var s=1 if side=="L" else -1
   var swing=step*s
   var thigh=(-.24+swing*.84)*run-.3*land
   var knee=.08+run*(.21+.93*maxf(0,cos(pace)*s))+.72*land
   if p.air:
    thigh=-.38-s*(.63+.28*lift)
    knee=.83+.33*s*lift
   if twist>.02:
    thigh-=.61*twist
    knee+=.55*twist
   if p.wall==1:
    thigh=-.45+swing*.95
    knee=.72+.48*cos(pace)*s
   if crouch>.05:knee=lerpf(knee,.09 if s==1 else 1.13,crouch)
   if p.hp<=0:thigh=0;knee=.08
   leg.rotation.x=lerpf(leg.get_meta("previous",0.0),thigh,alpha)
   leg.set_meta("previous",leg.rotation.x)
   if bend:bend.rotation.x=lerpf(bend.rotation.x,knee,alpha)
  var cross_speed=(cos(face)*p.vx-sin(face)*p.vz)
  var roll=lerpf(actor.get_meta("lean",0.0),clampf(-cross_speed*.022,-.24,.24)+.044*step*run,alpha)
  actor.set_meta("lean",roll)
  if p.hp>0:actor.rotation.z=roll
  actor.scale.y=.86-.14*crouch-.117*land+.043*stride+.032*lift
  actor.scale.x=.86+.06*land+.029*crouch
  actor.scale.z=.86+.047*land
  actor.position.y+=.034*stride*delta*18.0
  actor.rotation.x=lerpf(actor.rotation.x,-.52*crouch+(.31 if p.wall else (.42 if p.boost else .13*run+.045*stride-.07*lift)),alpha)
  var gun=actor.get_node("Emitter")
  var kick=clampf((p.pulse-.145)*7,0,1)
  gun.position=Vector3(-.61,1.45,.43-kick*.19)
  gun.rotation.x=-asin(clampf(p.ay,-1,1))-.19*kick-actor.rotation.x if aiming else .32+.064*stride
  actor.get_node("armL").rotation.x=-1.27+gun.rotation.x
  if aiming:actor.get_node("armR").rotation.x=-1.13+.14*kick
  if crouch>.04:
   actor.get_node("legL").rotation.x=lerpf(actor.get_node("legL").rotation.x,-1.52,crouch)
   actor.get_node("legR").rotation.x=lerpf(actor.get_node("legR").rotation.x,-.88,crouch)
   actor.get_node("armR").rotation.x=.83*crouch
   if randf()<delta*32:sparks(pos+Vector3.UP*.13,"ffcb64",2)
  if p.hp<=0:gun.visible=false
  else:gun.visible=true
  if p.dive>0:
   actor.rotation.x=.56
   actor.get_node("legL").rotation.x=-.88
   actor.get_node("legR").rotation.x=-.4
   actor.get_node("armR").rotation.x=-2.3
  elif p.slide>0:actor.rotation.x+=deg_to_rad(p.slope)*.13
  if p.wall==1:actor.rotation.z=.42*sign(p.nx*p.dz-p.nz*p.dx)
  pose(actor,pace,run,lift,roll,land,aiming,crouch,p.air,twist,kick,delta)
  if p.boost>0 and options[5] and randf()<delta*42:
   var lateral=Vector3(motion_dir.z,0,-motion_dir.x)
   for j in [-1,1]:
    var point=pos+Vector3.UP*randf_range(.49,1.64)+lateral*.52*j
    beam(point,point-motion_dir*randf_range(1.2,2.8),hud.HUES[int(p.hero)],.063,.16)
  if p.tailwind and randf()<delta*22 and options[5]:
   var dir=Vector3(p.vx,0,p.vz).normalized()
   for side in [-1,1]:
    var at=pos+Vector3.UP*1.16+Vector3(dir.z,0,-dir.x)*side*.57
    beam(at,at-dir*1.45,"75f9ff",.069,.19)
  if p.slide>0 and p.moving and randf()<delta*45:
   var dir=Vector3(p.dx,0,p.dz)
   var side=Vector3(-p.dz,0,p.dx)
   for j in [-1,1]:
    var at=pos+side*.29*j+Vector3.UP*.12
    beam(at,at-dir*(1.35+randf()*.36),hud.HUES[int(p.hero)],.066,.17)
  if p.boost>0 and randf()<delta*22:sparks(actor.position+Vector3.UP*.57,hud.HUES[int(p.hero)],2)
 var center=people[me.id].position
 zoom=lerpf(zoom,1.0 if held&128 else 0.0,1-exp(-delta*16))
 recoil=maxf(0,recoil-delta*7)
 confirm=maxf(0,confirm-delta)
 var camera_target=center+Vector3.UP*(1.47+.33*zoom-.49*people[me.id].get_meta("crouch",0.0))+Vector3(cos(yaw),0,-sin(yaw))*lerpf(1.24,1.02,zoom)
 var target_fov=options[2]+clampf((me.velocity-9)*.62,0,13)+3*float(me.boost>0)
 cam.fov=lerpf(cam.fov,lerpf(target_fov,49,zoom)+recoil*3,1-exp(-delta*6.2))
 cam.position=camera_target+Vector3(sin(yaw)*cos(pitch),sin(pitch),cos(yaw)*cos(pitch))*(8.65-zoom*5.53+recoil*.12)
 if mapid==3:
  if world.height(camera_target.x,camera_target.z)>camera_target.y:
   camera_target.x=center.x
   camera_target.z=center.z
  for i in range(1,41):
   var sample=camera_target.lerp(cam.position,i/40.0)
   if world.height(sample.x,sample.z)+.28>sample.y:
    cam.position=camera_target.lerp(cam.position,maxf(.09,(i-2)/40.0))
    break
 else:cam.position.y=max(cam.position.y,world.height(cam.position.x,cam.position.z)+.85)
 cam.look_at(camera_target)
 bank=lerpf(bank,(.056*sign(me.nx*me.dz-me.nz*me.dx) if me.wall==1 else 0.0),1-exp(-delta*9))
 cam.rotate_object_local(Vector3.BACK,bank*(1-zoom))
 cam.rotate_object_local(Vector3.RIGHT,recoil*.012)
 world.clear_view(cam.position,camera_target)
 for e in state.enemies:
  var obj=mobs[e[0]]
  var kind=int(e[1])
  var gait=clock*[7.3,5.6,4.0,2.8][kind]+e[0]
  var hop=maxf(0,sin(gait))
  var windup=smoothstep(.44,1.27,e[7])
  var bob=[hop*.37,.13*abs(sin(gait)),.27*sin(gait),.09*abs(sin(gait))][kind]
  if e[10]:bob=.0
  var squash=.09*sin(gait+.75) if kind==0 else -.19*windup
  var size=obj.scale.x
  obj.scale.y=size*(1+(.0 if e[10] else squash))
  obj.position=obj.position.lerp(world.point(e[2],e[3],bob+(1.74 if e[1]==2 else 0.0)),alpha)
  var dir=center-obj.position
  obj.rotation.y=atan2(e[8],e[9]) if e[7]>.01 else atan2(dir.x,dir.z)
  var pace=clock*([11,8,13,4][int(e[1])])+e[0]
  var wind=sin(pace) if not e[10] else 0.0
  obj.rotation.z=wind*(.12 if kind==0 else .062)+(.12 if e[6] else 0.0)
  obj.rotation.x=lerpf(obj.rotation.x,.45 if e[7] else -.12*wind,alpha)
  if obj.position.distance_squared_to(center)<2800:
   var torso=obj.get_node_or_null("body")
   if torso:
    torso.rotation.y=wind*(.15 if kind==3 else .075)
    torso.rotation.x=-.16*float(e[6])+.21*windup
   obj.get_node("footL").rotation.x=wind*.68
   obj.get_node("footR").rotation.x=-wind*.68
   var flap=wind*(.58 if e[1]>=2 else .16)
   if kind==2 and not e[10]:flap=.24+sin(clock*18+e[0])*.83
   obj.get_node("wingL").rotation.z=flap
   obj.get_node("wingR").rotation.z=-flap
   if e[1]==3:
    var guarded=state.seal!=null and state.seal.id==e[0]
    var reach=-1.41 if guarded else -.57
    obj.get_node("wingL").rotation.x=reach+.55*cos(pace)
    obj.get_node("wingR").rotation.x=reach-.55*cos(pace)
    if guarded:
     obj.get_node("wingL").rotation.z=-.62
     obj.get_node("wingR").rotation.z=.62
 for i in range(sites.size()):
  if sites[i].visible and state.sites[i][0]==0:
   var token=sites[i].get_node("Token")
   token.rotation.y=clock*2.61+i
   token.position.y=2.34+.19*sin(clock*3.17+i)
 for i in range(gems.size()):
  if gems[i].visible:
   gems[i].rotation.y=clock*3.5+i
   gems[i].position.y=world.height(gems[i].position.x,gems[i].position.z)+.61+.17*sin(4*clock+i)
 for i in range(state.links.size()):
  var link=state.links[i]
  if not people.has(link.a):continue
  var a=people[link.a].position
  var b=people[link.b].position if people.has(link.b) else world.point(link.x,link.z)
  attach_beam(lines[i],a+Vector3.UP,b+Vector3.UP,.17+.047*sin(clock*27))
 for i in range(numbers.size()-1,-1,-1):
  numbers[i][2]+=delta
  if numbers[i][2]>.61:numbers.remove_at(i)


func pick_skin():
 if not skin_dialog:
  skin_dialog=FileDialog.new()
  add_child(skin_dialog)
  skin_dialog.title="Личный скин Кременя"
  skin_dialog.access=FileDialog.ACCESS_FILESYSTEM
  skin_dialog.file_mode=FileDialog.FILE_MODE_OPEN_FILE
  skin_dialog.filters=PackedStringArray(["*.png ; PNG 64×64 / 64×32"])
  skin_dialog.use_native_dialog=true
  skin_dialog.file_selected.connect(load_skin)
 skin_dialog.popup_centered_ratio(.7)

func load_skin(file):
 var img=Image.new()
 if img.load(file)!=OK or img.get_width()!=64 or img.get_height() not in [32,64]:
  hud.flash("Нужен PNG размером 64×64 или 64×32")
  return
 skin_tex=ImageTexture.create_from_image(img)
 if file!="user://avatar.png":
  if img.save_png("user://avatar.png")!=OK:hud.flash("Не удалось сохранить скин")
  put_hero()

func avatar(id,local):
 if id!=6 or not local or not skin_tex:
  var model=models[id].instantiate()
  paint.dress(model,true)
  for side in ["L","R"]:
   var knee=model.get_node("shin"+side)
   var leg=model.get_node("leg"+side)
   knee.owner=null
   knee.position-=leg.position
   knee.reparent(leg,false)
   var fore=model.get_node("fore"+side)
   var upper=model.get_node("arm"+side)
   fore.owner=null
   fore.position-=upper.position
   fore.reparent(upper,false)
  return model
 return preload("res://skin.gd").new().make(skin_tex)

