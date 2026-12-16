const {test}=require('node:test'),a=require('node:assert/strict'),{Room}=require('./game')
test('endless clears past third boss, mutates waves and unlocks higher gear',()=>{
 const r=new Room();r.version=5;r.long=true;r.endless=true
 const p=r.add('Runner',1);r.start()
 for(let i=0;i<8;i++){
  r.time=r.nextBoss;r.nextElite=Infinity;r.step()
  const boss=r.enemies.find(e=>e.kind===3&&e.hp>0);a.ok(boss);r.hit(boss,1e9,p)
  a.equal(r.phase,'play');a.ok(r.nextBoss>r.time);a.equal(r.cleared,i+1)
 }
 a.equal(r.maxRank(),8);a.ok(r.modifier())
})
function init(){
 const r=new Room();r.version=5
 const p=r.add('Cloud',6),q=r.add('Skate',2)
 r.start();r.enemies=[];r.spawn=999;r.sites=[]
 return {r,p,q}
}
test('slam requires height, impacts once and gives launch to teammate',()=>{
 const {r,p,q}=init()
 p.y=6;p.air=true;p.attack=50;p.loadout=[]
 const e=r.summon(1,2);e.hp=200;e.x=p.x;e.z=p.z
 r.input(p.id,{buttons:32,x:0,z:0})
 for(let i=0;i<12;i++)r.move(p)
 a.equal(r.fx.filter(f=>f[0]==='slam').length,1)
 a.ok(e.hp<200&&q.spring>0)
 r.input(q.id,{buttons:2,x:1,z:0});r.move(q);a.ok(q.vy>15)
})
test('timed landing chain and air dash reset',()=>{
 const {r,p}=init()
 p.air=true;p.y=.1;p.vy=-10
 r.move(p);r.input(p.id,{buttons:2,x:1,z:0});r.move(p)
 a.equal(p.hops,1);a.ok(p.speed>=4)
})
test('shop is per player and capped, gold is shared, no double charge on hold',()=>{
 const {r,p,q}=init()
 const e=r.summon(1,1);r.hit(e,999,p);a.ok(q.gold>0)
 p.gold=60;r.sites=[{x:p.x,z:p.z,type:3,item:0,done:false}]
 p.keys.buttons=256;r.explore([p,q]);r.explore([p,q])
 a.equal(p.items[0],1);a.equal(p.gold,35);a.equal(q.items[0],0)
 a.ok(r.power(p,100)>100)
})
test('second runner through launch pad gains relay and extra team charge',()=>{
 const {r,p,q}=init()
 r.sites=[{x:0,z:0,type:2,done:false}]
 r.explore([p,q]);a.ok(r.energy>0);a.ok(q.vy>p.vy)
})
