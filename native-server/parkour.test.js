const {test}=require('node:test'),a=require('node:assert/strict'),{Room}=require('./game')
function start(){
 let r=new Room();r.map=3;let p=r.add('Hero',0,4);r.start();r.enemies=[];r.spawn=1000
 p.x=3.4;p.z=-10;return [r,p]
}
test('street collision, wall run and kick',()=>{
 let [r,p]=start()
 r.input(p.id,{x:1,z:0,buttons:0});r.step()
 a.ok(p.x<=3.51)
 r.input(p.id,{x:1,z:-1,buttons:2});r.step()
 a.ok(p.wall);a.ok(p.z<-10)
 r.input(p.id,{x:1,z:-1,buttons:0});r.step()
 const x=p.x
 r.input(p.id,{x:1,z:-1,buttons:2});r.step()
 a.ok(p.x<x&&p.vy>10)
})
test('climb, rooftop landing and drop to street',()=>{
 let [r,p]=start()
 r.input(p.id,{x:1,z:0,buttons:2})
 for(let i=0;i<28;i++)r.step()
 r.input(p.id,{x:0,z:0,buttons:0})
 for(let i=0;i<40;i++)r.step()
 a.ok(p.y>=3);a.equal(p.y,r.floor(p.x,p.z));a.equal(p.jumps,0)
 r.input(p.id,{x:-1,z:0,buttons:0})
 for(let i=0;i<40;i++){if(p.x<2)r.input(p.id,{x:0,z:0,buttons:0});r.step()}
 a.equal(p.y,0)
})
test('city has ground streets, roofs and objectives on both',()=>{
 let [r]=start();a.equal(r.floor(0,-1),0);a.ok(r.floor(-10,-10)>=3)
 a.ok(r.sites.some(s=>r.floor(s.x,s.z)>0));a.ok(r.sites.some(s=>!r.floor(s.x,s.z)))
})
