const {test}=require('node:test'),assert=require('node:assert/strict')
const {createServer}=require('./server')
const WS=require('ws')
const sleep=t=>new Promise(r=>setTimeout(r,t))
async function open(url,t){
 const ws=new WS(url)
 t.after(()=>ws.terminate())
 await new Promise((resolve,reject)=>{ws.once('open',resolve);ws.once('error',reject)})
 return {ws,send(m){ws.send(JSON.stringify(m))},wait(fn){
  return new Promise((resolve,reject)=>{
   const timer=setTimeout(()=>{ws.off('message',check);reject(Error('timeout '+fn))},4000)
   function check(raw){const m=JSON.parse(raw);if(fn(m)){clearTimeout(timer);ws.off('message',check);resolve(m)}}
   ws.on('message',check)
  })
 },request(m){let out=this.wait(v=>v.t==='error'||v.t==='welcome');this.send(m);return out}}
}
test('rooms • 4 clients, refusal, isolation, leadership, resume and rematch controls',{timeout:18000},async t=>{
 const server=createServer({grace:700});await new Promise(r=>server.listen(0,'127.0.0.1',r))
 t.after(()=>server.close())
 const url='ws://127.0.0.1:'+server.address().port+'/ws'
 const [a,b,c,d,e,f]=await Promise.all(Array.from({length:6},()=>open(url,t)))
 const join=(code='',hero=0)=>({t:'join',name:'Гость'+hero,hero,code})
 const first=await a.request(join()),code=first.code;assert.equal(code.length,6)
 const group=await Promise.all([b,c,d,e].map((p,i)=>p.request(join(code,i))))
 assert.equal(group.filter(m=>m.t==='welcome').length,3)
 const left=[b,c,d,e][group.findIndex(m=>m.t==='error')]
 const other=await left.request(join());assert.notEqual(other.code,code)
 const state=await a.wait(v=>v.t==='state');assert.equal(state.players.length,4)
 assert.equal(JSON.stringify(state).includes(first.key),false)
 assert.equal((await left.wait(v=>v.t==='state')).players.length,1)
 const buddy=[b,c,d,e].find(p=>p!==left)
 buddy.send({t:'start'});assert.equal((await a.wait(v=>v.t==='state')).phase,'lobby')
 a.send({t:'start'});await buddy.wait(v=>v.phase==='play'&&v.time>.2)
 a.send({t:'start'});assert.ok((await a.wait(v=>v.phase==='play')).time>.2)
 a.ws.close();await buddy.wait(v=>v.t==='state'&&v.host!==first.id)
 const back=await f.request({t:'resume',code,key:first.key})
 assert.equal(back.id,first.id);assert.notEqual(back.key,first.key)
 const g=await open(url,t)
 assert.equal((await g.request({t:'resume',code,key:first.key})).t,'error')
 f.ws.close();await sleep(920)
 assert.equal((await g.request({t:'resume',code,key:back.key})).t,'error')
 assert.equal((await g.request(join(code))).t,'error')
})
test('all disconnected: pause, expiration and cleanup',async t=>{
 const server=createServer({grace:450});await new Promise(r=>server.listen(0,'127.0.0.1',r))
 t.after(()=>server.close())
 const url='ws://127.0.0.1:'+server.address().port+'/ws'
 const a=await open(url,t),m=await a.request({t:'join',hero:1,name:'A',code:''})
 a.send({t:'start'});await a.wait(v=>v.phase==='play');a.ws.close();await sleep(100)
 const r=server.rooms.get(m.code),time=r.time;await sleep(130);assert.equal(time,r.time)
 await sleep(400);assert.equal(server.rooms.size,0)
})
