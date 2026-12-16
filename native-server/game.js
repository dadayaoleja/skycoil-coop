'use strict'
const duos=[["storm","shield"],["storm","heal"],["storm","pull"],["storm","haste"],["storm","boss"],["storm","power"],["shield","heal"],["shield","ice"],["shield","haste"],["shield","boss"],["shield","power"],["heal","pull"],["heal","haste"],["heal","boss"],["heal","power"],["pull","haste"],["pull","boss"],["pull","power"],["haste","boss"],["haste","power"],["boss","power"]]
const dt=1/30, dist=(a,b)=>Math.hypot(a.x-b.x,a.z-b.z)
const alive=p=>p.online&&p.hp>0
const round=n=>Math.round(n*100)/100
function nearest(list,p,range,valid=()=>true){
 let best
 for(const v of list){if(!valid(v))continue
  const d=dist(p,v);if(d<range){best=v;range=d}}
 return best
}
function bound(p,r=46){
 let d=Math.hypot(p.x,p.z)
 if(d>r){p.x*=r/d;p.z*=r/d}
}
function lineDist(e,a,b){
 const x=b.x-a.x,z=b.z-a.z
 const t=Math.min(1,Math.max(0,((e.x-a.x)*x+(e.z-a.z)*z)/(x*x+z*z||1)))
 return Math.hypot(e.x-a.x-t*x,e.z-a.z-t*z)
}
function reset(p,i){
 Object.assign(p,{x:(i%2-.5)*3,z:Math.floor(i/2)*3,y:0,vy:0,dx:0,dz:-1,hp:100,max:100,
  rallyCD:0,aura:0,fury:0,guard:1.5,cd:0,dash:0,boost:0,ping:0,attack:0,blink:0,help:0,ko:0,saves:0,combo:0,
  jumpBuffer:0,edge:0,tailwind:0,flights:0,vx:0,vz:0,velocity:0,slope:0,gold:0,items:[0,0,0,0,0,0],hops:0,landed:0,dive:0,slamCD:0,spring:0,shopHeld:false,pulse:0,aim:false,ax:0,ay:0,az:-1,wall:0,grip:1.22,kick:0,nx:0,nz:0,air:false,loadout:[{id:p.starter,rank:1,wait:0}],queue:[],assists:0,slide:0,skid:0,rerolls:2,damage:0,launch:0,jumps:0,speed:0,relics:0,picks:[],mods:Array(9).fill(0),keys:{x:0,z:0,buttons:0},press:0})
}
class Room{
 constructor(){
  this.version=3;this.endless=false;this.long=false;this.tier=0;this.players=[];this.seq=0;this.map=0;this.lobby()
 }
 lobby(){
  this.baton=null
  this.legacy=[0,0,0];this.draft=null;this.seal=null;this.scoutAt=120;this.scout=false;this.trophies=0
  this.cohesion=0;this.rank=0;this.wakes=[];this.gates=[];this.reactions=0;this.duets=0;this.lastSlam=null;this.mixTimes={}
  this.chain=[];this.window=0;this.bonds=0;this.nextBoss=300;this.cleared=0;this.nextElite=60;this.talents=[0,0,0];this.teamGoal=100;this.energy=0;this.ballot=0;this.votes={};this.sites=[];this.radius=this.map===3?170:150+this.map*30;this.time=0;this.phase='lobby';this.enemies=[];this.links=[];this.gems=[];this.fx=[];this.hazards=[]
  this.xp=0;this.level=1;this.goal=12;this.spawn=0;this.boss=false;this.players.forEach(reset)
 }
 add(name,hero,starter=hero){
  const p={id:++this.seq,name,hero,starter,online:true};reset(p,this.players.length)
  this.players.push(p);return p
 }
 profile(p,data){
  if(this.phase!=='lobby'||this.version<4||!Array.isArray(data))return
  p.build=Array.from({length:11},(_,i)=>Number.isInteger(data[i])?Math.max(0,Math.min(i>=9?10:5,data[i])):0)
 }
 start(){
  if(this.phase!=='lobby')return
  this.lobby();this.phase='play';this.size=this.players.length
  for(const p of this.players){
   const b=p.build||Array(11).fill(0)
   p.max=p.hp=100+8*b[0]+2*b[9]
   p.rerolls+=b[8]
   p.mods[1]=.25*b[2];p.mods[3]=.3*b[3];p.mods[4]=.3*b[4];p.mods[5]=.5*b[5];p.mods[6]=.5*b[6]
   if(b[10]>=10)p.loadout[0].rank=2
  }
  if(this.version>=10)this.route()
  for(let i=0;i<36;i++){
   const a=i*2.39996+this.map*1.25,rad=i===0?16:(.16+.76*Math.sqrt(i/36))*this.radius
   this.sites.push({type:[0,1,2,0,1,0,2,0,0][i%9],x:round(rad*Math.sin(a)),z:round(-rad*Math.cos(a)),progress:0,done:false})
  }
  if(this.version>=5)for(let i=0;i<18;i++){
   const a=i*2.4-.83,r=i===0?12:i<6?26+i*3:(.3+.6*i/18)*this.radius
   this.sites.push({type:3,item:i%6,x:round(r*Math.sin(a)),z:round(-r*Math.cos(a)),progress:0,done:false})
  }
  if(this.version>=6)for(let i=0;i<20;i++){
   const a=(i%5)*Math.PI*.4+.24*Math.floor(i/5),rad=12+Math.floor(i/5)*32
   const x=round(rad*Math.sin(a)),z=round(-rad*Math.cos(a))
   this.gates.push({x,z,h:this.floor(x,z)+3.4,until:0,seen:[]})
  }
  for(let i=0;i<6+this.size*2;i++)this.summon(0,11+Math.random()*9)
 }
 input(id,k){
  const p=this.players.find(v=>v.id===id);if(!p||this.phase!=='play')return
  p.press|=k.buttons&~p.keys.buttons;p.keys=k
 }
 maxRank(){return this.version>=5?Math.min(8,4+this.cleared):4}
 modifier(){return this.version>=5&&this.cleared?(this.cleared-1)%3+1:0}
 offer(p,level){
  const held=new Map(p.loadout.map(w=>[w.id,w.rank]))
  const pool=p.mods.map((_,i)=>i),out=[]
  const draw=arr=>arr.splice(Math.floor(Math.random()*arr.length),1)[0]
  if(level%2===0){
   const own=p.loadout.filter(w=>w.rank<this.maxRank()).map(w=>9+w.id)
   const fresh=p.loadout.length===3?[]:Array.from({length:8},(_,i)=>i).filter(i=>!held.has(i)).map(i=>i+9)
   if(own.length)out.push(draw(own))
   while(out.length<3&&(fresh.length||own.length))out.push(draw(fresh.length?fresh:own))
  }
  while(out.length<3)out.push(draw(pool))
  return out
 }
 reroll(id){
  const p=this.players.find(q=>q.id===id)
  if(this.phase!=='play'||!p?.picks.length||p.rerolls<=0)return
  const prev=p.picks[0]
  for(let i=0;i<20;i++){
   const next=this.offer(p,p.queue[0])
   if(next.some(v=>!prev.includes(v))){p.rerolls--;p.picks[0]=next;return}
  }
  this.fx.push(['same',p.id])
 }
 charge(n){
  if(this.phase!=='play'||this.talents.every(v=>v>=4))return
  this.energy=Math.min(this.teamGoal,this.energy+n)
  if(this.energy>=this.teamGoal&&!this.ballot){
   this.ballot=13;this.votes={};this.fx.push(['ballot'])
  }
 }
 vote(id,i){
  if(this.draft)return
  if(!this.ballot||!Number.isInteger(i)||i<0||i>2||this.talents[i]>=4||!this.players.some(p=>p.id===id&&p.online))return
  this.votes[id]=i
 }
 tally(){
  const result=[0,0,0]
  for(const p of this.players)if(p.online&&this.votes[p.id]!=null)result[this.votes[p.id]]++
  return result
 }
 council(){
  if(!this.ballot)return
  this.ballot-=dt
  const active=this.players.filter(p=>p.online)
  if(this.ballot>0&&!active.every(p=>this.votes[p.id]!=null))return
  const counts=this.tally()
  const choices=[0,1,2].filter(i=>this.talents[i]<4)
  const top=Math.max(...choices.map(i=>counts[i]))
  const tied=choices.filter(i=>counts[i]===top)
  const i=tied.includes(this.votes[this.host])?this.votes[this.host]:tied.sort((a,b)=>this.talents[a]-this.talents[b])[0]
  this.talents[i]++
  if(i===1)for(const p of this.players){p.max+=18;if(p.hp>0)p.hp=Math.min(p.max,p.hp+35)}
  this.fx.push(['talent',i,this.talents[i]])
  this.ballot=0;this.votes={};this.energy=0;this.teamGoal+=35+20*(this.size-1)
 }
 // Element order: flame, wind, frost, storm. Four families, six pairs.
 recipe(a,b){
  return [[-1,0,1,2],[0,-1,3,4],[1,3,-1,5],[2,4,5,-1]][a%4][b%4]
 }
 reaction(p,q,e,id){
  const key=Math.min(p.id,q.id)+'/'+Math.max(p.id,q.id)
  if(this.time<(this.mixTimes[key]||0))return
  this.mixTimes[key]=this.time+2.2
  this.unite(1);this.reactions++;this.charge(5)
  this.fx.push(['mix',id,round(e.x),round(e.z),p.id,q.id])
  const targets=this.enemies.filter(v=>v.hp>0&&dist(e,v)<8)
  const damage=1+Math.min(4,this.level*.038)
  if(id===0)for(const v of targets)this.hit(v,34*damage,p)
  if(id===1){
   for(const v of targets)v.ice=Math.max(v.ice||0,1.6)
   for(const hero of [p,q])hero.hp=Math.min(hero.max,hero.hp+7)
  }
  if(id===2)this.hit(e,99*damage,p)
  if(id===3)for(const v of targets){
   if(v.kind!==3&&!v.elite){v.x+=(e.x-v.x)*.66;v.z+=(e.z-v.z)*.66}
   v.ice=Math.max(v.ice||0,1.15)
  }
  if(id===4)for(const hero of [p,q]){
   hero.tailwind=Math.max(hero.tailwind,2)
   hero.dash=Math.max(0,hero.dash-1.8);hero.cd=Math.max(0,hero.cd-1)
  }
  if(id===5){
   for(const hero of [p,q])hero.guard=Math.max(hero.guard,1.25)
   for(const v of targets.slice(0,5))this.hit(v,24*damage,p)
  }
 }
 fly(p){
  for(const g of this.gates){
   if(g.until&&this.time>=g.until){g.until=0;g.seen=[]}
   if(!p.air||Math.abs(p.y-g.h)>1.95||dist(g,p)>2.45||g.seen.includes(p.id))continue
   const relay=g.seen.length&&this.time<g.until-14
   if(!g.until)g.until=this.time+18
   g.seen.push(p.id);p.gold+=relay?15:7;p.flights++
   p.tailwind=2.6;p.jumps=1;p.dash=0
   if(relay)this.unite(3)
   this.charge(relay?12:4)
   this.fx.push(['gate',p.id,relay?15:7])
  }
 }
 afterSlam(p){
  const old=this.lastSlam
  if(old&&old.id!==p.id&&this.time-old.time<=1.3&&dist(old,p)<=16){
   const q=this.players.find(v=>v.id===old.id&&alive(v))
   if(q){
    this.unite(5);this.duets++;this.lastSlam=null;this.charge(18)
    for(const v of [p,q]){v.guard=Math.max(1.6,v.guard);v.slamCD=0}
    for(const e of this.enemies)if(lineDist(e,old,p)<10)this.hit(e,160+3*this.level,p)
    this.fx.push(['duet',old.x,old.z,p.x,p.z]);return
   }
  }
  this.lastSlam={x:p.x,z:p.z,time:this.time,id:p.id}
 }
 mark(p,e,k){
  if(e.hp<=0)return
  if(this.version>=6&&k!==undefined){
   if(e.lastHero&&e.lastHero!==p.id&&this.time-e.touched<1.4&&e.element!==undefined){
    const q=this.players.find(v=>v.id===e.lastHero&&alive(v)),id=this.recipe(k,e.element)
    if(q&&id!==-1)this.reaction(p,q,e,id)
   }
   e.element=k
  }
  if(e.lastHero&&e.lastHero!==p.id&&this.time-e.touched<1.4&&this.time>=(e.nextBurst||0)){
   e.nextBurst=this.time+2.5
   this.charge(5)
   p.assists++
   this.fx.push(['resonate',round(e.x),round(e.z)])
   this.hit(e,14+this.talents[0]*10,p)
  }
  e.lastHero=p.id;e.touched=this.time
 }
 cast(p,w){
  const k=w.id,r=w.rank,aw=r>=4
  const range=[21,16,8,17,24,20,10,18][k]+r*1.4
  const list=this.enemies.filter(e=>e.hp>0&&dist(e,p)<range).sort((a,b)=>dist(p,a)-dist(p,b))
  if(!list.length){w.wait=.12;return}
  w.wait=[1.45,1.73,2.9,2.05,2.14,1.44,3.1,2.4][k]/(1+.12*(r-1)+.06*this.talents[2]+.057*p.mods[1])
  const head=list[0],scale=(1+.32*(r-1))*(1+(k===p.starter?.025*(p.build?.[10]||0):0))
  const show=(a,b,rad)=>this.fx.push(['cast',p.id,k,r,round(a.x),round(a.z),round(b.x),round(b.z),round(rad)])
  const strike=(v,n)=>{this.mark(p,v,k);this.hit(v,n*scale,p)}
  if(k===0){
   for(const v of (aw?[head,list[list.length-1]]:[head])){
    const rad=3.5+r*.55;show(p,v,rad)
    for(const e of this.enemies)if(dist(v,e)<rad)strike(e,24)
   }
  }else if(k===1){
   const reach=range/(dist(p,head)||1)
   const end={x:p.x+(head.x-p.x)*reach,z:p.z+(head.z-p.z)*reach}
   show(p,end,1+r*.36)
   for(const e of list)if(lineDist(e,p,end)<1+r*.36)strike(e,aw?48:26)
  }else if(k===2){
   show(p,p,range)
   for(const e of list){e.ice=aw?2.8:1.6;strike(e,16)}
  }else if(k===3){
   let prev=p
   const seen=new Set()
   for(let i=0;i<(aw?10:r+2);i++){
    const e=nearest(this.enemies,prev,i?8:range,v=>v.hp>0&&!seen.has(v))
    if(!e)break
    show(prev,e,0);seen.add(e);strike(e,22);prev=e
   }
  }else if(k===4){
   const target=list.find(e=>e.kind===3)||list.reduce((a,b)=>a.hp>b.hp?a:b)
   show(p,target,0);strike(target,aw?92:57)
  }else if(k===5){
   for(const e of list.slice(0,aw?7:r+1)){show(p,e,0);strike(e,15)}
  }else if(k===6){
   show(p,p,range)
   for(const e of list)strike(e,18)
   for(const q of this.players)if(alive(q)&&dist(p,q)<=range){
    q.hp=Math.min(q.max,q.hp+2*r)
    if(aw)q.guard=Math.max(q.guard,.65)
   }
  }else{
   const rad=4+r*.68
   show(p,head,rad)
   for(const e of this.enemies)if(dist(e,head)<=rad){
    if(e.kind!==3&&!e.elite){e.x+=(head.x-e.x)*.68;e.z+=(head.z-e.z)*.68}
    strike(e,aw?43:21)
   }
  }
 }


 gain(n){
  this.xp+=n
  while(this.xp>=this.goal){
   this.xp-=this.goal;this.goal+=6+4*(this.size-1);this.level++
   for(const p of this.players){
    p.queue.push(this.level);p.picks.push(p.queue.length===1?this.offer(p,this.level):[]);if(p.hp>0)p.hp=Math.min(p.max,p.hp+8)
   }
   this.fx.push(['up'])
  }
 }
 pick(id,i){
  if(this.draft)return
  const p=this.players.find(p=>p.id===id)
  if(!p?.picks.length||!Number.isInteger(i)||i<0||i>2||this.phase!=='play')return
  const m=p.picks.shift()[i];p.queue.shift()
  if(m>=9){
   const w=p.loadout.find(k=>k.id===m-9)
   if(w)w.rank=Math.min(this.maxRank(),w.rank+1)
   else if(p.loadout.length<3)p.loadout.push({id:m-9,rank:1,wait:0})
   this.fx.push(['equip',id,m-9,w?w.rank:1])
  }else p.mods[m]++
  if(p.picks.length)p.picks[0]=this.offer(p,p.queue[0])
  if(m===2){p.max+=30;if(p.hp>0)p.hp+=30}
 }
 summon(kind,r){
  const targets=this.players.filter(alive),target=targets[Math.floor(Math.random()*targets.length)]
  if(!target||this.enemies.length>=135)return
  const a=Math.random()*Math.PI*2,hp=kind===3?Math.round([10500,22500,41000][Math.min(2,this.cleared)]*(this.version>=4?1.12+.54*(this.size-1):this.size)*(1+.28*this.tier)*(1+Math.max(0,this.cleared-2)*.53)):Math.round([20,68,30][kind]*(1.1+this.time/95)*(this.map===2?1.2:1)*(1+.28*this.tier))
  const e={id:++this.seq,kind,hp,max:hp,x:target.x+Math.sin(a)*r,z:target.z+Math.cos(a)*r,cd:1.2,flash:0,charge:0}
  bound(e,this.radius);this.enemies.push(e);return e
 }
 power(p,dmg){
  return Math.round(dmg*(1+.12*this.legacy[0])*(p.aura&1?1.12:1)*(p.fury>0?1.35:1)*(1+.2*Math.min(10,p.mods[0]))*(1+.045*(p.build?.[1]||0)+.015*(p.build?.[9]||0))*(1+.13*p.items[0]+(p.air?.12*p.items[1]:0)+.035*p.hops))
 }
 hit(e,dmg,p){
  if(e.hp<=0)return
  dmg=this.power(p,dmg*(p.aura&8&&e.ice>0?1.35:1)*(p.aura&32&&(e.elite||e.kind===3)?1.25:1))
  if(e.shell>0){
   const solo=this.players.filter(alive).length<=1
   if(solo||(e.shellId&&e.shellId!==p.id&&this.time-e.shellAt<=2)){
    e.shell--
    if(!e.shell){
     e.ice=Math.max(e.ice||0,3);this.unite(5);this.charge(15)
     this.fx.push(['crack',e.x,e.z])
    }
   }
   e.shellAt=this.time;e.shellId=p.id
   if(e.shell)dmg=Math.max(1,Math.round(dmg*.25))
  }
  if(this.version>=8&&e.kind===3){
   if(this.seal?.id===e.id)return
   if(e.exposed>this.time)dmg=Math.round(dmg*(this.legacy[0]>=2?2:1.5))
   const threshold=Math.ceil(e.max*.6)
   if(!e.locked&&e.hp-dmg<=threshold){dmg=e.hp-threshold;this.openSeal(e)}
  }
  p.damage+=Math.min(e.hp,dmg);e.hp-=dmg;e.flash=.11
  if(e.hp>0)return
  if(this.version>=5){
   for(const v of this.players)if(v.online)v.gold+=e.kind===3?65:e.elite?22:e.kind===1?3:1
   if(p.items[2]&&(p.ko+1)%7===0)p.hp=Math.min(p.max,p.hp+3*p.items[2])
  }
  p.ko++;this.fx.push(['pop',round(e.x),round(e.z),e.kind])
  if(e.kind!==3)this.charge(e.elite?30:1)
  if(e.elite){this.gain(Math.ceil(this.goal*.45));this.fx.push(['slain'])}
  if(e.kind===3){
   if(this.version>=8){
    this.trophies++
    if(e.scout||this.endless||(this.long&&this.cleared<2)){
     this.draft={left:15,picks:{},counts:[0,0,0]}
     this.hazards=[]
    }
    if(e.scout){
     this.boss=false;this.scout=false;this.nextBoss=Math.max(this.nextBoss,Math.ceil(this.time)+45)
     for(const q of this.players)if(q.online){if(!q.hp){q.x=p.x;q.z=p.z;q.y=p.y}q.hp=q.max;q.guard=5}
     this.gain(this.goal);return
    }
   }
   this.cleared++
   if(!this.long||(this.cleared>=3&&!this.endless)){this.phase='won';return}
   this.nextElite=Math.floor(this.time/60+1)*60
   this.nextBoss=this.endless&&this.cleared>=3?Math.ceil(this.time)+Math.max(90,180-this.cleared*10):Math.max(300*(this.cleared+1),Math.ceil(this.time)+120)
   this.scoutAt=Math.ceil(this.time+(this.nextBoss-this.time)*.45)
   this.boss=false;this.hazards=[]
   for(const s of this.sites){s.done=false;s.progress=0}
   for(const q of this.players){
    if(q.hp<=0){q.x=p.x;q.z=p.z;q.y=p.y}
    q.hp=q.max;q.guard=5;q.rerolls++
   }
   this.gain(this.goal);this.charge(60);this.fx.push(['stage',this.cleared+1]);return
  }
  const value=[2,5,3][e.kind]
  if(this.gems.length>=120)this.gain(this.gems.shift().value)
  this.gems.push({x:e.x,z:e.z,value})
  if(p.mods[7])p.hp=Math.min(p.max,p.hp+p.mods[7]*1.25)
 }
 hurt(p,n){
  if(!alive(p)||p.guard>0||p.blink>0)return
  n=Math.round(n*(p.aura&2?.78:1)*(1+.15*this.tier+.1*this.cleared)*(1-.03*(p.build?.[7]||0)))
  p.hp=Math.max(0,p.hp-n);p.blink=.65+.09*p.items[4];p.dive=0
  this.fx.push(['ouch',p.id,n])
  if(!p.hp){p.y=this.floor(p.x,p.z);p.vy=0;p.wall=0;p.ping=6;this.links=this.links.filter(l=>l.a!==p.id&&l.b!==p.id)}
 }
 candidate(p){
  const free=q=>!this.links.some(l=>l.a===q.id||l.b===q.id)
  return free(p)&&nearest(this.players,p,14+this.talents[0]*2,q=>q.id!==p.id&&alive(q)&&free(q))
 }
 rush(p){
  p.dash=3.2/(1+.15*p.mods[4]+.1*this.talents[2]);p.boost=.19;p.speed=5;p.guard=Math.max(p.guard,.38)
  p.rx=p.dx;p.rz=p.dz
  if(this.version>=6)this.wakes.push({id:p.id,x:p.x,z:p.z,y:p.y,dx:p.dx,dz:p.dz,until:this.time+1.25,used:[]})
  const link=this.links.find(l=>l.b===p.id)
  if(link){
   const a=this.players.find(q=>q.id===link.a)
   if(a&&alive(a)){
    this.fx.push(['arc',a.x,a.z,p.x,p.z]);p.combo++;a.combo++;this.unite(2);this.charge(22)
    for(const e of this.enemies)if(lineDist(e,a,p)<4.5)this.hit(e,118+32*p.mods[6]+48*this.talents[0],p)
    this.links=this.links.filter(l=>l!==link);return
   }
  }
  if(this.links.some(l=>l.a===p.id))return
  const b=this.candidate(p)
  this.links.push({a:p.id,b:b?.id||0,x:p.x,z:p.z,life:3,tick:0})
 }
 unite(n){
  if(this.version<7||this.size<2||this.phase!=='play'||this.rank===3)return
  this.cohesion=Math.min(200,this.cohesion+n)
  const rank=[30,90,200].filter(x=>this.cohesion>=x).length
  if(rank>this.rank){this.rank=rank;this.fx.push(['rank',rank])}
 }
 auras(){
  for(const p of this.players){
   p.aura=0
   if(!alive(p))continue
   for(const q of this.players)if(q!==p&&alive(q)&&dist(p,q)<=(this.rank?18:12))p.aura|=1<<q.hero
   if(p.aura&4)p.hp=Math.min(p.max,p.hp+2*dt)
   if(p.aura&16)p.cd=Math.max(0,p.cd-.25*dt)
   p.fury=Math.max(0,p.fury-dt)
  }
 }
 duet(p,q){
  const i=Math.min(p.hero,q.hero),j=Math.max(p.hero,q.hero)
  this.unite(4)
  if(i===j)return
  const id=i*(13-i)/2+j-i-1
  const effects=duos[id]
  this.fx.push(['pair',p.id,q.id,id])
  const scale=1+.15*this.talents[0]+(this.rank>=2?.5:0)
  for(const v of [p,q]){
   if(effects.includes('shield'))v.guard=Math.max(v.guard,5+.5*this.talents[1])
   if(effects.includes('heal'))v.hp=Math.min(v.max,v.hp+25+6*this.talents[1])
   if(effects.includes('power'))v.fury=5+this.talents[0]
   if(effects.includes('haste'))v.cd=Math.max(0,v.cd-2-.25*this.talents[2])
  }
  const mid={x:(p.x+q.x)/2,z:(p.z+q.z)/2}
  const targets=this.enemies.filter(e=>e.hp>0&&dist(e,mid)<19)
  const first=targets.find(e=>e.kind===3)||targets.find(e=>e.elite)||targets[0]
  for(const e of targets){
   if(effects.includes('pull')&&e.kind!==3&&!e.elite){e.x+=(mid.x-e.x)*.8;e.z+=(mid.z-e.z)*.8}
   if(effects.includes('ice'))e.ice=Math.max(e.ice||0,4)
   if(effects.includes('storm'))this.hit(e,85*scale,p)
   if(effects.includes('boss')&&first===e)this.hit(e,300*scale,p)
  }
 }
 linkSkill(p){
  if(this.version<4||this.size===1)return
  if(!this.window)this.chain=[]
  if(this.chain.includes(p.id))return
  const near=this.players.filter(v=>alive(v)&&this.chain.includes(v.id)&&dist(p,v)<=(this.rank?28:22))
  if(this.chain.length&&!near.length)return
  this.chain.push(p.id)
  const n=this.chain.length
  if(n===1){this.window=4;return}
  this.bonds++;this.charge(8*n)
  if(this.legacy[2]>=2)for(const v of this.players)if(alive(v)){v.tailwind=3;v.dash=0}
  const group=this.players.filter(v=>this.chain.includes(v.id))
  const support=group.some(v=>v.hero===1||v.hero===2)
  const tech=group.some(v=>v.hero===4||v.hero===6)
  const burst=group.some(v=>v.hero===0||v.hero===3||v.hero===5)
  if(this.version>=7){
   for(const q of near)this.duet(p,q)
   if(this.rank>=2)for(const v of group)if(alive(v))v.hp=Math.min(v.max,v.hp+8+this.talents[1]*2)
   if(this.rank===3&&n===2)for(const v of group)v.cd=Math.max(0,v.cd-1)
   if(this.rank===3&&n>2)p.cd=Math.max(0,p.cd-1)
  }
  this.fx.push(['fusion',p.id,n,support,tech,burst])
  for(const v of this.players.filter(q=>q.online)){
   if((n>=3||v.ping>0)&&!v.hp){v.x=p.x;v.z=p.z;v.y=p.y;v.hp=Math.ceil(v.max*.4);p.saves++}
   if(!v.hp)continue
   v.guard=Math.max(v.guard,.75*n)
   if(support)v.hp=Math.min(v.max,v.hp+12*n)
   if(tech){v.dash=0;for(const w of v.loadout)w.wait=0}
   if(n===4)v.hp=v.max
  }
  for(const e of this.enemies){
   if(n===4||group.some(q=>dist(e,q)<12+n*2)||near.some(q=>lineDist(e,p,q)<5)){
    e.ice=Math.max(e.ice||0,n*.65)
    this.hit(e,[0,0,110,230,520][n]*(burst?1.55:1),p)
   }
  }
  if(n>=this.players.filter(alive).length){this.window=0;this.chain=[]}
 }
 skill(p){
  p.cd=10/(1+.1*this.legacy[2]+.18*p.mods[4]+.12*this.talents[2])
  this.linkSkill(p)
  this.fx.push(['skill',p.x,p.z,p.hero])
  for(const q of this.players.filter(alive)){
   if(dist(p,q)>13)continue
   if(p.hero===6){for(const w of q.loadout)w.wait=0;q.guard=Math.max(1.25,q.guard)}
   if(p.hero===4)q.dash=0
   if(p.hero===5&&p===q)q.guard=Math.max(2,q.guard)
   if(p.hero===1)q.guard=Math.max(4,q.guard)
   if(p.hero===2)q.hp=Math.min(q.max,q.hp+44)
  }
  for(const e of this.enemies){
   const d=dist(e,p)
   if(d>[14,8,9,17,16,10,12][p.hero])continue
   if(p.hero===3&&e.kind!==3){e.x=p.x+(e.x-p.x)*.24;e.z=p.z+(e.z-p.z)*.24}
   this.hit(e,[75,46,28,52,56,93,38][p.hero],p)
  }
 }
 fire(p){
  const range=[16,9,15,13,18,10,15][p.hero]+p.mods[5]*2
  const targets=this.enemies.filter(e=>e.hp>0&&dist(e,p)<range).sort((a,b)=>dist(a,p)-dist(b,p))
  if(!targets.length)return
  p.attack=[.48,.84,.64,.57,.29,.78,.6][p.hero]/(1+.14*Math.min(7,p.mods[1]))
  const limit=1+p.mods[8]+(p.hero===3?2:p.hero===6?1:0)
  for(const e of targets.slice(0,limit)){
   const dmg=[19,38,25,11,12,46,15][p.hero]
   this.fx.push(['shot',p.id,round(e.x),round(e.z),p.hero,this.power(p,dmg),e.kind])
   this.hit(e,dmg,p)
   if(p.hero===5)for(const q of targets)if(q!==e&&lineDist(q,p,e)<2.2)this.hit(q,24,p)
   if(p.hero===1)for(const q of targets)if(q!==e&&dist(q,e)<3.6)this.hit(q,23,p)
   if(p.hero===0&&targets[1]&&dist(e,targets[1])<4)this.hit(targets[1],8,p)
   if(p.hero===2&&Math.random()<.28)p.hp=Math.min(p.max,p.hp+3)
  }
 }
 floor(x,z){
  if(this.map!==3)return 0
  const a=Math.floor(x/20),b=Math.floor(z/20)
  if(Math.abs(x-a*20-10)>6.5||Math.abs(z-b*20-10)>6.5)return 0
  return 3.5+Math.abs(7*a+3*b)%4*1.55
 }
 traverse(p,x,z){
  const go=(axis,change)=>{
   if(!change)return
   const next=this.floor(p.x+(axis==='x'?change:0),p.z+(axis==='z'?change:0))
   if(next>p.y+.29){
    if((p.y>.08||p.vy>0)&&p.grip>0&&!p.kick){
     p.nx=axis==='x'?-Math.sign(change):0;p.nz=axis==='z'?-Math.sign(change):0
     const across=axis==='x'?z:x
     p.wall=Math.abs(across)>.04?1:2
     p.grip-=dt
     p.vy=Math.max(p.vy,p.wall===1?1.7:10.7)
     p.speed=6
    }
    return
   }
   p[axis]+=change
  }
  p.wall=0
  go('x',x);go('z',z);bound(p,this.radius)
  const h=this.floor(p.x,p.z)
  p.vy-=27*dt;p.y=Math.max(h,p.y+p.vy*dt);p.air=p.y>h+.001
  if(!p.air){p.vy=0;p.jumps=0;p.wall=0;p.grip=1.22}
 }
 terrain(x,z){
  if(this.map===3)return this.floor(x,z)
  let h=Math.sin(x*.065+this.map)*Math.cos(z*.055)*3.9+Math.sin(z*.104+x*.036)*1.6+Math.sin((x-z)*.147)*.55
  if(this.map===1)h+=3*Math.tanh(Math.sin(x*.079+Math.sin(z*.071))*3)
  if(this.map===2)h+=2.1*Math.abs(Math.sin((x+z)*.085))
  const t=Math.max(0,Math.min(1,(Math.hypot(x,z)-6)/26))
  return h*t*t*(3-2*t)*(1+this.map*.19)
 }
 pulseShot(p,buttons){
  p.pulse=Math.max(0,p.pulse-dt)
  p.aim=!!(p.keys.buttons&128)
  const {ax,ay,az}=p.keys,len=Math.hypot(ax,ay,az)
  if(!(len>.01&&Number.isFinite(len)))return
  p.ax=ax/len;p.ay=ay/len;p.az=az/len
  if(!((buttons|p.keys.buttons)&64)||p.pulse)return
  p.pulse=.29/(1+.05*Math.min(6,p.mods[1]))
  const y=(this.map===3?0:this.terrain(p.x,p.z))+p.y+(p.slide?.75:1.31)
  let depth=48,victim
  for(let t=.25;t<48;t+=.25){
   if(this.terrain(p.x+p.ax*t,p.z+p.az*t)>y+p.ay*t){depth=t;break}
  }
  for(const e of this.enemies){
   if(e.hp<=0)continue
   const x=e.x-p.x,z=e.z-p.z,h=this.terrain(e.x,e.z)+[.81,1.2,2.2,3.1][e.kind]*(e.elite?1.6:1)-y
   const t=x*p.ax+h*p.ay+z*p.az
   if(t<0||t>=depth)continue
   if(Math.hypot(x-t*p.ax,h-t*p.ay,z-t*p.az)<[.94,1.43,.95,3.3][e.kind]*(e.elite?1.6:1)){
    depth=t;victim=e
   }
  }
  const damage=victim?(p.aim?19:13):0
  if(victim)this.hit(victim,damage,p)
  this.fx.push(['pulse',p.id,round(p.x+depth*p.ax),round(y+depth*p.ay),round(p.z+depth*p.az),this.power(p,damage)])
 }
 momentum(p,x,z,d){
  const mag=Math.max(1,d)
  x/=mag;z/=mag
  const v=Math.hypot(p.vx,p.vz),u=v>.01?p.vx/v:x,w=v>.01?p.vz/v:z
  const gx=this.map===3?0:this.terrain(p.x-.5,p.z)-this.terrain(p.x+.5,p.z)
  const gz=this.map===3?0:this.terrain(p.x,p.z-.5)-this.terrain(p.x,p.z+.5)
  const grade=gx*u+gz*w
  p.slope=Math.round(Math.atan(grade)*180/Math.PI)
  const ground=!p.air&&p.vy<=0&&!p.boost
  const hold=ground&&(p.keys.buttons&32)
  const coast=p.slide&&v>4&&grade>-.16&&p.slide<1.05
  const start=v>=6&&grade>.085&&d>.1&&x*u+z*w>.4
  if(hold&&(start||coast)){
   p.slide=grade>.085?.001:p.slide+dt
   const gravity=32/(1+gx*gx+gz*gz)
   const drag=(this.map===2?.72:2.8)+.009*v*v+Math.max(0,.08-grade)*15
   const turn=(z*u-x*w)*Math.min(v*1.9,24)
   p.vx+=(gravity*gx-u*drag-w*turn)*dt
   p.vz+=(gravity*gz-w*drag+u*turn)*dt
  }else{
   p.slide=0
   const target=10+(p.tailwind?5:0)+1.1*p.mods[3]+p.speed+(p.launch?11:0)
   const airborne=p.air||p.vy>0
   if(this.version>=6&&airborne&&v>6){
    // Rotate velocity instead of braking on a sideways input.
    const dot=x*u+z*w
    const turn=Math.max(-1,Math.min(1,(z*u-x*w)*1.45))*dt*2.65
    const drag=d<.01?.85:dot<-.45?33:0
    const next=Math.max(0,v+dt*(dot>0?Math.min(24,Math.max(0,target-v)*7):0)-dt*drag)
    p.vx=(u*Math.cos(turn)-w*Math.sin(turn))*next
    p.vz=(u*Math.sin(turn)+w*Math.cos(turn))*next
   }else{
   const keep=airborne&&v>target&&x*u+z*w>.35
   const speed=keep?v:target
   const dx=x*speed-p.vx,dz=z*speed-p.vz
   const scale=Math.min(1,dt*(airborne?(d?24:3):56)/(Math.hypot(dx,dz)||1))
   p.vx+=dx*scale;p.vz+=dz*scale
   }
  }
  if(p.boost){p.vx=p.rx*32;p.vz=p.rz*32}
  if(p.kick){p.vx=p.nx*22+x*5;p.vz=p.nz*22+z*5}
  const limit=Math.max(1,Math.hypot(p.vx,p.vz)/36)
  const ox=p.x,oz=p.z
  this.traverse(p,p.vx*dt/limit,p.vz*dt/limit)
  p.vx=(p.x-ox)/dt;p.vz=(p.z-oz)/dt
  p.velocity=round(Math.hypot(p.vx,p.vz))
  if(p.slide&&p.velocity>.01){p.dx=p.vx/p.velocity;p.dz=p.vz/p.velocity}
 }
 move(p){
  for(const k of ['rallyCD','dash','guard','boost','cd','ping','blink','attack'])p[k]=Math.max(0,p[k]-dt)
  let buttons=p.press;p.press=0
  if((buttons&16)&&!p.ping){p.ping=4;this.fx.push(['ping',p.id])}
  if(!alive(p))return
  let {x,z}=p.keys,d=Math.hypot(x,z)
  if(d>.01){p.dx=x/d;p.dz=z/d}
  if(this.version>=10&&(buttons&512))this.rally(p)
  if((buttons&1)&&!p.dash)this.rush(p)
  p.kick=Math.max(0,p.kick-dt)
  const wasAir=p.air
  if(this.version>=6){
   p.tailwind=Math.max(0,p.tailwind-dt)
   this.wakes=this.wakes.filter(w=>w.until>this.time)
   for(const w of this.wakes){
    if(w.id===p.id||w.used.includes(p.id)||Math.abs(p.y-w.y)>3)continue
    if(lineDist(p,w,{x:w.x+w.dx*6,z:w.z+w.dz*6})>2.1)continue
    w.used.push(p.id);p.tailwind=2.4;p.dash=Math.max(0,p.dash-1)
    this.fx.push(['wake',p.id,w.id])
   }
   p.jumpBuffer=Math.max(0,p.jumpBuffer-dt)
   if((buttons&2)&&p.air&&!p.wall&&p.vy<0&&p.y-this.floor(p.x,p.z)<1.15){
    p.jumpBuffer=.16;buttons&=~2
   }
   if(!p.air&&p.jumpBuffer>0){buttons|=2;p.jumpBuffer=0}
   if(p.air&&!p.jumps&&p.edge<=0)p.jumps=1
   p.edge=Math.max(0,p.edge-dt)
  }
  p.spring=Math.max(0,p.spring-dt);p.slamCD=Math.max(0,p.slamCD-dt);p.landed=Math.max(0,p.landed-dt)
  if(this.version>=5&&p.air&&(buttons&32)&&!p.slamCD&&!p.dive&&p.y-this.floor(p.x,p.z)>1.6){
   p.dive=p.y-this.floor(p.x,p.z);p.slamCD=3.25;p.vy=-38;p.kick=0;p.boost=0
  }
  if(p.dive){p.vy=-38;p.grip=0}
  else if((buttons&2)&&p.spring&&!p.air){
   p.spring=0;p.vy=21;p.speed=8;p.jumps=1;p.guard=Math.max(p.guard,.7)
   this.charge(6);this.fx.push(['bounce',p.id])
  }
  else if((buttons&2)&&p.landed&&d&&!p.air&&!p.slide){
   p.hops=Math.min(5,p.hops+1);p.vy=12+p.hops*.62;p.speed=4.5+p.hops;p.jumps=1;p.landed=0
  }
  else if((buttons&2)&&p.wall){p.vy=13;p.kick=.24;p.jumps=1;p.speed=6;p.wall=0}
  else if((buttons&2)&&p.slide){p.slide=0;p.jumps=1;p.vy=this.version>=5?11+Math.min(5,p.velocity*.18):14.8;p.speed=this.version>=5?Math.max(0,p.velocity-10):6;p.skid=this.version>=5?0:1}
  else if((buttons&2)&&p.jumps<2){p.jumps++;p.vy=p.jumps===1?12:10;p.speed=Math.min(6,p.speed+1.4)}
  p.launch=Math.max(0,p.launch-dt);p.speed=Math.max(0,p.speed-dt*(p.air?.17:2.3))
  if(!d)p.speed=0
  if(this.version<5){
  p.skid=Math.max(0,p.skid-dt);p.slide=Math.max(0,p.slide-dt)
  if(d&&(p.keys.buttons&32)&&!p.air&&!p.skid){p.slide=this.map===2 ? .85 : .57;p.skid=1.35;p.speed=5}
  if(p.air)p.slide=0
  }
  if((buttons&4)&&!p.cd)this.skill(p)
  if(this.version>=5)this.momentum(p,x,z,d)
  else{
  const speed=dt*(10+1.1*p.mods[3]+(p.slide?7:0)+p.speed+(p.launch?11:0))/Math.max(1,d)
  const mx=p.boost?p.rx*dt*32:x*speed,mz=p.boost?p.rz*dt*32:z*speed
  this.traverse(p,p.kick?mx*.36+p.nx*dt*22:mx,p.kick?mz*.36+p.nz*dt*22:mz)
  }
  if(this.version>=5){
   if(this.version>=6){
    if(!wasAir&&p.air&&!p.jumps)p.edge=.12
    this.fly(p)
   }
   if(wasAir&&!p.air){
    p.landed=.27
    if(p.dive){
     const range=Math.min(13,6+p.dive*.55)+p.items[3]
     for(const e of this.enemies)if(dist(p,e)<range){
      e.ice=Math.max(e.ice||0,.8)
      this.hit(e,Math.round((45+Math.min(p.dive,16)*7)*(1+p.items[3]*.26)),p)
     }
     p.guard=Math.max(.46,p.guard);p.dive=0
     for(const q of this.players)if(q!==p&&alive(q)&&dist(q,p)<range)q.spring=2.7
     if(this.version>=6)this.afterSlam(p)
     this.fx.push(['slam',p.id,round(p.x),round(p.z),round(range)])
    }
   }
   if(!p.air&&!p.landed)p.hops=0
  }
  this.pulseShot(p,buttons)
  if(p.attack<=0)this.fire(p)
  for(const w of p.loadout){w.wait-=dt*(p.aura&64?1.25:1);if(w.wait<=0)this.cast(p,w)}
 }
 danger(x,z,r,delay,type){
  this.hazards.push({x,z,r,left:delay,delay,type})
 }
 chase(e,live){
  const p=nearest(live,e,1e4)
  if(!p||e.hp<=0||this.seal?.id===e.id)return
  const d=dist(e,p)||.001,ux=(p.x-e.x)/d,uz=(p.z-e.z)/d,k=e.kind
  e.cd-=dt;e.flash=Math.max(0,e.flash-dt)
  if(d>64){
   const a=Math.random()*Math.PI*2
   e.x=p.x+Math.sin(a)*29;e.z=p.z+Math.cos(a)*29;bound(e,this.radius);return
  }
  let speed=[4.25+Math.min(3,this.time/105),3.94,5.8,6.1][k]*(this.map===1?1.12:1)
  if(this.modifier()===1&&k!==3)speed*=1.22
  if(e.elite){
   speed*=1.43
   if((e.burst=(e.burst||0)-dt)<=0){this.danger(p.x,p.z,4,1.33,0);e.burst=3.2}
  }
  if(k===1){
   if(e.charge>0){
    e.charge-=dt
    if(e.charge<.48){e.x+=e.rx*dt*20;e.z+=e.rz*dt*20;bound(e,this.radius)}
    speed=0
   }else if(e.cd<=0&&d<13){e.charge=1.25;e.rx=ux;e.rz=uz;e.cd=4}
  }
  if(k===2){
   if(d<12)speed=d<7?-2:0
   if(e.cd<=0&&d<20){this.danger(p.x,p.z,2.7,1.35,0);e.cd=3.7}
  }
  if(k===3&&e.cd<=0){
   this.danger(e.x,e.z,32,3.4,1)
   for(const v of live)this.danger(v.x,v.z,4.3,1.5,0)
   if(this.cleared>=1)for(const v of live)this.danger(v.x+v.dx*7,v.z+v.dz*7,4.6,1.94,0)
   if(this.cleared>=2)this.danger(e.x,e.z,26,2.0,1)
   if(this.version>=5&&this.cleared%3===1)for(let j=0;j<6;j++){
    const a=Math.PI*j/3
    this.danger(e.x+Math.cos(a)*9,e.z+Math.sin(a)*9,3,1.8,0)
   }
   if(this.version>=5&&this.cleared%3===2)for(let i=0;i<3;i++)this.summon(2,15)
   e.cd=Math.max(2.8,4.8-.6*this.cleared)
  }
  if(e.ice>0){speed*=.36;e.ice-=dt}
  e.x+=ux*speed*dt;e.z+=uz*speed*dt;bound(e,this.radius)
  if(d<(k===3?3:1.18)&&Math.abs(p.y-this.floor(e.x,e.z))<1.15)this.hurt(p,[10,19,9,25][k])
 }
 explore(live){
  for(const p of live)if(!(p.keys.buttons&256))p.shopHeld=false
  for(const s of this.sites){
   if(s.done)continue
   const near=live.filter(p=>dist(p,s)<[3,7,2.7,4][s.type]&&(this.map!==3||Math.abs(this.floor(s.x,s.z)-p.y)<2.7))
   if(s.type===3){
    for(const p of near){
     const k=s.item,cost=25+35*p.items[k]
     if(!(p.keys.buttons&256)||p.shopHeld||p.items[k]>=3||p.gold<cost)continue
     p.shopHeld=true;p.items[k]++;p.gold-=cost
     this.fx.push(['trade',p.id,k])
    }
   }else if(s.type===2){
    for(const p of near)if(!p.launch&&!p.air){p.launch=1.7;p.vy=this.map===0?28:24;p.jumps=1;
     if(this.version>=5){
      if(s.lastId&&s.lastId!==p.id&&this.time-s.lastTime<3){p.vy+=5;this.charge(8);p.dash=0;this.fx.push(['relay',p.id])}
      s.lastTime=this.time;s.lastId=p.id
     }
     this.fx.push(['spring',p.id])}
   }else if(s.type===1){
    s.progress=Math.min(1,Math.max(0,s.progress+(near.length>=Math.min(live.length,2)?dt/4:-dt/6)))
    if(s.progress>=.999){
     s.done=true;this.charge(50);this.fx.push(['shrine'])
     for(const p of this.players){
      if(p.hp<=0){p.x=s.x;p.z=s.z;p.y=this.floor(p.x,p.z)}
      p.max+=15;p.hp=p.max;p.guard=4;p.relics++
     }
     this.gain(this.goal)
    }
   }else if(near.length){
    s.done=true
    for(const p of this.players){p.relics++;p.mods[(this.sites.indexOf(s)+this.map)%9]++}
    const bonus=(this.sites.indexOf(s)+this.map)%9
    if(bonus===2)for(const p of this.players){p.max+=30;if(p.hp>0)p.hp+=30}
    this.charge(15);this.fx.push(['loot',bonus]);this.gain(8)
   }
  }
 }
 route(wins=0){
  const angle=wins*Math.PI*.5
  const points=this.map===3?[[0,-20],[20,-20],[20,-40],[40,-40]]:[[0,-24],[21,-38],[-3,-55],[-24,-38]]
  const pads=points.map(([x,z])=>({x:round(x*Math.cos(angle)-z*Math.sin(angle)),z:round(z*Math.cos(angle)+x*Math.sin(angle))}))
  this.baton={pads,wins,previous:0,index:0,end:0,ready:0}
 }
 relay(live){
  const b=this.baton
  if(!b)return
  if(b.ready){
   if(this.time>=b.ready)this.route(b.wins)
   return
  }
  if(b.end&&this.time>=b.end){b.previous=0;b.index=0;b.end=0;this.fx.push(['resetRoute']);return}
  const node=b.pads[b.index]
  const runner=nearest(live,node,3.6,p=>(live.length===1||p.id!==b.previous)&&Math.abs(p.y-this.floor(node.x,node.z))<5)
  if(!runner)return
  b.previous=runner.id;b.index++
  runner.tailwind=3;runner.dash=0
  this.fx.push(['baton',runner.id,b.index,node.x,node.z])
  if(b.index<4){b.end=this.time+14;return}
  b.end=0;b.wins++;b.ready=this.time+75
  this.unite(15);this.charge(50)
  for(const p of this.players)if(p.online){
   p.gold+=40;p.rerolls++
   if(alive(p)){p.fury=Math.max(p.fury,12);p.cd=0}
  }
 }
 beacon(p){
  if(!alive(p)||p.rallyCD)return
  const eligible=q=>q.online&&p!==q&&dist(p,q)>1
  return nearest(this.players,p,38.01,q=>eligible(q)&&!q.hp)||nearest(this.players,p,38.01,q=>eligible(q)&&q.ping>0)
 }
 rally(p){
  const q=this.beacon(p)
  if(!q)return
  this.fx.push(['rally',p.id,q.id,p.x,p.z,q.x,q.z])
  p.x=q.x;p.z=q.z;p.y=this.floor(q.x,q.z)
  p.vy=p.vx=p.vz=p.boost=p.slide=p.kick=p.dive=p.wall=p.launch=p.jumps=p.jumpBuffer=0
  p.air=false;p.rallyCD=16;p.guard=Math.max(p.guard,2.6)
  if(q.hp){q.guard=Math.max(q.guard,1.6);q.tailwind=p.tailwind=3}
 }
 openSeal(e){
  const mode=(this.cleared+(e.scout?0:1))%3
  const center={x:e.x,z:e.z}
  bound(center,this.radius-17)
  if(this.map===3){
   center.x=Math.round(center.x/20)*20;center.z=Math.round(center.z/20)*20
  }
  const pads=[[1,0],[-1,0],[0,1]].slice(0,[2,1,3][mode]).map(([x,z])=>({
   x:round(center.x+x*10),z:round(center.z+z*10),lit:false
  }))
  this.seal={id:e.id,mode,pads,index:0,previous:0,progress:0,need:1,count:0}
  e.locked=true
  this.fx.push(['seal',mode])
 }
 ritual(live){
  const s=this.seal
  if(!s||!live.length)return
  const groups=s.pads.map(a=>live.filter(p=>dist(p,a)<=3.7))
  s.need=s.mode===0?Math.min(2,live.length):s.mode===1?live.length:1
  if(s.mode===2){
   const runner=groups[s.index].find(p=>p.id!==s.previous||live.length===1)
   s.count=runner?1:0
   if(runner){
    s.pads[s.index++].lit=true;s.previous=runner.id
    s.progress=s.index/3
    this.fx.push(['pass',runner.id,s.index])
   }
  }else{
   groups.forEach((g,i)=>s.pads[i].lit=g.length>0)
   s.count=s.mode===0?groups.filter(g=>g.length).length:groups[0].length
   s.progress=s.count>=s.need?s.progress+dt/1.25:0
  }
  if(s.progress<1)return
  this.seal=null
  const boss=this.enemies.find(e=>e.id===s.id)
  if(boss){boss.ice=4;boss.exposed=this.time+8}
  this.unite(12);this.charge(35)
  for(const p of live){p.guard=Math.max(p.guard,2);p.cd=0;p.dash=0}
  if(this.legacy[1]>=2)for(const p of this.players)if(p.online&&!p.hp){p.hp=Math.ceil(p.max*.5);p.guard=5;p.help=0;p.ping=0}
  this.fx.push(['break'])
 }
 choose(id,i){
  if(this.draft&&Number.isInteger(i)&&i>=0&&i<3&&this.players.some(p=>p.online&&p.id===id))this.draft.picks[id]=i
 }
 resolveDraft(){
  const d=this.draft,online=this.players.filter(p=>p.online)
  if(!online.length)return
  d.left-=dt;d.counts=[0,0,0]
  for(const p of online)if(d.picks[p.id]!=null)d.counts[d.picks[p.id]]++
  if(d.left>0&&online.some(p=>d.picks[p.id]==null))return
  const tied=[0,1,2].filter(i=>d.counts[i]===Math.max(...d.counts))
  const k=tied.includes(d.picks[this.host])?d.picks[this.host]:tied.sort((a,b)=>this.legacy[a]-this.legacy[b])[0]
  this.legacy[k]++
  for(const p of this.players){
   if(k===1){p.max+=20;if(p.hp>0)p.hp+=20}
   if(k===2){p.rerolls++;p.gold+=30}
   if(p.hp>0)p.guard=Math.max(p.guard,4)
   p.press=0
  }
  this.fx.push(['legacy',k,this.legacy[k]])
  this.draft=null
 }
 step(){
  if(this.draft){this.resolveDraft();return}
  if(this.phase!=='play')return
  const live=this.players.filter(alive)
  if(!live.length){if(!this.players.some(p=>p.hp>0))this.phase='lost';return}
  if(this.modifier()===2&&Math.floor(this.time/6)!==Math.floor((this.time+dt)/6))for(const p of live)this.danger(p.x,p.z,5,1.65,0)
  if(this.seal)this.ritual(live)
  if(this.baton)this.relay(live)
  if(this.version>=7)this.auras()
  this.time+=dt;this.window=Math.max(0,this.window-dt);if(!this.window)this.chain=[];this.council();this.explore(live)
  if(this.time>=this.nextElite&&this.nextElite<this.nextBoss&&!this.boss){
   this.nextElite+=60
   if(this.enemies.length>=135)this.enemies.splice(this.enemies.findIndex(e=>!e.elite),1)
   const elite=this.summon([1,2,0,2][this.map],16)
   if(this.version>=10)elite.shell=3
   elite.elite=true;elite.hp=elite.max=Math.round((235+this.time*2.8)*(1+(this.size-1)*.65))
   this.fx.push(['elite',this.map])
   for(let j=0;j<8+3*this.size;j++)this.summon(j%3,14+j%5)
  }
  if(this.version>=8&&!this.boss&&this.scoutAt&&this.time>=this.scoutAt&&this.time<this.nextBoss){
   this.enemies=this.enemies.filter(e=>e.kind!==0).slice(0,60)
   const b=this.summon(3,16)
   b.scout=true;b.max=b.hp=Math.round(b.max*.42)
   this.scout=true;this.scoutAt=0;this.boss=true;this.fx.push(['scout',this.cleared%3])
  }
  if(this.time>=this.nextBoss&&!this.boss){
   this.enemies=this.enemies.filter(e=>e.kind!==0).slice(0,60)
   this.summon(3,16);this.boss=true;this.fx.push(['boss'])
  }
  if((this.spawn-=dt)<=0){
   this.spawn=Math.max(.14,.55-this.time*.00145)/(this.version>=4?1.08+.42*(this.size-1):1+.62*(this.size-1))
   const r=Math.random()
   if(this.modifier()===3&&r<.36)this.summon(1,22)
   this.summon(this.time>45&&r<.15?2:this.time>20&&r<.38?1:0,17+9*Math.random())
  }
  for(const p of this.players)if(p.online)this.move(p)
  for(const p of this.players.filter(p=>p.online&&!p.hp)){
   const q=nearest(live,p,3.6,v=>(v.keys.buttons&8)&&Math.abs(v.y-p.y)<3)
   p.help=q?p.help+dt:0
   if(p.help>=2-.25*this.talents[1]){p.help=0;p.hp=Math.ceil(p.max*.55);p.guard=3;p.ping=0;this.unite(6);q.saves++;this.charge(35);this.fx.push(['save',p.id])}
  }
  this.links=this.links.filter(l=>{
   const a=live.find(p=>p.id===l.a),b=l.b?live.find(p=>p.id===l.b):l
   if(!a||!b||(l.life-=dt)<=0)return false
   if((l.tick-=dt)<=0){
    for(const e of this.enemies)if(lineDist(e,a,b)<1.8)this.hit(e,19+8*a.mods[6]+6*this.talents[0],a)
    l.tick=.22
   }
   return true
  })
  for(const e of this.enemies)this.chase(e,live)
  this.enemies=this.enemies.filter(e=>e.hp>0)
  this.hazards=this.hazards.filter(h=>{
   h.left-=dt
   if(h.type){
    for(const p of live)if(Math.abs(p.y-this.floor(h.x,h.z))<.7&&Math.abs(dist(h,p)-h.r*(1-h.left/h.delay))<.85)this.hurt(p,22)
   }else if(h.left<=0){
    for(const p of live)if(dist(h,p)<h.r&&Math.abs(p.y-this.floor(h.x,h.z))<1.6)this.hurt(p,17)
    this.fx.push(['blast',h.x,h.z,h.r])
   }
   return h.left>0
  })
  this.gems=this.gems.filter(g=>{
   const p=nearest(live,g,999,v=>alive(v)&&dist(v,g)<7.5+v.items[5]*3+v.mods[5]*2+this.talents[2]*2)
   if(!p)return true
   const d=dist(p,g)
   if(d<1.8){this.gain(g.value);return false}
   g.x+=(p.x-g.x)*.19;g.z+=(p.z-g.z)*.19;return true
  })
  if(this.phase==='play'&&!this.players.some(p=>p.hp>0))this.phase='lost'
 }
 snapshot(){
  return {t:'state',baton:this.baton,seal:this.seal,draft:this.draft,legacy:this.legacy,trophies:this.trophies,scout:this.scout,scoutAt:this.scoutAt,rank:this.rank,cohesion:this.cohesion,reactions:this.reactions,duets:this.duets,gates:this.gates.map(g=>[g.x,g.z,g.h,g.seen,round(Math.max(0,g.until-this.time-14))]),endless:this.endless,modifier:this.modifier(),maxRank:this.maxRank(),chain:this.chain,window:round(this.window),bonds:this.bonds,long:this.long,tier:this.tier,nextBoss:this.nextBoss,cleared:this.cleared,talents:this.talents,energy:this.energy,teamGoal:this.teamGoal,ballot:round(this.ballot),counts:this.tally(),map:this.map,radius:this.radius,sites:this.sites.map(s=>[s.type,s.x,s.z,round(s.progress||0),s.done,s.item??0]),phase:this.phase,time:round(this.time),host:this.host,level:this.level,xp:this.xp,goal:this.goal,
   paused:this.phase==='play'&&!this.players.some(alive),
   players:this.players.map(({keys,press,picks,mods,queue,loadout,build,...p})=>({...p,gear:loadout.map(w=>[w.id,w.rank]),vote:this.votes[p.id]??-1,offer:picks[0]||[],pending:picks.length,
    beacon:this.version>=10?this.beacon(p)?.id||0:0,target:alive(p)?this.candidate(p)?.id:0,moving:!!(keys.x||keys.z)})),
   enemies:this.enemies.map(e=>[e.id,e.kind,round(e.x),round(e.z),e.hp,e.max,e.flash>0?1:0,round(e.charge),round(e.rx||0),round(e.rz||0),e.ice>0?1:0,e.elite?1:0,e.scout?1:0,e.shell||0]),
   gems:this.gems.map(g=>[round(g.x),round(g.z),g.value]),links:this.links,hazards:this.hazards,fx:this.fx}
 }
}
module.exports={Room}
