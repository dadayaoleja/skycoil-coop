extends SceneTree
func _init():
 var c=load("res://career.gd").new()
 c.path="user://qa_"+str(Time.get_ticks_usec())+".cfg"
 assert(c.buy(0))
 assert(c.buy(1))
 assert(not c.buy(2))
 assert(c.funds==10)
 c.begin()
 var p={"hero":6,"starter":7,"ko":110,"combo":16,"relics":4,"saves":2}
 var s={"phase":"play","long":true,"tier":0,"level":5,"time":80,"cleared":0}
 assert(c.update(s,p).size()==2)
 var cash=c.funds
 c.update(s,p)
 assert(c.funds==cash)
 s.phase="won";s.cleared=3
 c.update(s,p)
 c.update(s,p)
 assert(c.stats.tier==1 and c.stats.wins==1 and c.heroes[6]>0)
 assert(c.save())
 var cc=load("res://career.gd").new()
 cc.path=c.path;cc.read()
 assert(cc.funds==c.funds and cc.stats==c.stats and cc.ranks==c.ranks)
 assert(cc.loadout(6,7)==c.loadout(6,7))
 for ext in ["",".bak"]:DirAccess.remove_absolute(c.path+ext)
 for h in [32,64]:
  var img=Image.create(64,h,false,Image.FORMAT_RGBA8)
  img.fill(Color.YELLOW)
  var m=load("res://skin.gd").new().make(ImageTexture.create_from_image(img))
  assert(m.get_child_count()==6)
  assert(m.get_node("head").get_child_count()==2)
  m.free()
 print("CAREER AND SKINS OK")
 quit()
