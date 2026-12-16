const test=require('node:test'), assert=require('node:assert/strict')
const {Room}=require('./game')
function setup(n=4){
 const r=new Room()
 for(let i=0;i<n;i++)r.add('Тест'+i,i)
 r.start()
 return r
}
function ticks(r,n){while(n--)r.step()}
test('two independent links and discharge',()=>{
 const r=setup(),[a,b,c,d]=r.players
 r.input(a.id,{x:1,z:0,buttons:1});r.step()
 const mate=r.players.find(p=>p.id===r.links[0].b)
 const free=r.players.find(p=>p!==a&&p!==mate)
 r.input(free.id,{x:1,z:0,buttons:1});r.step()
 assert.equal(r.links.length,2)
 r.input(mate.id,{x:1,z:0,buttons:1});r.step()
 assert.equal(r.links.length,1);assert.equal(mate.combo,1)
})
test('solo anchor, shared level and independent picks',()=>{
 const r=setup(1),p=r.players[0];r.input(p.id,{buttons:1,x:1,z:0});r.step()
 assert.equal(r.links[0].b,0)
 const s=setup();s.gain(12);assert.ok(s.players.every(v=>v.picks.length===1))
 s.pick(s.players[0].id,0);assert.deepEqual(s.players.map(p=>p.picks.length),[0,1,1,1])
})
test('revival requires continuous aid and grants protection',()=>{
 const r=setup(2),[a,b]=r.players;b.hp=0;b.x=a.x;b.z=a.z
 const aid=buttons=>r.input(a.id,{x:0,z:0,buttons})
 aid(8);ticks(r,35);aid(0);ticks(r,2);aid(8);ticks(r,33)
 assert.equal(b.hp,0);ticks(r,28);assert.ok(b.hp>0&&b.guard>0);assert.equal(a.saves,1)
})
test('pause on lost survivor, loss and retry',()=>{
 const r=setup(2),[a,b]=r.players;b.hp=0;a.online=false;ticks(r,60)
 assert.equal(r.time,0);assert.equal(r.phase,'play')
 a.online=true;a.hp=0;r.step();assert.equal(r.phase,'lost')
 r.lobby();r.start();assert.equal(a.hp,100);assert.equal(r.phase,'play')
})
test('boss arrives at 300 and defeating it ends the match',()=>{
 const r=setup();r.time=299.99;r.step()
 const boss=r.enemies.find(e=>e.kind===3);assert.ok(boss)
 r.hit(boss,999999,r.players[0]);r.step();assert.equal(r.phase,'won')
})
test('abilities, movement, jump, ping, bounded arena',()=>{
 const r=setup()
 for(const p of r.players)r.input(p.id,{buttons:22,x:1,z:0})
 ticks(r,4);assert.ok(r.players.every(p=>p.cd>0&&p.y>0&&p.ping>0))
 ticks(r,210);assert.ok(r.players.every(p=>Math.hypot(p.x,p.z)<=150.01))
})
test('no self link prompts; Codex resets allied rush, Grit slams nearby',()=>{
 const r=setup(1);assert.equal(r.snapshot().players[0].target,undefined)
 const a=r.players[0],b=r.add('Гранит',5);a.hero=4;b.dash=3
 r.skill(a);assert.equal(b.dash,0)
 const e=r.summon(1,1);r.skill(b);assert.ok(e.hp<e.max);assert.ok(b.guard>=2)
 for(const p of [a,b]){r.fire(p);assert.ok(Number.isFinite(p.attack))}
})

