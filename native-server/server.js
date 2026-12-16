'use strict'
const http=require('node:http')
const {randomBytes,randomInt}=require('node:crypto')
const {WebSocketServer}=require('ws')
const {Room}=require('./game')
function code(){
 const alphabet='ABCDEFGHJKLMNPQRSTUVWXYZ23456789'
 return Array.from({length:6},()=>alphabet[randomInt(alphabet.length)]).join('')
}
function createServer({grace=45000}={}){
 const server=http.createServer((req,res)=>{res.writeHead(404);res.end()}),rooms=server.rooms=new Map()
 const wss=new WebSocketServer({noServer:true,maxPayload:1024,perMessageDeflate:false})
 server.on('upgrade',(req,socket,head)=>{
  if(req.url!=='/ws'||wss.clients.size>=96||(req.headers.origin&&!['https://'+req.headers.host,'http://'+req.headers.host].includes(req.headers.origin)))return socket.destroy()
  wss.handleUpgrade(req,socket,head,ws=>wss.emit('connection',ws))
 })
 function host(r){
  if(!r.players.some(p=>p.online&&p.id===r.host))r.host=r.players.find(p=>p.online)?.id||0
 }
 function clean(r,now){
  for(const [id,s] of r.seats)if(!s.ws&&now>=s.until){
   r.seats.delete(id);r.players=r.players.filter(p=>p.id!==id)
   r.links=r.links.filter(l=>l.a!==id&&l.b!==id)
  }
  host(r)
  if(!r.players.length)rooms.delete(r.code)
 }
 wss.on('connection',ws=>{
  let r,p,epoch=Date.now(),count=0
  ws.last=epoch;ws.born=epoch;ws.on('pong',()=>ws.last=Date.now())
  ws.on('error',()=>ws.terminate())
  const send=m=>{if(ws.readyState===1)ws.send(JSON.stringify(m))}
  const error=message=>send({t:'error',message})
  function leave(hard){
   if(!r)return
   const s=r.seats.get(p.id)
   if(s?.ws===ws){
    p.online=false;p.keys={x:0,z:0,buttons:0};p.press=0
    s.ws=null;s.until=hard?0:Date.now()+grace
    r.links=r.links.filter(l=>l.a!==p.id&&l.b!==p.id)
    clean(r,Date.now())
   }
   r=null;p=null;ws.joined=false;ws.born=Date.now()
  }
  ws.on('close',()=>leave(false))
  ws.on('message',(raw,binary)=>{
   const now=Date.now();if(now-epoch>=1000){epoch=now;count=0}
   if(++count>60||binary)return ws.close(1008)
   let m;try{m=JSON.parse(raw)}catch{return ws.close(1007)}
   if(!m||typeof m!=='object')return
   if(!r){
    if(m.t!=='join'&&m.t!=='resume')return
    if(typeof m.code!=='string'||(m.code&&!/^[A-Z2-9]{6}$/.test(m.code)))return error('Проверьте код комнаты')
    let room=rooms.get(m.code),player
    if(m.t==='resume'){
     const seat=room&&[...room.seats.values()].find(s=>s.key===m.key)
     if(!seat||(!seat.ws&&seat.until<=now))return error('Время возврата истекло')
     player=seat.player
     if(seat.ws){seat.ws.terminate();seat.ws=null}
     player.keys={x:0,z:0,buttons:0};player.press=0
    }else{
     if(typeof m.name!=='string'||!m.name.trim()||m.name.length>18||!Number.isInteger(m.hero)||m.hero<0||m.hero>([4,5,6,7,8,10].includes(m.version)?6:5))return error('Проверьте имя и героя')
     if(m.weapon!==undefined&&(!Number.isInteger(m.weapon)||m.weapon<0||m.weapon>=8))return error('Выбери оружие')
     if(!m.code){
      if(rooms.size>=8)return error('Все арены заняты. Попробуйте позже')
      room=new Room();if([4,5,6,7,8,10].includes(m.version)){room.version=m.version;room.endless=m.version>=5&&!!m.endless;room.long=room.endless||!!m.long;room.tier=[0,1,2,3].includes(m.tier)?m.tier:0}if([0,1,2,3].includes(m.map))room.map=m.map;room.seats=new Map()
      do{room.code=code()}while(rooms.has(room.code))
      rooms.set(room.code,room)
     }
     if(!room)return error('Комната не найдена')
     if(room.version!==([4,5,6,7,8,10].includes(m.version)?m.version:3))return error('Всем игрокам нужна одна версия игры')
     if(room.phase!=='lobby')return error('Забег уже начался')
     if(room.players.length>=4)return error('В комнате уже четверо')
     player=room.add(m.name.trim().replace(/[\x00-\x1f<>]/g,'·'),m.hero,m.weapon)
     room.profile(player,m.build)
    }
    r=room;p=player;p.online=true;ws.joined=true;r.active=now
    const key=randomBytes(24).toString('hex')
    r.seats.set(p.id,{ws,key,player:p});host(r)
    return send({t:'welcome',key,id:p.id,code:r.code})
   }
   if(r.seats.get(p.id)?.ws!==ws)return
   if(m.t==='leave'){leave(true);return send({t:'bye'})}
   if(m.t==='map'&&p.id===r.host&&r.phase==='lobby'&&[0,1,2,3].includes(m.map))r.map=m.map
   if(m.t==='start'&&p.id===r.host&&r.phase==='lobby'){r.start();r.active=now}
   if(m.t==='lobby'&&p.id===r.host&&['won','lost'].includes(r.phase)){r.lobby();r.active=now}
   if(m.t==='hero'&&r.phase==='lobby'&&Number.isInteger(m.hero)&&m.hero>=0&&m.hero<(r.version>=4?7:6))p.hero=m.hero
   if(m.t==='weapon'&&r.phase==='lobby'&&Number.isInteger(m.weapon)&&m.weapon>=0&&m.weapon<8)p.starter=m.weapon
   if(m.t==='profile')r.profile(p,m.build)
   if(m.t==='legacy')r.choose(p.id,m.index)
   if(m.t==='vote')r.vote(p.id,m.index)
   if(m.t==='reroll')r.reroll(p.id)
   if(m.t==='pick')r.pick(p.id,m.index)
   if(m.t==='input'&&Number.isFinite(m.x)&&Number.isFinite(m.z)&&Math.abs(m.x)<=1.001&&Math.abs(m.z)<=1.001&&Number.isInteger(m.buttons)&&m.buttons>=0&&m.buttons<=(r.version>=10?1023:r.version>=5?511:255)){
    const dir=v=>Number.isFinite(v)&&Math.abs(v)<=1.01?v:0
    r.input(p.id,{x:m.x,z:m.z,buttons:m.buttons,ax:dir(m.ax),ay:dir(m.ay),az:dir(m.az)})
   }
  })
 })
 let ticks=0
 const timer=setInterval(()=>{
  const now=Date.now();ticks++
  if(ticks%150===0)for(const ws of wss.clients){
   if(now-ws.last>16000||(!ws.joined&&now-ws.born>120000))ws.terminate()
   else if(ws.readyState===1)ws.ping()
  }
  for(const r of rooms.values()){
   clean(r,now);if(!r.players.length)continue
   if(r.phase==='play')r.active=now
   if(now-r.active>900000){
    rooms.delete(r.code);for(const s of r.seats.values())s.ws?.close(4000,'idle')
    continue
   }
   r.step()
   if(ticks%2===0){
    const msg=JSON.stringify(r.snapshot());r.fx=[]
    for(const {ws} of r.seats.values())if(ws?.readyState===1&&ws.bufferedAmount<128000)ws.send(msg)
   }
  }
 },1000/30)
 server.on('close',()=>{clearInterval(timer);wss.close()})
 return server
}
if(require.main===module)createServer().listen(Number(process.env.PORT||18789),'127.0.0.1',()=>console.log('Skycoil ready'))
module.exports={createServer}
