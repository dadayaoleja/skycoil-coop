const {test}=require('node:test'),a=require('node:assert/strict'),{Room}=require('./game')
test('expedition advances three bosses, refreshes loot, victory only after last',()=>{
 const r=new Room(),p=r.add('test',0);r.long=true;r.start()
 for(let i=1;i<=3;i++){
  r.time=r.nextBoss;r.nextElite=Infinity;r.step()
  const e=r.enemies.find(v=>v.kind===3&&v.hp>0);a.ok(e)
  r.sites[0].done=true;r.hit(e,1e8,p)
  a.equal(r.cleared,i);a.equal(r.phase,i<3?'play':'won')
  if(i<3){a.ok(!r.sites[0].done);a.ok(!r.boss);a.equal(r.nextBoss,300*(i+1))}
 }
})
test('local progression bounded and reapplied once on restart',()=>{
 const r=new Room(),p=r.add('test',0);r.version=4
 r.profile(p,[50,-1,5,5,5,5,5,5,5,10,10]);r.start()
 a.equal(p.max,160);a.equal(p.hp,160);a.equal(p.rerolls,7)
 a.equal(p.mods[0],0);a.equal(p.loadout[0].rank,2)
 r.profile(p,[]);r.lobby();r.start();a.equal(p.hp,160)
})
test('voxel engineer charges nearby allies only',()=>{
 const r=new Room(),p=r.add('Voxel',6),q=r.add('Jet',2),v=r.add('Far',5)
 r.start();v.x=40
 for(const h of r.players){h.guard=0;h.loadout[0].wait=9}
 r.skill(p);a.equal(q.loadout[0].wait,0);a.equal(v.loadout[0].wait,9);a.ok(q.guard>0)
 r.fire(p);a.ok(Number.isFinite(p.attack))
})
test('distinct nearby casters chain Q, rescue, heal and global burst',()=>{
 const r=new Room();r.version=4
 const [p,q,v,w]=[0,2,4,6].map(i=>r.add('p'+i,i));r.start()
 w.hp=0;p.hp=30;q.x=70;r.skill(p);r.skill(p);r.skill(q)
 a.equal(r.chain.length,1);q.x=1;r.skill(q);a.ok(p.hp>30)
 r.skill(v);a.ok(w.hp>0);r.skill(w);a.equal(p.hp,p.max);a.equal(r.window,0);a.equal(r.bonds,3)
})
test('solo cannot trigger fusion and expired chains restart',()=>{
 const r=new Room();r.version=4;let p=r.add('p',0);r.start();r.skill(p);a.equal(r.window,0)
 r.lobby();let q=r.add('q',3);r.start();r.skill(p);r.window=.01;r.step();r.skill(q);a.equal(r.bonds,0)
})
test('classic games unchanged',()=>{
 const r=new Room(),p=r.add('test',1);r.start()
 r.hit(r.summon(3,10),1e6,p);a.equal(r.phase,'won')
})
