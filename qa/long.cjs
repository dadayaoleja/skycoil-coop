const {Room}=require('../native-server/game')
for(let map=0;map<4;map++){
 const r=new Room();r.map=map;r.long=true;r.version=7
 for(let i=0;i<4;i++)r.add('p'+i,[0,1,2,6][i],i*2)
 for(const p of r.players)r.profile(p,Array(11).fill(2));r.start()
 for(let i=0;i<30*1300&&r.phase==='play';i++){
  for(const p of r.players){
   const boss=r.enemies.find(e=>e.kind===3);const a=boss?Math.atan2(boss.x-p.x,boss.z-p.z):i*.013+Math.PI*(p.id%2)*.1
   const opt=[8,0,1,7,4,6,5,2,3].map(v=>p.picks[0]?.indexOf(v)).find(v=>v>=0)
   if(r.ballot)r.vote(p.id,p.id%3);if(p.picks.length)r.pick(p.id,opt??0)
   r.input(p.id,{x:Math.sin(a),z:Math.cos(a),buttons:8|(i%120===p.id*4?1:0)|(i%300===p.id*9?4:0)|(i%41===0?2:0)})
  }
  r.step();r.fx=[]
  if(!Number.isFinite(r.players[0].x))throw Error('bad position')
 }
 console.log({map,time:r.time,phase:r.phase,talents:r.talents,gear:r.players[0].loadout.map(w=>[w.id,w.rank]),reactions:r.reactions,flights:r.players.map(p=>p.flights),level:r.level,combo:r.players.map(p=>p.combo),ko:r.players.map(p=>p.ko)})
}


