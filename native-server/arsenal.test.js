const {test}=require('node:test'),a=require('node:assert/strict'),{Room}=require('./game')
function run(n=2){
 let r=new Room()
 for(let i=0;i<n;i++)r.add('Пилот'+i,i,i)
 r.start();r.enemies=[];r.spawn=999
 return r
}
test('8 magical weapons give distinct effects and damage',()=>{
 for(let k=0;k<8;k++){
  let r=run(1),p=r.players[0];p.loadout=[{id:k,rank:1,wait:0}];p.attack=99
  let e=r.summon(1,3);e.x=p.x;e.z=p.z-3;e.hp=e.max=10000
  for(let tick=0;tick<28;tick++)r.step()
  a.ok(e.hp<e.max,'weapon '+k)
  a.ok(r.fx.some(f=>f[0]==='cast'&&f[2]===k))
  if(k===2)a.ok(e.ice>0)
 }
})
test('3 slots, 4 ranks, rerolls and late queued picks always valid',()=>{
 let r=run(),p=r.players[0];r.gain(20000)
 a.ok(p.picks[0].includes(9))
 r.reroll(p.id);a.equal(p.rerolls,1)
 while(p.picks.length){
  const options=r.snapshot().players[0].offer
  a.equal(new Set(options).size,3)
  for(const m of options)if(m>=9){
   let w=p.loadout.find(o=>o.id===m-9)
   a.ok(w?w.rank<4:p.loadout.length<3)
  }
  r.pick(p.id,Math.max(0,options.findIndex(m=>m>=9)))
 }
 a.equal(p.loadout.length,3);a.ok(p.loadout.every(w=>w.rank===4))
})
test('team votes unique, timeout, tied host choice, rank effects and reset',()=>{
 const r=run(4),[p,q,h]=r.players;r.host=p.id
 r.charge(100);r.vote(q.id,2);r.vote(q.id,2);r.vote(h.id,9);a.deepEqual(r.tally(),[0,0,1])
 r.vote(p.id,1);r.ballot=.01;r.step()
 a.deepEqual(r.talents,[0,1,0]);a.equal(r.ballot,0)
 r.charge(r.teamGoal);r.players[3].online=false
 for(let v of [p,q,h])r.vote(v.id,0)
 r.step();a.equal(r.talents[0],1)
 r.lobby();r.start();a.deepEqual(r.talents,[0,0,0])
})
test('resonance requires allies and has a cooldown',()=>{
 let r=run(),[p,q]=r.players,e=r.summon(1,3);e.hp=500
 r.mark(p,e);r.mark(p,e);a.equal(r.energy,0)
 r.mark(q,e);a.ok(r.energy>0);let before=r.energy
 r.mark(p,e);a.equal(r.energy,before)
})
test('shrine and chest progress, combo, winter slide',()=>{
 let r=run(),[p,q]=r.players
 r.rush(p);r.rush(q);a.ok(r.energy>=18)
 r.input(p.id,{x:1,z:0,buttons:32});r.step();a.ok(p.slide>0)
})

test('map encounters and elite rewards',()=>{
 for(let m=0;m<3;m++){
  const r=run(2);r.map=m;r.lobby();r.start()
  r.time=59.99;r.step()
  const e=r.enemies.find(e=>e.elite)
  a.ok(e);a.equal(e.kind,[1,2,0][m]);const before=r.energy
  r.hit(e,100000,r.players[0])
  a.ok(r.energy>=before+25)
 }
})
