const {test}=require('node:test'),a=require('node:assert/strict'),{Room}=require('./game')
function room(...heroes){
 const r=new Room();r.version=7
 heroes.forEach(h=>r.add('p'+h,h))
 r.start();return r
}
test('21 different hero duos, symmetric in either order',()=>{
 const ids=new Set()
 for(let i=0;i<7;i++)for(let j=i+1;j<7;j++){
  for(const heroes of [[i,j],[j,i]]){
   const r=room(...heroes)
   r.players.forEach(p=>r.skill(p))
   const pair=r.fx.find(f=>f[0]==='pair')
   a.ok(pair);if(i===heroes[0])ids.add(pair[3]);else a.ok(ids.has(pair[3]))
   a.equal(r.cohesion,4)
  }
 }
 a.equal(ids.size,21)
})
test('four nearby allies trigger six duos, identical heroes keep normal fusion',()=>{
 for(const h of [[0,1,2,3],[1,1]]){
  const r=room(...h);r.players.forEach(p=>r.skill(p))
  a.equal(r.fx.filter(f=>f[0]==='pair').length,h.length===4?6:0)
  a.ok(r.bonds)
 }
})
test('auras exclude self, fallen players and distant allies',()=>{
 const r=room(0,2,1,4),[p,q,b,t]=r.players
 q.hp=50;p.hp=50;r.auras()
 a.ok(r.power(q,100)>100);a.equal(r.power(p,100),100)
 a.ok(p.hp>50);a.equal(q.hp,50);a.ok(p.aura&16)
 p.guard=0;r.hurt(p,10);a.ok(p.hp>41)
 p.x=100;t.hp=0;r.auras();a.equal(q.aura,2);a.equal(p.aura,0)
})
test('team ranks and ballots scale both hero perks and shared progression for one run',()=>{
 const r=room(0,4),[p,q]=r.players
 r.unite(30);a.equal(r.rank,1);r.unite(200);a.equal(r.rank,3)
 q.x=p.x+25;r.charge(100);for(const v of r.players)r.vote(v.id,2)
 r.council();r.skill(p);r.skill(q)
 a.equal(r.bonds,1);a.ok(p.cd<7&&q.cd<7)
 r.lobby();a.equal(r.rank,0);a.equal(r.cohesion,0)
})
test('no remote or solo pair XP',()=>{
 const r=room(0,1);r.players[1].x=45;r.players.forEach(p=>r.skill(p));a.equal(r.cohesion,0)
 const s=room(2);s.unite(30);a.equal(s.cohesion,0)
})
