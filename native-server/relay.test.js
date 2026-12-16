const {test}=require('node:test'),a=require('node:assert/strict'),{Room}=require('./game')
function squad(size=2){
 const r=new Room();r.version=10
 for(let i=0;i<size;i++)r.add('p'+i,i)
 r.start();return r
}
function tag(r,p){
 const node=r.baton.pads[r.baton.index]
 p.x=node.x;p.z=node.z;p.y=r.floor(p.x,p.z)
 r.relay(r.players.filter(p=>p.online&&p.hp))
}
test('relay must alternate and grants a single party reward before rotating',()=>{
 const r=squad(4),[p,q,t,u]=r.players
 tag(r,p);tag(r,p);a.equal(r.baton.index,1)
 tag(r,q);tag(r,t);tag(r,u)
 a.equal(r.baton.wins,1)
 for(const v of r.players){a.equal(v.gold,40);a.equal(v.rerolls,3);a.ok(v.fury>0)}
 r.relay(r.players);a.equal(r.baton.wins,1)
 r.time+=100;r.relay(r.players);a.equal(r.baton.index,0)
})
test('timeouts, solo and fallen allies cannot strand the relay',()=>{
 const r=squad(),[p,q]=r.players
 tag(r,p);r.time+=50;r.relay(r.players);a.equal(r.baton.index,0)
 q.hp=0;for(let i=0;i<4;i++)tag(r,p)
 a.equal(r.baton.wins,1)
})
test('G requires a target, prefers rescue, respects distance and cooldown and never auto-revives',()=>{
 const r=squad(3),[p,q,t]=r.players
 q.x=14;t.x=60;r.rally(p);a.equal(p.rallyCD,0)
 t.hp=0;r.rally(p);a.equal(p.rallyCD,0)
 q.ping=2;t.x=22;r.input(p.id,{buttons:512,x:0,z:0});r.move(p)
 a.ok(Math.abs(p.x-t.x)<1);a.equal(t.hp,0);a.ok(p.rallyCD>0)
 t.hp=1;r.rally(p);a.ok(p.x>19)
})
test('shell breaks on alternating hits in 2s or on repeated solo hits',()=>{
 for(const n of [1,2]){
  const r=squad(n),[p,q]=r.players,e=r.summon(1,8)
  e.elite=true;e.shell=3;e.hp=1000
  r.hit(e,100,p);a.equal(e.hp,975)
  if(q){r.hit(e,100,p);a.equal(e.shell,3);r.hit(e,100,q);r.hit(e,100,p);r.hit(e,100,q)}
  else {r.hit(e,100,p);r.hit(e,100,p)}
  a.equal(e.shell,0);a.ok(e.ice>0)
 }
})
test('new mechanics reset and do not change older rooms',()=>{
 const r=squad();r.lobby();a.equal(r.baton,null)
 r.version=8;r.start();a.equal(r.baton,null)
})
