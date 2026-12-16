const {createServer}=require('../native-server/server')
const WebSocket=require('../native-server/node_modules/ws')
const assert=require('node:assert/strict')
const server=createServer(),clients=[],done=new Set()
const timeout=setTimeout(()=>{throw Error('raid timeout')},15000)
function join(code=''){
 const i=clients.length
 const w=new WebSocket('ws://127.0.0.1:'+server.address().port+'/ws')
 clients.push(w)
 const send=m=>w.send(JSON.stringify(m))
 w.on('open',()=>send({t:'join',version:10,hero:i,weapon:i,name:'trial'+i,code,map:0,long:true}))
 w.on('message',raw=>{
  const m=JSON.parse(raw)
  assert.notEqual(m.t,'error')
  if(m.t==='welcome'&&clients.length<4)join(m.code)
  if(m.t!=='state')return
  const r=[...server.rooms.values()][0]
  if(!i&&m.phase==='lobby'&&m.players.length===4)send({t:'start'})
  if(m.phase!=='play')return
  if(!i&&!r.trophies){
   r.scoutAt=.01
   const b=r.enemies.find(e=>e.scout)
   if(b)r.hit(b,1e6,r.players[0])
  }
  if(m.seal){
   const pad=m.seal.pads[i%2],p=m.players.find(p=>p.name==='trial'+i)
   const dx=pad.x-p.x,dz=pad.z-p.z,d=Math.max(.1,Math.hypot(dx,dz))
   send({t:'input',buttons:0,x:d<2?0:dx/d,z:d<2?0:dz/d})
  }
  if(m.draft)send({t:'legacy',index:i===0?0:1})
  if(m.legacy[1]===1){
   assert.equal(m.players.length,4)
   assert.ok(m.players.every(p=>p.max===120))
   done.add(i)
   if(done.size===4){
    clearTimeout(timeout)
    console.log('four clients split, voted 3:1, all received +20 max HP')
    clients.forEach(c=>c.close());server.close()
   }
  }
 })
}
server.listen(0,'127.0.0.1',()=>join())
