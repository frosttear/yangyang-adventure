// Run with node references/friends.js. No test users ship with the game.
const vm=require('node:vm'), fs=require('node:fs'), assert=require('node:assert/strict')
let message, lines, uploads=[], offline=false, delayed
const ctx={fillRect(){lines=[]},fillText(t){lines.push(t)},clearRect(){lines=[]}}
const kv=(day,count)=>({key:'yy1_d'+((day+3)%7),value:JSON.stringify([day,count])})
const users=[
  {nickname:'老朋友',KVDataList:[kv(3,1)]},
  {nickname:'小熊',KVDataList:[kv(10,7),kv(4,10)]},
  {nickname:'羊羊',KVDataList:[kv(10,4)]},
  {nickname:'兔子',KVDataList:[kv(10,4)]},
  {nickname:'无效',KVDataList:[kv(10,-1),{key:'yy1_d0',value:'broken'}]}
]
const wx={
  getSharedCanvas:()=>({width:1100,height:304,getContext:()=>ctx}),
  onMessage:fn=>message=fn,
  getUserCloudStorage:o=>o.success({KVDataList:[kv(10,3),kv(4,11)]}),
  setUserCloudStorage:o=>{uploads.push(...o.KVDataList);o.success({})},
  getFriendCloudStorage:o=>{
    if (offline) o.fail({})
    else if (delayed) delayed(o)
    else o.success({data:users})
  }
}
vm.runInNewContext(fs.readFileSync('scripts/wechat/friends.js','utf8'),{wx,setTimeout,clearTimeout})
const send=(action,week=false,delta=0)=>message({type:'dailyRank',version:1,day:10,records:[[10,4],[4,10]],action,week,delta})
async function test(){
  await send('load')
  assert.deepEqual(JSON.parse(JSON.stringify(uploads)),[kv(4,10)])
  assert.deepEqual(lines.slice(0,12),['1','羊羊','4 次','•','1','兔子','4 次','•','3','小熊','7 次','•'])
  await send('tab',true)
  assert.deepEqual(lines.slice(0,3),['1','小熊','183 分'])
  users.push(...Array.from({length:5},(_,i)=>({nickname:'朋友'+i,KVDataList:[kv(10,9+i)]})))
  await send('load')
  await send('page',false,1)
  assert.equal(lines.at(-1),'2 / 2')
  offline=true
  await send('load')
  assert.match(lines[0],/失败/)
  offline=false
  let pending
  const promise=new Promise(resolve=>{delayed=resolve})
  pending=send('load')
  const req=await promise
  await send('close')
  req.success({data:users})
  await pending
  assert.deepEqual(lines,[])
  console.log('FRIENDS PASS')
}
test().catch(err=>{console.error(err);process.exitCode=1})
