// Runs only in the open data context. Never send friend records to the game.
const canvas = wx.getSharedCanvas()
const ctx = canvas.getContext('2d')
let view, serial = 0
let writes = Promise.resolve()

function cloud(method, options) {
  return new Promise((resolve, reject) => {
    const timer = setTimeout(() => reject(new Error('timeout')), 9000)
    const finish = fn => value => { clearTimeout(timer); fn(value) }
    try {
      wx[method]({...options, success: finish(resolve), fail: finish(reject)})
    } catch (err) { finish(reject)(err) }
  })
}

function scores(items, board) {
  const result = new Map()
  for (const item of items || []) {
    const i = board.keys.indexOf(item.key)
    if (i < 0 || board.start+i > board.day) continue
    let pair
    try { pair = JSON.parse(item.value) } catch (_) { continue }
    if (Array.isArray(pair) && pair[0] === board.start+i &&
        Number.isSafeInteger(pair[1]) && pair[1] >= 0) result.set(pair[0], pair[1])
  }
  return result
}

async function sync(board, records) {
  if (!records.length) return
  const own = await cloud('getUserCloudStorage', {keyList:board.keys})
  const best = scores(own.KVDataList, board)
  const KVDataList = []
  for (const [day, count] of records) {
    if (day < board.start || day > board.day || !Number.isSafeInteger(count) || count < 0) continue
    if (!best.has(day) || count < best.get(day))
      KVDataList.push({key:board.keys[day-board.start],value:JSON.stringify([day,count])})
  }
  if (KVDataList.length && serial === board.id) await cloud('setUserCloudStorage', {KVDataList})
}

function rank(board) {
  const rows = []
  for (const user of board.users) {
    const best = scores(user.KVDataList, board)
    if (!best.size || (!board.week && !best.has(board.day))) continue
    let points = 0
    for (const count of best.values()) points += Math.max(1,100-count)
    rows.push({user, score:board.week ? points : best.get(board.day)})
  }
  rows.sort((a,b) => board.week ? b.score-a.score : a.score-b.score)
  rows.forEach((row,i) => {
    row.place = i && row.score === rows[i-1].score ? rows[i-1].place : i+1
  })
  return rows
}

function draw() {
  if (!view) return
  const b = view, w = canvas.width, h = canvas.height
  ctx.fillStyle = '#fff2d9'
  ctx.fillRect(0,0,w,h)
  function text(value,x,y,color='#493227',align='center',size=27) {
    ctx.fillStyle=color
    ctx.font=size+'px sans-serif'
    ctx.textAlign=align
    ctx.textBaseline='middle'
    ctx.fillText(String(value),x,y)
  }
  if (b.status) return text(b.status,w/2,h/2)
  const rows = rank(b), n = Math.floor((h-48)/62)
  if (!rows.length) return text('还没有正式成绩',w/2,h/2)
  const pages = Math.ceil(rows.length/n)
  b.page = Math.max(0, Math.min(b.page,pages-1))
  rows.slice(b.page*n,(b.page+1)*n).forEach(({user,place,score},i) => {
    const y=34+i*62
    text(place,54,y,place<=3?'#995015':'#235955')
    const name=Array.from(user.nickname || '微信好友')
    text(name.slice(0,10).join('')+(name.length>10?'…':''),156,y,'#493227','left',24)
    text(score+(b.week?' 分':' 次'),w-36,y,'#235955','right')
    if (user.avatarUrl && !b.images.has(user.avatarUrl) && wx.createImage) {
      const img=wx.createImage()
      b.images.set(user.avatarUrl,null)
      img.onload=()=>{ if (view===b) { b.images.set(user.avatarUrl,img); draw() } }
      img.src=user.avatarUrl
    }
    const photo=b.images.get(user.avatarUrl)
    if (photo) ctx.drawImage(photo,92,y-23,46,46)
    else text('•',115,y)
  })
  text((b.page+1)+' / '+pages,w/2,h-24,'#235955','center',23)
}

wx.onMessage(async m => {
  if (m.type !== 'dailyRank') return
  if (m.action === 'close') { serial++; view=null; ctx.clearRect(0,0,canvas.width,canvas.height); return }
  if (m.action !== 'load') {
    if (!view) return
    view.week=m.week
    view.page=m.delta ? view.page+m.delta : 0
    draw()
    return
  }
  const start=m.day-(m.day+3)%7
  const board=view={id:++serial,day:m.day,start,week:m.week,page:0,images:new Map(),
    keys:Array.from({length:7},(_,i)=>'yy'+m.version+'_d'+i),status:'正在读取好友成绩…'}
  draw()
  try {
    writes=writes.catch(()=>{}).then(()=>sync(board,m.records))
    await writes
    if (view!==board) return
    const res=await cloud('getFriendCloudStorage',{keyList:board.keys})
    board.users=res.data || []
    board.status=''
  } catch (_) { board.status='同步失败，请检查网络或权限后刷新' }
  if (view===board) draw()
})
