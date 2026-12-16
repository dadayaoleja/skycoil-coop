extends RefCounted
const TRAITS=["Сердце","Натиск","Темп","Стремительность","Разгон","Магнит","Связь","Броня","Удача"]
const DESC=["+8 к максимуму ОЗ","+4,5% к урону","+4,75% к темпу атак","+0,33 к скорости","Быстрее рывок и Q","+1 м к сбору опыта","Сильнее парная нить","−3% входящего урона","+1 замена карт"]
const TASKS=["Первая сотня","Слаженность","Охотник","Коллекционер","Спасатель","Покоритель","Ветеран","Гроза небес"]
const NEED=[100,15,5,30,5,1,10000,10]
const KEYS=["ko","combo","boss","relics","saves","long","ko","wins"]
const WHY=["Убить врагов","Комбо отряда","Одолеть боссов","Найти реликвии","Спасти друзей","Пройти экспедицию","Убить врагов","Завершить победой"]
const PRIZE=[60,100,150,120,120,250,350,500]
var ranks=[0,0,0,0,0,0,0,0,0]
var heroes=[0,0,0,0,0,0,0]
var arms=[0,0,0,0,0,0,0,0]
var stats={"ko":0,"combo":0,"boss":0,"relics":0,"saves":0,"long":0,"wins":0,"best":0,"tier":0}
var funds=90
var earned=0
var last={}
var path="user://career.cfg"
func read():
 if path=="":return
 var f=ConfigFile.new()
 if f.load(path)!=OK and f.load(path+".bak")!=OK:return
 for key in ["ranks","heroes","arms","stats","funds"]:
  set(key,f.get_value("profile",key,get(key)))
func save():
 if path=="":return true
 var f=ConfigFile.new()
 for key in ["ranks","heroes","arms","stats","funds"]:f.set_value("profile",key,get(key))
 if f.save(path+".new")!=OK:return false
 if FileAccess.file_exists(path):
  if DirAccess.rename_absolute(path,path+".bak")!=OK:return false
 return DirAccess.rename_absolute(path+".new",path)==OK
func price(i):
 return 40+30*ranks[i]+10*ranks[i]*ranks[i]
func buy(i):
 if ranks[i]>=5 or funds<price(i):return false
 funds-=price(i)
 ranks[i]+=1
 return save()
func rank_of(xp):
 return mini(10,int(sqrt(xp/60.0)))
func loadout(h,g):
 return ranks+[rank_of(heroes[h]),rank_of(arms[g])]
func begin():
 last={}
 earned=0
func update(s,p):
 if s.get("endless",false):stats.wave=maxi(stats.get("wave",0),int(s.get("trophies",s.cleared)))
 var current={"ko":int(p.ko),"combo":int(p.combo),"boss":int(s.get("trophies",s.cleared)),"relics":int(p.relics),"saves":int(p.saves),"wins":int(s.phase=="won"),"long":int(s.phase=="won" and s.long)}
 var score=int(p.ko/12)+int(s.time/12)+int(p.relics)*4+int(p.saves)*12+int(p.combo/3)+int(s.get("trophies",s.cleared))*45+current.wins*60+current.long*140
 var reward=int(score*(1+.25*s.tier))
 var xp=int(p.ko/3)+int(s.time/4)+int(s.get("trophies",s.cleared))*75+current.wins*90+int(p.saves)*12
 if reward==last.get("reward",0) and xp==last.get("xp",0) and s.phase=="play":return []
 var alerts=[]
 var extra=reward-last.get("reward",0)
 for i in range(NEED.size()):
  var key=KEYS[i]
  if stats[key]<NEED[i] and stats[key]+current[key]-last.get(key,0)>=NEED[i]:
   extra+=PRIZE[i]
   alerts.append(TASKS[i]+"   +"+str(PRIZE[i]))
 for k in current:stats[k]+=current[k]-last.get(k,0)
 stats.best=maxi(stats.best,int(s.level))
 if current.long:stats.tier=maxi(stats.tier,mini(3,int(s.tier)+1))
 funds+=extra
 earned+=extra
 var delta=xp-last.get("xp",0)
 heroes[int(p.hero)]+=delta
 arms[int(p.starter)]+=delta
 last=current
 last.reward=reward
 last.xp=xp
 return alerts
