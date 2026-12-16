const {test}=require('node:test'),a=require('node:assert/strict'),{Room}=require('./game')
function runner(grade,map=0){
 const r=new Room();r.version=5;r.map=map
 const p=r.add('Hill',0);r.start();r.enemies=[];r.terrain=(x,z)=>-grade*x
 function run(t,b=32,x=1){r.input(p.id,{x,z:0,buttons:b});for(let i=0;i<t;i++)r.move(p)}
 return {r,p,run}
}
test('flat, uphill, no run-up, roof edges cannot start a slide',()=>{
 for(const s of [runner(0),runner(-.6),runner(1,3)]){s.run(45);a.equal(s.p.slide,0)}
 const s=runner(.5);s.run(1);a.equal(s.p.slide,0)
})
test('steeper downhill faster, ice less friction, immediate restart, jump carries speed',()=>{
 const low=runner(.17),high=runner(.55),ice=runner(.55,2)
 for(const s of [low,high,ice])s.run(33)
 a.ok(high.p.slide&&high.p.velocity>low.p.velocity&&ice.p.velocity>high.p.velocity)
 high.run(1,0);a.equal(high.p.slide,0)
 high.run(1);a.ok(high.p.slide)
 const before=high.p.velocity;high.run(1,2);a.ok(high.p.air&&!high.p.slide&&high.p.velocity>before*.94)
})
test('coast loses energy on flat section',()=>{
 const s=runner(.4);s.run(30);let v=s.p.velocity;s.r.terrain=()=>0;s.run(10)
 a.ok(s.p.velocity<v);s.run(90);a.equal(s.p.slide,0)
})
