const {test}=require('node:test'),a=require('node:assert/strict'),{Room}=require('./game')
test('pulse: manual aim, hit, cooldown, miss, wall',()=>{
 const r=new Room();r.map=3;const p=r.add('Jet',0,0);r.start()
 p.x=0;p.z=0;p.attack=99;p.loadout=[];p.y=0
 const e=r.summon(0,1);e.hp=100;e.x=0;e.z=-10
 r.input(p.id,{buttons:192,x:0,z:0,ax:0,ay:-.04,az:-1})
 r.move(p);a.ok(e.hp<100);const left=e.hp;r.move(p);a.equal(e.hp,left)
 p.pulse=0;p.keys.az=1;r.move(p);a.equal(e.hp,left)
 e.x=20;e.z=-20;p.keys.ax=1;p.keys.az=-1;p.pulse=0;r.move(p);a.equal(e.hp,left)
})
test('slide carries momentum into jump',()=>{
 const r=new Room(),p=r.add('Jet',0,0);r.start()
 r.input(p.id,{buttons:32,x:1,z:0});r.move(p);a.ok(p.slide>0)
 r.input(p.id,{buttons:2,x:1,z:0});r.move(p);a.ok(p.vy>12&&p.air&&!p.slide)
})
