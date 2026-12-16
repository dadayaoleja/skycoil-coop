const {test}=require('node:test'),a=require('node:assert/strict'),{Room}=require('./game')
function run(kind,n=4){
 const r=new Room();r.version=8;r.long=true
 for(let i=0;i<n;i++)r.add('p'+i,i)
 r.start();r.cleared=kind;r.time=r.scoutAt;r.step()
 const b=r.enemies.find(e=>e.kind===3)
 a.ok(b?.scout);r.hit(b,1e9,r.players[0]);a.ok(b.hp>0)
 return [r,b]
}
function touch(p,s){p.x=s.x;p.z=s.z}
function tick(r,n=50){for(let i=0;i<n;i++)r.ritual(r.players.filter(p=>p.online&&p.hp>0))}
test('split needs different players and drops requirement when allies leave',()=>{
 const [r,b]=run(0)
 for(const p of r.players)touch(p,r.seal.pads[0])
 tick(r);a.ok(r.seal);r.hit(b,1e8,r.players[0]);a.ok(b.hp>0)
 r.players[1].online=false;r.players[2].hp=0;r.players[3].hp=0
 tick(r);a.equal(r.seal,null)
})
test('gather all live players and earn a paused vote, majority wins once',()=>{
 const [r,b]=run(1)
 for(const p of r.players)touch(p,r.seal.pads[0])
 tick(r);a.equal(r.seal,null);r.hit(b,1e8,r.players[0])
 a.equal(r.cleared,1);const time=r.time;r.step();a.equal(time,r.time)
 for(const p of r.players)r.choose(p.id,p.id===1?1:0)
 r.step();a.deepEqual(r.legacy,[1,0,0]);a.ok(!r.draft)
})
test('relay forbids a second activation by the same player until another takes over',()=>{
 const [r]=run(2,2),[p,q]=r.players
 q.x=100;touch(p,r.seal.pads[0]);tick(r)
 touch(p,r.seal.pads[1]);tick(r);a.equal(r.seal.index,1)
 touch(q,r.seal.pads[1]);tick(r);touch(p,r.seal.pads[2]);tick(r);a.equal(r.seal,null)
})
test('second ranks revive fallen allies, double breach damage and accelerate the party',()=>{
 const [r,b]=run(0,3),[p,q,t]=r.players
 r.legacy=[2,2,2];t.hp=0
 touch(p,r.seal.pads[0]);touch(q,r.seal.pads[1]);tick(r)
 a.equal(t.hp,t.max/2)
 const before=b.hp;r.hit(b,100,p);a.equal(before-b.hp,248)
 r.skill(p);r.skill(q);a.equal(t.tailwind,3)
})
test('all six encounters work solo and timeout auto-picks a boon',()=>{
 for(let k=0;k<3;k++){
  const [r,b]=run(k,1),p=r.players[0]
  for(let j=0;j<3&&r.seal;j++){touch(p,r.seal.pads[r.seal.index]);tick(r)}
  a.equal(r.seal,null);r.hit(b,1e8,p);r.choose(p.id,9)
  for(let i=0;i<460;i++)r.step()
  a.equal(r.legacy.reduce((x,y)=>x+y),1)
  r.time=r.nextBoss;r.step()
  const main=r.enemies.find(e=>e.kind===3&&e.hp>0)
  a.ok(main&&!main.scout);r.hit(main,1e8,p);a.ok(r.seal)
 }
})
