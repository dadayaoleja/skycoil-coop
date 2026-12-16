const {test}=require('node:test'),a=require('node:assert/strict'),{Room}=require('./game')
function run(){
 const r=new Room();r.version=6
 const p=r.add('Ash',0),q=r.add('Tide',2);r.start()
 r.sites=[];r.enemies=[];r.spawn=999
 for(const v of r.players){v.loadout=[];v.attack=100}
 return {r,p,q}
}
test('buffered jump fires once after landing, including after double jump',()=>{
 const {r,p}=run()
 p.air=true;p.jumps=2;p.y=.52;p.vy=-11;r.input(p.id,{x:1,z:0,buttons:2})
 for(let i=0;i<5;i++)r.move(p)
 a.ok(p.air&&p.vy>8);a.equal(p.jumps,1);a.equal(p.hops,1)
})
test('air steering preserves momentum without inflating speed',()=>{
 const {r,p}=run()
 p.air=true;p.y=40;p.vz=-23;r.input(p.id,{x:1,z:0,buttons:0})
 for(let i=0;i<10;i++)r.move(p)
 a.ok(p.vx>8&&p.velocity>21&&p.velocity<=23)
})
test('downhill only and no arbitrary cooldown',()=>{
 const {r,p}=run()
 r.terrain=()=>0;r.input(p.id,{x:1,z:0,buttons:32})
 for(let i=0;i<12;i++)r.move(p)
 a.equal(p.slide,0);r.terrain=x=>-.3*x;r.move(p);a.ok(p.slide)
 p.keys.buttons=0;r.move(p);p.keys.buttons=32;r.move(p);a.ok(p.slide)
})
test('all six element pairs order independent and throttled; no solo proc',()=>{
 const seen=new Set()
 for(let i=0;i<4;i++)for(let j=0;j<4;j++)if(i!==j){
  const {r,p,q}=run(),e=r.summon(1,3);e.hp=9999
  r.mark(p,e,i);r.mark(p,e,j);a.equal(r.reactions,0)
  r.mark(q,e,i);r.mark(p,e,j);a.equal(r.reactions,1)
  const id=r.fx.find(f=>f[0]==='mix')[1];seen.add(id)
  a.equal(id,r.recipe(i,j));a.equal(id,r.recipe(j,i))
 }
 a.equal(seen.size,6)
})
test('only teammate can catch dash wake, once per dash',()=>{
 const {r,p,q}=run()
 r.rush(p);r.move(p);a.equal(p.tailwind,0)
 q.x=p.x;q.z=p.z;r.move(q);a.ok(q.tailwind>0)
 q.tailwind=0;r.move(q);a.equal(q.tailwind,0)
})
test('paired slams need separate players within time and distance',()=>{
 const {r,p,q}=run()
 r.afterSlam(p);r.afterSlam(p);a.equal(r.duets,0)
 r.time=2;r.afterSlam(q);a.equal(r.duets,0)
 r.time=2.5;r.afterSlam(p);a.equal(r.duets,1);a.ok(p.guard>1&&q.guard>1)
})
test('launch gates grant each player one reward per activation',()=>{
 const {r,p,q}=run()
 const g=r.gates[0];p.x=q.x=g.x;p.z=q.z=g.z;p.y=q.y=g.h;p.air=q.air=true
 r.fly(p);const gold=p.gold;r.fly(p);a.equal(p.gold,gold);a.ok(gold>0)
 r.fly(q);a.ok(q.gold>gold);a.ok(r.energy>0)
})
