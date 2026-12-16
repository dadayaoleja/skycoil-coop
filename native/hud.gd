extends Control

const FONT=preload("res://assets/russo.ttf")
const NAMES=["ИСКРА","ОПЛОТ","РОСТОК","ВИХРЬ","КОДЕКС","ГРАНИТ","КРЕМЕНЬ"]
const JOB=["Штурмовик","Защитник","Медик","Ловчий","Тактик","Сокрушитель","Механик"]
const AURA=["Урон союзников +12%","Входящий урон −22%","Лечение 2 ОЗ/с","Урон по замёрзшим +35%","Откат Q быстрее на 25%","Урон по боссам и элите +25%","Оружие заряжается на 25% быстрее"]
const DUO=["Грозовой бастион","Живая искра","Смерч","Перенапряжение","Громобой","Плазма","Цитадель","Ледяная стена","Эгида","Крепость","Бронепоезд","Цветение","Второе дыхание","Янтарь","Дикий рост","Петля времени","Оползень","Жернова","Сбой ядра","Турбина","Таран","Унисон"]
const BONUS=["разряд + щит","разряд + лечение","разряд + стяжка","разряд + откат Q","разряд + пробой","разряд + ярость","щит + лечение","щит + мороз","щит + откат Q","щит + пробой","щит + ярость","лечение + стяжка","лечение + откат Q","лечение + пробой","лечение + ярость","стяжка + откат Q","стяжка + пробой","стяжка + ярость","откат Q + пробой","откат Q + ярость","пробой + ярость","Общая связка Q"]
func pairing(a,b):
 var i=mini(int(a),int(b))
 var j=maxi(int(a),int(b))
 return 21 if i==j else int(i*(13-i)*.5)+j-i-1

func squad_open():
 return not root.pause and (Input.is_physical_key_pressed(KEY_C) or (root.qa and root.args.has("--squad")))

func squad():
 var s=root.state
 var p=root.me
 box(0,0,1280,720,Color(0,0,0,.44))
 frame(184,44,912,620,Color("211e38"),MINT)
 label("БОЕВОЙ СОСТАВ",640,94,34,YELLOW,1,5)
 label("Ауры действуют на друзей в радиусе %d м    /    Связка Q за 4 с в радиусе %d м"%[18 if s.rank else 12,28 if s.rank else 22],640,124,17,PAPER,1)
 for i in range(s.players.size()):
  var q=s.players[i]
  var h=int(q.hero)
  var k=pairing(h,p.hero)
  var y=141+i*63
  var own=q.id==p.id
  box(205,y,870,58,Color("34304e"))
  icon(faces[h],211,y+3,52)
  label(q.name.left(12),275,y+23,16,PAPER)
  label(JOB[h],275,y+45,15,Color(HUES[h]))
  var active=not own and q.hp>0 and q.online and Vector2(q.x-p.x,q.z-p.z).length()<=(18 if s.rank else 12) and p.hp>0
  label("ТВОЯ АУРА" if own else ("АУРА АКТИВНА" if active else "ВНЕ АУРЫ"),451,y+23,13,MINT if active or own else DIM)
  label(AURA[h],451,y+45,15,PAPER)
  label("ТВОЯ РОЛЬ" if own else DUO[k],791,y+23,17,YELLOW)
  label(NAMES[h] if own else BONUS[k],791,y+45,15,PAPER)
 if s.players.size()==1:label("Пригласи друга в следующем лобби, чтобы открыть парные умения",640,299,18,DIM,1)
 label("СЫГРАННОСТЬ    %d / 200"%s.cohesion,213,421,20,MINT)
 label("За связки, спасения, эстафеты и парные удары",1060,420,15,PAPER,2)
 bar(211,436,858,12,s.cohesion/200.0,MINT)
 for i in range(3):
  var x=214+288*i
  var col=YELLOW if s.rank>i else DIM
  label(["30    •    РАДИУС","90    •    ИМПУЛЬС","200    •    РИТМ"][i],x,475,17,col)
  label(["Ауры 18 м, связки 28 м","Лечение и +50% к урону пары","Связка возвращает 1 с Q"][i],x,499,15,PAPER)
  label("F%d    %s    %d/4"%[i+1,TEAM[i],s.talents[i]],x,551,18,YELLOW if p.vote==i else MINT)
  label(["Нить, разряд и пробой","ОЗ, спасение, щит и лечение","Темп атак, рывки и откат Q"][i],x,576,15,PAPER)
 label("Голосование открыто  •  Выбери F1, F2 или F3" if s.ballot else "Заряди отряд, чтобы открыть голосование за общий талант",640,630,17,YELLOW,1)

const HUES=["ffac37","64d7ff","a8ed69","d293ff","67ffdf","ff8554","59fbc8"]
const ROLES=["Молния бьёт цепочкой.  Q  — грозовой импульс.","Удар по площади.  Q  — щит для отряда.","Семена жизни.  Q  — исцеление отряда.","Тройной залп.  Q  — притяжение врагов.","Поток кода.  Q  — вернуть рывки друзьям.","Каменный вал.  Q  — обвал и защита.","Двойной залп.  Q  — заряд оружия и щит союзникам."]
const MAPS=["ЛАЗУРНЫЙ КРЯЖ","ЯНТАРНЫЙ РАЗЛОМ","ЛЕДЯНАЯ КОРОНА","СОЛНЕЧНЫЕ КРЫШИ"]
const PERKS=["Гром","Темп","Корни","Ветер","Азарт","Магнит","Проводник","Живица","Эхо","Комета","Бумеранг","Иней","Цепь","Призма","Рой","Колокол","Разлом"]
const TINT=["ff7044","ffbf39","73eaff","dc95ff","ff4f96","c1ff56","ffe666","9666ff"]
const TEAM=["Разряд","Опека","Поток"]
const ITEMS=["Ярость","Крыло","Клык","Метеор","Панцирь","Компас"]
const EFFECT=["+13% урона","+12% урона в воздухе","+3 ОЗ за 7 побед","Усилить удар о землю","Дольше неуязвимость","+3 м к сбору опыта"]
const WARDENS=["ДВОЙНОЙ ГОРН","ХРАНИТЕЛЬ РОЩИ","ЛОВЕЦ ИСКР"]
const GIFTS=["НАТИСК","ОПЛОТ","РАЗГОН"]
const BOSSES=["КРАСНЫЙ ЦАРЬ","ЛЕДЯНОЙ ШИП","ОКО БЕЗДНЫ"]
const FAMILY=["Пламя","Ветер","Лёд","Гроза"]
const MIX=["Огненный вихрь","Тёплый туман","Перегрузка","Метель","Попутный ветер","Ледяной щит"]
const MIX_FX=["Взрыв по площади","Заморозка и лечение","Удар в одну цель","Стяжка и заморозка","Разгон и ускорение Q","Защита и цепной удар"]
const MIX_COLOR=["ff9240","82fff1","ffe356","a6cdff","afff67","b191ff"]
const PAIRS=[[-1,0,1,2],[0,-1,3,4],[1,3,-1,5],[2,4,5,-1]]
var gears=[]
var faces=[]
const INFO=["Урон +24%","Частота атак +19%","Здоровье +30","Скорость +1,1","Ускорить перезарядку","Радиус +2 м","Усилить нить","Лечение за победу","Ещё одна цель","Огненный взрыв","Удар по линии","Заморозка вокруг","Цепная молния","Луч по сильной цели","Залп огоньков","Урон и лечение","Стягивает врагов"]
const INK=Color("17162c")
const PAPER=Color("fff9e9")
const YELLOW=Color("ffdc29")
const DIM=Color("b9c0dc")
const MINT=Color("69ffb2")
const PANEL=Color("12102acc")
var root
var nickname:LineEdit
var code:LineEdit
var badges=[]
var bolt=preload("res://assets/bolt.svg")
var clicks=[]
var note=""
var until=0
var cover:Texture2D
var hurt=0.0
var toast_time=0.0

func _ready():
 root=get_parent()
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 for i in range(8):gears.append(load("res://assets/gear%d.svg"%i))
 for i in range(7):
  faces.append(load("res://assets/face%d.png"%i))
  badges.append(load("res://assets/badge%d.svg"%i))
 var gradient=Gradient.new()
 gradient.colors=PackedColorArray([Color("101024fd"),Color("17152df6"),Color("16142bcc"),Color("14182c00")])
 gradient.offsets=PackedFloat32Array([0,.45,.655,1])
 cover=GradientTexture2D.new()
 cover.gradient=gradient
 cover.width=800
 cover.height=8
 nickname=field(70,395,407,16,"Имя игрока")
 nickname.text="Странник"+str(randi_range(11,99))
 code=field(70,545,224,6,"Код комнаты")

func field(x,y,w,limit,hint):
 var e=LineEdit.new()
 add_child(e)
 e.position=Vector2(x,y)
 e.size=Vector2(w,49)
 e.placeholder_text=hint
 e.max_length=limit
 e.alignment=HORIZONTAL_ALIGNMENT_CENTER
 e.add_theme_font_override("font",FONT)
 e.add_theme_font_size_override("font_size",20)
 e.add_theme_color_override("font_placeholder_color",DIM)
 var style=StyleBoxFlat.new()
 style.bg_color=Color("22233d")
 style.border_color=Color("555272")
 style.set_border_width_all(2)
 style.set_corner_radius_all(6)
 e.add_theme_stylebox_override("normal",style)
 var focus=style.duplicate()
 focus.border_color=YELLOW
 e.add_theme_stylebox_override("focus",focus)
 return e

func flash(s,duration=2.4):
 note=s
 until=Time.get_ticks_msec()+int(duration*1000)
 print("NOTICE ",s)

func _process(delta):
 var visible_fields=root.phase=="home" and root.page=="setup" and not root.pause
 nickname.visible=visible_fields
 code.visible=visible_fields
 hurt=max(0.0,hurt-delta*3)
 queue_redraw()

func label(s,x,y,size=18,col=PAPER,align=0,outline=0):
 s=str(s)
 var w=FONT.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
 var p=Vector2(round(x-w*align*.5),y)
 if outline>0:draw_string_outline(FONT,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,outline,INK)
 draw_string(FONT,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,col)

func box(x,y,w,h,c):
 draw_rect(Rect2(x,y,w,h),c)
func slab(x,y,w,h,c,cut=8):
 draw_colored_polygon(PackedVector2Array([Vector2(x+cut,y),Vector2(x+w,y),Vector2(x+w,y+h-cut),Vector2(x+w-cut,y+h),Vector2(x,y+h),Vector2(x,y+cut)]),c)
func button(id,s,x,y,w,h,hot=false,enabled=true,size=19):
 var rect=Rect2(x,y,w,h)
 var hover=rect.has_point(get_local_mouse_position()) and enabled and Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED
 var color=Color("ffb526") if hot else Color("42416a")
 if hover:color=color.lightened(.19)
 if not enabled:color=Color("2a2a44")
 if hover:y-=2
 frame(x,y,w,h,color,Color("ffe16b") if hot and enabled else Color("7775a2"))
 if hover:
  box(x+7,y+8,4,h-16,PAPER)
  box(x+w-11,y+8,4,h-16,PAPER)
 if enabled:clicks.append([rect,id])
 label(s,x+w*.5,y+h*.5+size*.36,size,INK if hot and enabled else (PAPER if enabled else DIM),1)

func frame(x,y,w,h,c,edge=Color("63618b")):
 box(x-4,y,w+8,h+4,INK)
 box(x,y-4,w,h+12,INK)
 box(x-1,y,w+2,h,edge)
 box(x+3,y+4,w-6,h-7,c)
 box(x+3,y+h-7,w-6,6,Color(0,0,0,.28))
 box(x+7,y+2,w-14,2,Color(1,1,1,.25))
func click(pos):
 for b in clicks:
  if b[0].has_point(pos):
   root.command(b[1])
   return true
 return false

func bar(x,y,w,h,k,c):
 box(x,y,w,h,Color("0e1022"))
 box(x+2,y+2,(w-4)*clampf(k,0,1),h-4,c)
func icon(tex,x,y,w):
 draw_texture_rect(tex,Rect2(x,y,w,w),false)
func _draw():
 clicks=[]
 if root.phase=="home" and root.page=="main":title_screen()
 elif root.phase=="home" and root.page in ["talents","mastery","tasks","settings"]:book()
 elif root.phase in ["home","dial","lobby"]:front()
 elif root.phase=="play":fight()
 else:result()
 if root.pause:
  clicks=[]
  box(0,0,1280,720,Color("080b2099"))
  slab(353,87,574,547,INK)
  label("УПРАВЛЕНИЕ",640,146,34,YELLOW,1)
  var lines=["WASD   Бег     /     Пробел   Двойной прыжок","Shift   Рывок    /    Q   Умение    /    F   Сигнал    /    G   К другу","E   Спасти    /    ПКМ   Прицел    /    ЛКМ   Огонь","1  2  3   Выбери усиление     /     M   Звук","Ctrl   Спуск или удар     /     R   Замена     /     B   Купить","F1–F3   Талант    /    C   Состав    /    Tab   Стихии"]
  for i in range(lines.size()):label(lines[i],640,193+i*35,17,PAPER if i<4 else MINT,1)
  label("Чувствительность   "+str(root.sense),640,415,18,DIM,1)
  button("minus","−",412,385,48,39)
  button("plus","+",820,385,48,39)
  button("resume","ПРОДОЛЖИТЬ",411,453,458,52,true)
  button("leave","ВЫЙТИ ИЗ КОМНАТЫ" if root.phase!="home" else "ЗАКРЫТЬ ИГРУ",411,523,458,48)
  if root.phase=="play":label("Бой идёт, пока открыто меню",640,609,15,YELLOW,1)
 if Time.get_ticks_msec()<until and note!="" and not (root.phase=="play" and (guide_open() or squad_open() or root.state.draft or root.state.seal)):
  var w=mini(1190,int(FONT.get_string_size(note,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x)+50)
  var y=140 if root.phase=="play" else 27
  if root.phase=="play":label(note,640,y+19,15,YELLOW,1,5)
  else:
   slab(640-w*.5,y,w,42,INK)
   label(note,640,y+28,18,YELLOW,1)

func front():
 draw_texture_rect(cover,Rect2(0,0,849,720),false)
 var id=root.hero
 var mid=root.mapid
 var c=Color(HUES[id])
 if root.phase=="lobby":
  label(("БЕЗДНА" if root.state.endless else "ЭКСПЕДИЦИЯ" if root.state.long else "ШТУРМ")+"    •    СЛОЖНОСТЬ "+str(int(root.state.tier)),70,49,15,YELLOW)
  label("ОТРЯД    /    %d ИЗ 4"%root.state.players.size(),70,85,19,MINT)
  label(root.seat.code,66,155,68,YELLOW)
  button("copy","СКОПИРОВАТЬ КОД",70,178,405,43,false,true,16)
  for i in range(4):
   var y=245+i*56
   slab(70,y,405,49,Color("242442"))
   if i<root.state.players.size():
    var p=root.state.players[i]
    icon(faces[int(p.hero)],80,y+4,40)
    label(p.name.left(12),132,y+22,16,PAPER)
    label(JOB[int(p.hero)].to_upper()+"   •   "+PERKS[9+int(p.starter)],132,y+40,12,Color(HUES[int(p.hero)]))
    label("НЕТ СВЯЗИ" if not p.online else ("ВЕДУЩИЙ" if p.id==root.state.host else "ГОТОВ"),460,y+30,13,YELLOW if p.id==root.state.host else MINT,2)
   else: label("+    Ждём друга",90,y+31,16,DIM)
  map_picker(482,root.is_host())
  label("Q   Вместе за 4 секунды   •   Радиус 22 м",270,694,15,MINT,1)
  var row=0
  for ally in root.state.players:
   if ally.id==root.seat.id:continue
   var mix=PAIRS[root.weapon%4][int(ally.starter)%4]
   var k=pairing(id,ally.hero)
   var y=134+row*118
   frame(509,y,268,101,Color("1a1a32ee"))
   label(ally.name.left(12)+"   /   "+JOB[int(ally.hero)],523,y+21,14,MINT)
   label("Q   "+DUO[k],523,y+46,18,YELLOW)
   label(BONUS[k],523,y+66,14,PAPER)
   label("Стихии    /    "+(MIX[mix] if mix>=0 else "Резонанс"),523,y+86,13,DIM)
   row+=1
  button("start","НАЧАТЬ ЗАБЕГ" if root.is_host() else "ЖДЁМ ВЕДУЩЕГО",70,550,407,58,true,root.is_host(),22)
  button("leave","ПОКИНУТЬ КОМНАТУ",70,626,407,39,false,true,15)
 else:
  label("КООПЕРАТИВ    /    1–4 ИГРОКА",73,75,16,MINT)
  draw_set_transform(Vector2(68,169),-.054,Vector2(1.03,1.0))
  label("ГРОЗО",0,10,91,Color("84383b"),0,12)
  label("ГРОЗО",0,0,91,PAPER,0,7)
  label("ХВАТ",0,86,95,Color("a74b29"),0,12)
  label("ХВАТ",0,77,95,YELLOW,0,7)
  icon(bolt,268,-21,114)
  draw_set_transform(Vector2.ZERO)
  map_picker(290,true)
 if root.phase!="lobby":
  label("ТВОЁ ИМЯ",73,383,14,DIM)
  button("create","СОЗДАТЬ КОМНАТУ",70,460,407,62,true,root.phase=="home",22)
  button("join","ВОЙТИ",308,545,169,46)
  button("mode","БЕЗДНА  •  БЕСКОНЕЧНО" if root.endless else "ЭКСПЕДИЦИЯ  •  6 БОССОВ" if root.expedition else "ШТУРМ  •  2 БОССА",70,616,258,41,false,true,14)
  button("tier","РИСК  +%d"%root.tier,341,616,136,41,false,true,15)
  if root.phase=="dial":
   label("Подключение к серверу…",72,426,22,YELLOW)
 if root.phase=="home" :button("page_main","НАЗАД",1051,28,170,44)
 else:button("menu","УПРАВЛЕНИЕ",1051,28,170,44,false,true,15)
 if id==6 and root.phase=="home":
  button("skin","МОЙ PNG",1060,114,156,37,false,true,15)
  label("Виден только тебе",1138,174,13,PAPER,1,4)
  if root.skin_tex:button("defaultskin","СБРОСИТЬ",1060,189,156,34,false,true,13)
 var g=root.weapon
 slab(489,28,315,67,INK,10)
 button("gear-","<",497,38,36,43)
 button("gear+",">",758,38,36,43)
 icon(gears[g],538,37,47)
 label(PERKS[g+9].to_upper(),590,59,18,Color(TINT[g]))
 label(INFO[g+9],590,80,13,PAPER)
 label("СТИХИЯ    "+FAMILY[g%4].to_upper(),644,118,15,Color(TINT[g]),1,5)
 slab(611,501,612,188,Color("15152de9"),15)
 label(NAMES[id]+"    /    "+JOB[id].to_upper(),917,538,24,c,1)
 label(ROLES[id],917,560,15,PAPER,1)
 label("Аура    /    "+AURA[id],917,582,15,MINT,1)
 for i in range(7):
  var x=627+i*84
  var rect=Rect2(x,596,74,70)
  var hi=rect.has_point(get_local_mouse_position())
  slab(x,596,74,70,c if i==id else (Color("696184") if hi else Color("383750")))
  slab(x+3,599,68,64,INK if i==id else Color("2b2b48"))
  icon(faces[i],x+8,602,58)
  clicks.append([rect,"hero"+str(i)])
 label("A / D    •    ВЫБОР ГЕРОЯ      /      РАНГ  %d"%root.career.rank_of(root.career.heroes[id]),916,482,14,PAPER,1,4)
 if root.phase=="home":label("0.10     /     БОССОВ В БЕЗДНЕ   %d"%root.career.stats.get("wave",0),71,690,13,Color("928fb0"))

func map_picker(y,enabled):
 button("map-","<",70,y,44,51,false,enabled)
 button("map+",">",433,y,44,51,false,enabled)
 label(MAPS[root.mapid],273,y+21,19,PAPER,1)
 label(str([300,360,420,340][root.mapid])+" м   /   "+["ЛУГА","КАНЬОН","ТУНДРА","ПАРКУР"][root.mapid],273,y+43,14,YELLOW,1)

func fight():
 var s=root.state
 var p=root.me
 if p.is_empty():return
 if s.draft:
  spoils(s)
  return
 if hurt>0:
  draw_rect(Rect2(0,0,1280,720),Color(1,.11,.15,hurt*.73),false,26)
 bar(0,0,1280,14,s.xp/s.goal,Color("61d1ff"))
 frame(24,25,212,33,INK)
 label("УР. %d    %d / %d"%[s.level,s.xp,s.goal],36,50,17,YELLOW)
 var n=0
 var tags=[]
 for q in s.players:
  var y=70+n*53
  box(20,y-1,219,48,Color("111328b5"))
  box(20,y-1,4,48,Color(HUES[int(q.hero)]))
  icon(faces[int(q.hero)],29,y+5,38)
  label(q.name.left(11) if q.online else "НЕТ СВЯЗИ",72,y+21,15,PAPER)
  label("Q" if q.cd<=0 else str(ceili(q.cd)),229,y+21,13,MINT if q.cd<=0 else DIM,2)
  bar(72,y+27,155,12,q.hp/q.max,Color(HUES[int(q.hero)]))
  n+=1
  if q.id!=p.id and q.online:
   var pt=root.world.actor(q.x,q.z,3.5+q.y)
   var v=root.cam.unproject_position(pt)
   if root.cam.is_position_behind(pt):v=Vector2(1205 if v.x<640 else 67,514)
   v=v.clamp(Vector2(83,108),Vector2(1195,410))
   if v.x>1040 and v.y<260:v.y=261+20*n
   for pass_id in range(3):
    for t in tags:
     if abs(t.x-v.x)<154 and abs(t.y-v.y)<21:v.y=t.y+22
   tags.append(v)
   label(("SOS  " if not q.hp else ("!  " if q.ping else ""))+q.name.left(10)+" "+str(int(Vector2(p.x-q.x,p.z-q.z).length()))+"м",v.x,v.y,15,MINT if q.hp else YELLOW,1,5)
 var ty=73+n*53
 frame(22,ty,220,48,PANEL)
 label("ОТРЯД   %d / %d"%[s.energy,s.teamGoal],34,ty+20,15,YELLOW)
 bar(33,ty+27,198,12,s.energy/s.teamGoal,YELLOW)
 if s.ballot>0:
  frame(22,ty+50,220,120,INK)
  label("ГОЛОС   %d с"%ceil(s.ballot),34,ty+72,16,YELLOW)
  for i in range(3):
   if s.talents[i]>=4:
    label(TEAM[i]+"   МАКС.",34,ty+99+i*28,15,DIM)
    continue
   label("F%d  %s   •   %d"%[i+1,TEAM[i],s.counts[i]],34,ty+99+i*28,15,MINT if p.vote==i else PAPER)
 else:
  for i in range(3):
   if s.talents[i]>0:label(TEAM[i]+" "+str(int(s.talents[i])),34,ty+68+i*21,15,YELLOW,0,4)
 for i in range(p.gear.size()):
  var g=int(p.gear[i][0])
  var x=29+i*63
  frame(x,539,57,58,INK)
  icon(gears[g],x+2,540,51)
  label(str(int(p.gear[i][1])),x+43,592,18,Color(TINT[g]),1,5)
 if p.wall:label("ПРОБЕЛ   /   ОТТОЛКНУТЬСЯ",640,432,16,YELLOW,1,5)
 elif root.mapid==3 and s.time<12:label("Прыгай на стену для бега    /    Ctrl в воздухе — удар",640,445,15,PAPER,1,4)
 if s.players.size()>1:
  label("C    СОСТАВ    /    РАНГ %d"%s.rank,1246,301,16,MINT,2,5)
  bar(1027,311,220,9,s.cohesion/200.0,MINT)
  var slot=0
  for h in range(7):
   if int(p.aura)&(1<<h):
    icon(faces[h],1205-slot*46,325,40)
    slot+=1
  if p.fury>0:label("ЯРОСТЬ  %.1f"%p.fury,1030,349,14,YELLOW,0,4)
  if root.pair_until>Time.get_ticks_msec():
   for j in range(mini(3,root.pair_list.size())):
    label(DUO[root.pair_list[j]].to_upper(),1246,388+j*22,17,YELLOW,2,5)
 if root.mix_timer>0:
  var k=root.mix_id
  label(MIX[k].to_upper(),1243,464,19,Color(MIX_COLOR[k]),2,5)
  label(MIX_FX[k],1243,485,14,PAPER,2,4)
 if p.tailwind>0:label("РАЗГОН   %.1f"%p.tailwind,760,672,13,MINT,1)
 var gap=9+root.recoil*9-root.zoom*3
 var color=YELLOW if root.aim_target else PAPER
 for i in range(4):
  var d=Vector2.RIGHT.rotated(i*PI*.5)
  var a=Vector2(640,360)+d*gap
  draw_line(a,a+d*7,INK,5)
  draw_line(a,a+d*7,color,2)
  if root.confirm>0:
   var v=d.rotated(.785)
   draw_line(Vector2(640,360)+v*9,Vector2(640,360)+v*17,Color("ff4949"),3)
 draw_circle(Vector2(640,360),2.2,color)
 var secs=maxi(0,ceili(s.nextBoss-s.time))
 label("ЭТАП  %d / %s    •    +%d ИСКР"%[s.cleared+1,"∞" if s.endless else ("3" if s.long else "1"),root.career.earned],640,107,14,YELLOW,1,4)
 if root.chain_time>0 and not s.window and not s.seal and (Time.get_ticks_msec()>=until or not note.begins_with("СВЯЗКА")):
  label("×%d"%root.chain_count,640,207,30,MINT,1,7)
 if s.window>0 and not s.seal:
  var near=false
  for q in s.players:
   if q.id in s.chain and Vector2(q.x-p.x,q.z-p.z).length()<=(28 if s.rank else 22):near=true
  var tip="ЖДЁМ ДРУЗЕЙ" if p.id in s.chain else ("НАЖМИ Q" if near else "СБЛИЗЬТЕСЬ ДО %d М"%(28 if s.rank else 22))
  frame(416,191,448,49,INK)
  label("СВЯЗКА ×%d    %s    %.1f с"%[s.chain.size(),tip,s.window],640,219,18,MINT,1)
  bar(429,227,422,8,s.window/4,MINT)
 elif s.players.size()>1 and p.cd<=0:
  label("Q    Начни связку с друзьями",640,699,14,MINT,1,4)
 slab(550,21,180,65,Color("100f23df"),14)
 box(564,22,160,3,YELLOW)
 label("%02d:%02d"%[secs/60,secs%60] if secs else "БУРЯ",640,57,34,PAPER,1,5)
 label(WARDENS[int(s.cleared)%3] if s.scout else ("ДО БОССА" if secs else BOSSES[int(s.cleared)%3]),640,77,13,YELLOW,1)
 for e in s.enemies:
  if e[1]==3 and e[4]>0:
   bar(405,114,470,20,e[4]/e[5],YELLOW if s.seal else Color("fc425a"))
   label("ЩИТ" if s.seal else "%d%%"%ceili(100*e[4]/e[5]),640,130,14,PAPER,1,4)
 if s.scoutAt>0 and not s.scout:label("СТРАЖ    %02d:%02d"%[int(maxf(0,s.scoutAt-s.time)/60),int(maxf(0,s.scoutAt-s.time))%60],735,51,15,YELLOW,0,4)
 if s.seal:raid_hint(s.seal,p)
 if s.trophies:
  for j in range(3):
   icon(badges[[0,1,4][j]],267+j*69,27,31)
   label(str(int(s.legacy[j])),302+j*69,50,17,YELLOW,0,4)
 radar()
 slab(29,619,313,47,INK,14)
 slab(38,625,297,33,Color("582035"),10)
 var hp_width=clampf(p.hp/p.max,0,1)*297
 if hp_width>1:
  slab(38,625,hp_width,33,Color("be1836"),minf(10,hp_width*.45))
  slab(38,626,hp_width,19,Color("ff4046"),minf(9,hp_width*.45))
  box(47,627,maxf(0,hp_width-15),3,Color("ff9f86"))
 icon(badges[int(p.hero)],18,608,67)
 label("%d / %d"%[p.hp,p.max],205,650,22,PAPER,1,5)
 label("%d ПОБЕД"%p.ko,44,689,16,YELLOW,0,5)
 label("%d ЗОЛОТА"%p.gold,320,689,16,YELLOW,2,5)
 slab(382,624,514,57,Color("100f23dc"),14)
 slab(390,627,240,26,Color("54402a"),7)
 slab(640,627,247,26,Color("184345"),7)
 bar(397,652,217,5,1.0-p.dash/3.2,YELLOW)
 bar(650,652,223,5,1.0-p.cd/10.0,MINT)
 label("%.1f м/с   •   %d°   %s"%[p.velocity,p.slope,"СКОЛЬЖЕНИЕ" if p.slide else ("×%d"%p.hops if p.hops else "")],406,670,13,MINT if p.slide else DIM)
 if s.modifier and secs and not s.scout:label(["","БЫСТРЫЕ ВРАГИ","МЕТЕОРЫ","СТАЯ ТАРАНОВ"][int(s.modifier)],640,133,14,Color("ff9768"),1,4)
 if p.spring:label("ПРОБЕЛ   •   Прыжок на волне",640,402,17,YELLOW,1,5)
 elif p.air and not p.wall and not p.slamCD and not p.dive:label("CTRL   •   Удар о землю",640,402,15,PAPER,1,4)
 elif p.slope>=5 and not p.slide and not p.air:label("CTRL   •   Спуск",640,402,15,MINT,1,4)
 label("B   /   Лавка",1158,262,14,PAPER,1,4)
 for k in range(6):
  if p.items[k]:label(ITEMS[k]+"  ×%d"%p.items[k],1249,506+21*k,14,YELLOW,2,4)
 label("SHIFT   "+("%.1f"%p.dash if p.dash>0 else "РЫВОК"),406,646,17,YELLOW)
 label("Q   "+("%.1f"%p.cd if p.cd>0 else ["ИМПУЛЬС","ЩИТ","ЛЕЧЕНИЕ","ВИХРЬ","СБРОС","ОБВАЛ","ЗАРЯД"][int(p.hero)]),656,647,17,MINT)
 label("ЛКМ   Огонь    /    ПКМ   Прицел    /    TAB   Стихии    /    Esc",1251,708,14,PAPER,2,4)
 label("%d реликвий    /    %d комбо"%[p.relics,p.combo],1251,655,16,YELLOW,2,4)
 var hint=""
 if p.get("target",0):hint="SHIFT    Создать нить"
 for l in s.links:
  if l.b==p.id:hint="SHIFT    Ответный разряд!"
 for a in s.sites:
  var d=Vector2(a[1]-p.x,a[2]-p.z).length()
  if a[0]==3 and d<4 and (root.mapid!=3 or abs(root.world.height(a[1],a[2])-p.y)<2.7):
   var k=int(a[5])
   hint=ITEMS[k]+"   /   "+EFFECT[k]+("   МАКС." if p.items[k]>=3 else "    B   Купить за %d"%[25+35*p.items[k]])
  if d<7 and not a[4] and a[0]==1:
   hint="Святилище   /   Соберитесь в кругу   %d%%"%int(a[3]*100)
 for q in s.players:
  if q.id!=p.id and q.online and q.hp<=0 and Vector2(q.x-p.x,q.z-p.z).length()<3.6:hint="Держи E    Спасти друга    %d%%"%int(100*q.help/(2-.25*s.talents[1]))
 if p.hp<=0:hint="Ты повержен    /    F   Позвать на помощь"
 if s.paused:hint="Ждём возвращения союзника"
 if hint!="":label(hint,640,479,19,YELLOW,1,6)
 if p.offer.size():label("R   Заменить   ×%d    /    Осталось выборов   %d"%[p.rerolls,p.pending],640,613,14,PAPER,1,4)
 for i in range(p.offer.size()):
  var k=int(p.offer[i])
  var x=249+263*i
  frame(x+2,501,250,87,INK,Color(TINT[k-9]) if k>=9 else YELLOW)
  if k>=9:icon(gears[k-9],x+202,510,40)
  label(str(i+1)+"    "+PERKS[k],x+16,541,19,YELLOW)
  label(INFO[k],x+16,570,15,PAPER)
  clicks.append([Rect2(x,501,254,93),"pick"+str(i)])
 race_panel(s,p)
 for hit in root.numbers:
  if not root.cam.is_position_behind(hit[0]):
   var a=root.cam.unproject_position(hit[0])
   if s.seal and a.y-hit[2]*78<224:continue
   label(str(hit[1]),a.x,a.y-hit[2]*78,23,YELLOW,1,5)
 if squad_open():
  clicks=[]
  squad()
 elif guide_open():
  clicks=[]
  combo_guide()

func race_panel(s,p):
 var b=s.baton
 if not b:return
 if s.players.size()>1 and p.hp>0:
  var hint="F   Позвать    /    G   К другу"
  if p.rallyCD>0:hint="G    Подмога    %.1f с"%p.rallyCD
  elif p.beacon:
   for q in s.players:
    if q.id==p.beacon:hint="G   К "+q.name.left(11)+("   •   Спасти" if not q.hp else "")
  label(hint,28,522,15,MINT if p.beacon else PAPER,0,4)
 if b.ready:
  label("ЭСТАФЕТА ×%d   /   %d с"%[b.wins,ceili(b.ready-s.time)],29,489,15,YELLOW,0,4)
 elif not s.seal:
  var pad=b.pads[int(b.index)]
  var off=Vector2(pad.x-p.x,pad.z-p.z)
  var wait=b.previous==p.id and s.players.any(func(q):return q.online and q.hp>0 and q.id!=p.id)
  var hue=Color("ff9edf") if not wait else YELLOW
  var time="   •   %d с"%ceili(b.end-s.time) if b.end else ""
  label(("ХОД ДРУГА" if wait else "ФАКЕЛ %d/4"%(b.index+1))+"   %d м"%ceili(off.length())+time,28,489,15,hue,0,4)
  if off.length()<48:
   var at=root.world.point(pad.x,pad.z,6.45)
   if not root.cam.is_position_behind(at):
    var pt=root.cam.unproject_position(at)
    if pt.y>175 and pt.y<450 and pt.x>250 and pt.x<1010:label("◆  %d м"%ceili(off.length()),pt.x,pt.y,16,hue,1,5)
 for e in s.enemies:
  if not e[13]:continue
  var at=root.world.point(e[2],e[3],4.95)
  if not root.cam.is_position_behind(at):
   var pt=root.cam.unproject_position(at)
   label("БРОНЯ ×%d   /   БЕЙТЕ ВМЕСТЕ"%e[13],pt.x,pt.y,14,MINT,1,4)

func raid_hint(s,p):
 var task="ЗАЙМИТЕ ОБЕ ПЕЧАТИ"
 var count="%d / %d"%[s.count,s.need]
 if s.mode==0 and s.need==1:task="ЗАЙМИ ЛЮБУЮ ПЕЧАТЬ"
 if s.mode==1:task="ВСЕ В ОДИН КРУГ"
 if s.mode==2:
  var other=false
  for q in root.state.players:
   if q.online and q.hp>0 and q.id!=p.id:other=true
  task="ПЕРЕДАЙ ХОД СОЮЗНИКУ" if other and s.previous==p.id else "ЗАБЕРИ ИСКРУ В КРУГЕ"
  count="%d / 3"%s.index
 frame(411,146,458,57,Color("291832"),Color("ffb325"))
 label(task,430,177,21,YELLOW,0,4)
 label(count,850,177,20,PAPER,2,4)
 bar(430,184,420,10,s.progress,MINT)
 for i in range(s.pads.size()):
  if s.mode==2 and i!=s.index:continue
  var pad=s.pads[i]
  var point=root.world.point(pad.x,pad.z,4.9)
  var pt=root.cam.unproject_position(point)
  if root.cam.is_position_behind(point):pt=Vector2(1210 if pt.x<640 else 70,518)
  pt=pt.clamp(Vector2(262,282),Vector2(1015,457))
  var d=Vector2(pad.x-p.x,pad.z-p.z).length()
  label("%s   %d м"%[["I","II","III"][i],ceili(d)],pt.x,pt.y,19,MINT if pad.lit else YELLOW,1,6)

func spoils(s):
 var d=s.draft
 var my=int(d.picks.get(str(int(root.me.id)),-1))
 box(0,0,1280,720,Color("0b0719db"))
 var center=Vector2(640,361)
 for i in range(24):
  var a=i*TAU/24+Time.get_ticks_msec()*.00007
  draw_colored_polygon(PackedVector2Array([center,center+Vector2.RIGHT.rotated(a)*840,center+Vector2.RIGHT.rotated(a+.095)*840]),Color(1,.66,.18,.055))
 label("ТРОФЕЙ ОТРЯДА",640,110,61,Color("bf4927"),1,17)
 label("ТРОФЕЙ ОТРЯДА",640,103,61,YELLOW,1,9)
 label("БОСС ПОВЕРЖЕН    /    ВЫБЕРИТЕ ОДИН ДАР НА ВСЕХ",640,149,19,PAPER,1,5)
 for i in range(3):
  var x=128+i*350
  var y=193-(10 if my==i else 0)
  var hue=Color(["ff8350","73ffbe","88c7ff"][i])
  var rank=int(s.legacy[i])
  frame(x,y,322,363,hue.darkened(.78),YELLOW if my==i else hue)
  box(x+5,y+6,312,54,hue.darkened(.58))
  label(GIFTS[i],x+161,y+43,29,hue,1,5)
  draw_circle(Vector2(x+161,y+122),52,INK)
  draw_arc(Vector2(x+161,y+122),51,0,TAU,32,hue,3)
  icon(badges[[0,1,4][i]],x+119,y+80,84)
  label("РАНГ   %d   →   %d"%[rank,rank+1],x+161,y+201,16,hue,1)
  label(["+12% к урону отряда","+20 к максимуму ОЗ","+10% к темпу Q"][i],x+161,y+230,20,PAPER,1,3)
  label(["Все атаки до конца забега","Сразу лечит на 20 ОЗ","+30 золота и замена карт"][i],x+161,y+253,15,PAPER,1)
  label("С РАНГА 2",x+161,y+283,13,YELLOW,1)
  label(["После щита урон ×2","Слом щита поднимает павших","Связка ускоряет отряд"][i],x+161,y+304,15,PAPER,1)
  box(x+9,y+314,304,39,YELLOW if my==i else hue)
  label("%d    /    %s    •    %d"%[i+1,"МОЙ ГОЛОС" if my==i else "ГОЛОСОВ",d.counts[i]],x+161,y+341,18,INK,1)
 label("1    2    3      •      ГОЛОСОВАНИЕ     %d с"%ceili(d.left),640,624,23,YELLOW,1,5)
 label("Бой приостановлен до конца голосования",640,657,17,PAPER,1,4)

func guide_open():
 return not root.pause and (Input.is_physical_key_pressed(KEY_TAB) or (root.qa and root.args.has("--guide")))

func combo_guide():
 box(0,0,1280,720,Color(0,0,0,.42))
 frame(237,60,806,588,Color("201d37"),YELLOW)
 label("СИЛА ОТРЯДА",640,112,36,YELLOW,1,5)
 label("Ударьте по одной цели разными стихиями за 1,4 секунды",640,145,18,PAPER,1)
 for i in range(4):
  var x=263+i*193
  icon(gears[i],x,166,32)
  icon(gears[i+4],x+30,166,32)
  label(FAMILY[i],x+69,190,18,Color(TINT[i]))
 for i in range(4):
  for j in range(i+1,4):
   var k=PAIRS[i][j]
   var y=213+k*45
   box(259,y,762,41,Color("34304e") if k%2==0 else Color("2b2844"))
   label(FAMILY[i]+" + "+FAMILY[j],275,y+27,17,PAPER)
   label(MIX[k],493,y+27,18,Color(MIX_COLOR[k]))
   label(MIX_FX[k],730,y+27,17,PAPER)
 label("Рывок    /    Пройди по следу друга за 1,25 с, чтобы ускориться",640,514,17,MINT,1)
 label("Кольца    /    Прыгни следом за другом за 4 с и получи 15 золота",640,546,17,MINT,1)
 label("Удар о землю    /    Приземлитесь рядом за 1,3 с для двойной волны",640,578,17,MINT,1)
 label("Отпусти TAB, чтобы закрыть    •    Игра продолжается",640,624,16,YELLOW,1)

func radar():
 var center=Vector2(1158,124)
 var p=root.me
 draw_circle(center,96,INK)
 draw_circle(center,90,Color(["283f34","562c26","244567","383356"][root.mapid]))
 for r in [31,61]:draw_arc(center,r,0,TAU,36,Color(1,1,1,.12),1.5)
 draw_arc(center,93,0,TAU,48,Color("9389a3"),2.0)
 if root.state.seal:
  var seal=root.state.seal
  for i in range(seal.pads.size()):
   if seal.mode==2 and i!=seal.index:continue
   var pad=seal.pads[i]
   var pos=center+(Vector2(pad.x-p.x,pad.z-p.z).rotated(root.yaw)*1.17).limit_length(85)
   draw_circle(pos,8,INK)
   draw_circle(pos,6,MINT if pad.lit else YELLOW)
 if root.state.baton and not root.state.baton.ready:
  var route=root.state.baton
  var last=center
  for i in range(int(route.index),4):
   var pad=route.pads[i]
   var pos=center+(Vector2(pad.x-p.x,pad.z-p.z).rotated(root.yaw)*1.17).limit_length(87)
   draw_dashed_line(last,pos,Color("ff94db"),2,4)
   draw_circle(pos,8 if i==route.index else 4,INK)
   draw_circle(pos,6 if i==route.index else 3,Color("ff57b3"))
   last=pos
 for g in root.state.gates:
  if p.id in g[3]:continue
  var v=Vector2(g[0]-p.x,g[1]-p.z).rotated(root.yaw)*1.17
  if v.length()<88:draw_arc(center+v,4.6,0,TAU,12,YELLOW if g[4] else Color("45ecff"),1.7)
 for a in root.state.sites:
  if a[4]:continue
  var off=Vector2(a[1]-p.x,a[2]-p.z).rotated(root.yaw)*1.17
  if off.length()<88:draw_circle(center+off,4.1,[YELLOW,MINT,Color("bb95ff"),Color("ff8427")][int(a[0])])
 for e in root.state.enemies:
  var off=Vector2(e[2]-p.x,e[3]-p.z).rotated(root.yaw)*1.17
  if off.length()<88:draw_circle(center+off,4 if e[1]==3 else 2.2,Color("ff5465"))
 for q in root.state.players:
  if q.id!=p.id:draw_circle(center+(Vector2(q.x-p.x,q.z-p.z).rotated(root.yaw)*1.17).limit_length(86),5,PAPER)
 draw_colored_polygon(PackedVector2Array([center+Vector2(0,-9),center+Vector2(6,6),center+Vector2(0,3),center+Vector2(-6,6)]),PAPER)
 label("Сундук",1086,237,13,YELLOW,1,4)
 label("Алтарь",1157,237,13,MINT,1,4)
 label("Прыжок",1227,237,13,Color("c8a5ff"),1,4)

func result():
 box(0,0,1280,720,Color("10102abd"))
 slab(262,108,756,515,INK,18)
 label("+%d ИСКР    /    СВЯЗКИ  %d    /    БОССЫ  %d"%[root.career.earned,root.state.bonds,root.state.trophies],640,449,18,MINT,1)
 label("Реакции   %d     /     Обвалы   %d     /     Кольца   %d     /     Эстафеты   %d"%[root.state.reactions,root.state.duets,root.me.flights,root.state.baton.wins],640,606,14,DIM,1)
 label("БУРЯ УКРОЩЕНА" if root.phase=="won" else "ОТРЯД ПАЛ",640,190,48,YELLOW,1)
 label("Уровень %d     /     Время %d сек."%[root.state.level,root.state.time],640,226,19,DIM,1)
 var i=0
 for p in root.state.players:
  label(p.name,304,280+i*49,19,Color(HUES[int(p.hero)]))
  label("%d урона   /   %d спас.   /   %d комбо"%[p.damage,p.saves,p.combo],969,280+i*49,17,PAPER,2)
  i+=1
 button("lobby","ВЕРНУТЬСЯ В ЛОББИ" if root.is_host() else "ЖДЁМ ВЕДУЩЕГО",414,470,452,57,true,root.is_host())
 button("leave","ВЫЙТИ",414,548,452,39)


func book():
 var c=root.career
 box(0,0,1280,720,Color("0c1024e9"))
 var tabs=["talents","mastery","tasks","settings"]
 for i in range(4):
  button("page_"+tabs[i],["КУЗНИЦА","МАСТЕРСТВО","ИСПЫТАНИЯ","НАСТРОЙКИ"][i],62+i*198,34,186,45,root.page==tabs[i],true,16)
 label("%d ИСКР"%c.funds,958,65,21,YELLOW,1)
 button("page_main","НАЗАД",1061,34,155,45)
 if root.page=="talents":
  label("Постоянные улучшения",62,146,37)
  label("Для всех героев   /   до 5 рангов",1212,143,17,MINT,2)
  for i in range(9):
   var x=62+(i%3)*390
   var y=177+int(i/3)*156
   var rank=c.ranks[i]
   var col=[Color("ff775c"),Color("7be1fb"),MINT][int(i/3)]
   slab(x,y,374,141,Color("2c2b47"))
   box(x,y+12,5,117,col)
   icon([badges[2],gears[0],gears[3],badges[3],badges[4],gears[7],gears[5],badges[1],gears[4]][i],x+16,y+14,49)
   label(c.TRAITS[i],x+79,y+38,21,col)
   label(c.DESC[i],x+79,y+63,15,PAPER)
   for j in range(5):slab(x+22+j*33,y+94,28,16,col if j<rank else INK,3)
   button("buy"+str(i),"МАКС." if rank==5 else "%d ИСКР"%c.price(i),x+211,y+84,143,36,true,rank<5 and c.funds>=c.price(i),15)
  label("Искры сохраняются даже после поражения. Улучшения действуют со следующего забега.",62,683,16,DIM)
 elif root.page=="mastery":
  for j in range(2):
   var x=62+j*585
   label(["Герои","Стартовое оружие"][j],x,139,28,MINT)
   var arr=[c.heroes,c.arms][j]
   for i in range(arr.size()):
    var y=167+i*56
    var rank=c.rank_of(arr[i])
    var need=60*(rank+1)*(rank+1)
    slab(x,y,563,49,Color("292942"))
    icon(faces[i] if not j else gears[i],x+7,y+3,43)
    label(NAMES[i] if not j else PERKS[9+i].to_upper(),x+63,y+30,16)
    label("РАНГ %d"%rank,x+198,y+30,14,YELLOW)
    bar(x+280,y+20,144,10,1.0 if rank>=10 else float(arr[i]-60*rank*rank)/(need-60*rank*rank),MINT)
    label("МАКС." if rank>=10 else "%d / %d"%[arr[i],need],x+546,y+30,14,DIM,2)
  label("За ранг героя   +2 ОЗ и +1,5% урона",62,651,16,MINT)
  label("За ранг оружия   +2,5% урона. На 10-м старт со II уровня.",647,651,15,MINT)
  label("Опыт дают время в бою, победы над врагами и спасения. Прогресс хранится на этом ПК.",62,691,15,DIM)
 elif root.page=="tasks":
  label("Испытания",62,146,37)
  label("Награды начисляются автоматически",1210,143,17,MINT,2)
  for i in range(8):
   var x=62+(i%2)*585
   var y=173+int(i/2)*120
   var n=mini(c.stats[c.KEYS[i]],c.NEED[i])
   slab(x,y,562,106,Color("282943"))
   label(c.TASKS[i],x+21,y+32,21)
   label("ГОТОВО" if n==c.NEED[i] else "+%d ИСКР"%c.PRIZE[i],x+540,y+32,17,MINT if n==c.NEED[i] else YELLOW,2)
   label(c.WHY[i],x+21,y+62,16,DIM)
   label("%d / %d"%[n,c.NEED[i]],x+540,y+62,16,PAPER,2)
   bar(x+21,y+77,519,11,float(n)/c.NEED[i],MINT)
  label("Победа в экспедиции на предельном риске открывает следующий ранг. За каждый ранг риска даём +25% искр.",62,684,15,DIM)
 else:
  label("Настройки",62,146,37)
  var opt=root.options
  var values=[str(opt[0]),"ВЫКЛ" if root.muted else str(opt[1]*10)+"%",str(opt[2])+"°",str([60,90,120,165,240][opt[3]])]
  for i in range(4,7):values.append("ВКЛ" if opt[i] else "ВЫКЛ")
  for i in range(7):
   var y=174+i*68
   slab(62,y,724,60,Color("262842"))
   label(["Чувствительность мыши","Громкость эффектов","Угол обзора","Лимит кадров","Тени","Частицы","Полный экран"][i],84,y+36,19)
   button("opt%d-"%i,"−",530,y+7,47,41)
   label(values[i],645,y+37,19,YELLOW,1)
   button("opt%d+"%i,"+",715,y+7,47,41)
  slab(814,174,402,466,INK)
  label("СВЯЗКИ ОТРЯДА",843,217,23,MINT)
  var lines=["Примените Q рядом друг с другом","за 4 секунды. Дистанция до 22 м.","","Искра, Вихрь и Гранит","усиливают общий удар.","Оплот и Росток лечат отряд.","Кодекс и Кремень заряжают","оружие и возвращают рывки.","","Трое поднимают павших.","Четверо поражают всю арену","и полностью лечат команду."]
  for i in range(lines.size()):label(lines[i],843,259+29*i,16,PAPER if i<9 else YELLOW)
  label("Изменения сохраняются сразу.   M   Звук     /     F11   Полный экран",62,682,16,DIM)


func title_screen():
 var c=root.career
 var id=root.hero
 var accent=Color(HUES[id])
 box(0,0,1280,720,Color("0a123119"))
 # Raised letters with a hand-set baseline and a bolt between words.
 draw_set_transform(Vector2(678,132),-.034,Vector2(1,1))
 for j in range(2):
  var text=["ГРОЗО","ХВАТ"][j]
  var off=-45 if not j else 44
  var side=2 if not j else 0
  var col=Color("fff4c7") if not j else Color("ffcf23")
  label(text,off,12,105,Color("76242c"),side,20)
  label(text,off,6,105,Color("df5933"),side,14)
  label(text,off,0,105,col,side,9)
 icon(bolt,-55,-92,111)
 draw_set_transform(Vector2.ZERO)
 label("ОТ ОДНОГО ДО ЧЕТЫРЁХ ИГРОКОВ",640,199,18,PAPER,1,6)
 frame(33,36,187,46,Color("30243a"),Color("efad3b"))
 icon(bolt,42,40,37)
 label("%d ИСКР"%c.funds,141,66,19,YELLOW,1)
 label("ВЕРСИЯ  0.10",1245,46,15,PAPER,2,5)
 # The first three unfinished challenges follow the local profile.
 frame(36,232,297,297,Color("19172aee"),Color("ad825c"))
 label("ИСПЫТАНИЯ",57,271,24,YELLOW,0,3)
 var n=0
 for i in range(c.NEED.size()):
  var value=c.stats[c.KEYS[i]]
  if value>=c.NEED[i]:continue
  var y=292+73*n
  label(c.TASKS[i],57,y+13,18,PAPER)
  label("+%d"%c.PRIZE[i],313,y+13,15,YELLOW,2)
  label(c.WHY[i],57,y+34,13,DIM)
  label("%d / %d"%[value,c.NEED[i]],313,y+34,13,MINT,2)
  bar(57,y+43,256,11,float(value)/c.NEED[i],MINT)
  n+=1
  if n==3:break
 if n==0:label("Все испытания пройдены!",57,333,17,MINT)
 label("Рекорд Бездны   %d"%c.stats.get("wave",0),183,566,16,PAPER,1,5)
 for i in range(4):
  var y=234+i*81
  var w=362 if i==0 else 334
  button(["page_setup","page_talents","page_mastery","page_tasks"][i],["ИГРАТЬ","КУЗНИЦА","МАСТЕРСТВО","ИСПЫТАНИЯ"][i],640-w*.5,y,w,59,i==0,true,31 if i==0 else 24)
 label("ПОБЕДЫ  %d     /     РЕКОРД  УР. %d"%[c.stats.wins,c.stats.best],640,569,16,PAPER,1,5)
 label(NAMES[id]+"   /   "+JOB[id].to_upper(),1040,580,23,accent,1,6)
 label("МАСТЕРСТВО   %d / 10"%c.rank_of(c.heroes[id]),1040,603,14,PAPER,1,4)
 box(0,627,1280,93,Color("101025cb"))
 box(0,627,1280,3,Color("100d23"))
 button("page_settings","НАСТРОЙКИ",35,649,189,43,false,true,17)
 button("menu","КЛАВИШИ",243,649,154,43,false,true,16)
 for i in range(7):
  var x=445+i*83
  var selected=i==id
  var y=632 if selected else 641
  var rect=Rect2(x,y,64,61)
  var hover=rect.has_point(get_local_mouse_position())
  var hue=Color(HUES[i])
  frame(x,y,64,61,hue.darkened(.55 if selected or hover else .79),YELLOW if selected else hue.darkened(.3))
  icon(faces[i],x+4,y+1,56)
  clicks.append([rect,"hero"+str(i)])
 button("leave","ВЫХОД",1091,649,154,43,false,true,17)

