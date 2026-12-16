const test=require('node:test'),assert=require('node:assert/strict')
const {Room}=require('./game')
function party(map,n){
 let r=new Room();r.map=map
 for(let i=0;i<n;i++)r.add('x'+i,i)
 r.start();return r
}
test('three extended maps enforce different radii, spread objectives',()=>{
 for(let i=0;i<3;i++){
  const r=party(i,1),p=r.players[0]
  assert.equal(r.radius,150+30*i);assert.equal(r.sites.length,36)
  p.x=300;p.z=0;r.step();assert.equal(p.x,r.radius)
  assert.ok(r.sites.every(o=>Math.hypot(o.x,o.z)<r.radius))
  assert.equal(r.snapshot().map,i)
 }
})
test('two players capture, third receives reward; no repeated grant',()=>{
 const r=party(0,3),[p,b,c]=r.players,o=r.sites.find(s=>s.type===1)
 p.x=o.x;p.z=o.z
 for(let i=0;i<150;i++)r.step()
 assert.ok(!o.done)
 b.x=o.x;b.z=o.z
 for(let i=0;i<155;i++)r.step()
 assert.ok(o.done);assert.ok(c.max>100);const n=c.max
 for(let i=0;i<150;i++)r.step()
 assert.equal(c.max,n)
})
test('lone survivor can recover the party at a shrine; reset clears sites',()=>{
 const r=party(2,2),[a,b]=r.players,o=r.sites.find(s=>s.type===1)
 b.hp=0;a.x=o.x;a.z=o.z
 for(let i=0;i<155;i++)r.step()
 assert.ok(b.hp>0);assert.ok(o.done)
 r.lobby();r.start();assert.ok(!r.sites.some(s=>s.done))
})
test('spring launches and grants forward momentum',()=>{
 const r=party(1,1),a=r.players[0],o=r.sites.find(s=>s.type===2)
 a.x=o.x;a.z=o.z
 for(let i=0;i<16;i++)r.step()
 assert.ok(a.y>6)
})
