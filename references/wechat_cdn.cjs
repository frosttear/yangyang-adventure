// Run after a WX_CDN_BASE build. Exercise the shipped loader against wx mocks.
const fs = require("node:fs");
const vm = require("node:vm");
const assert = require("node:assert/strict");
const root = "build/wechat-cdn/";
const manifest = JSON.parse(fs.readFileSync(root + "manifest.json"));
const loader = fs.readFileSync("build/wechat/js/loader.js", "utf8");
assert(loader.includes(JSON.stringify(manifest)));
const config = JSON.parse(fs.readFileSync("build/wechat/game.json"));
const entries = Object.assign({}, ...Object.values(manifest.books));
if (process.argv.includes("--edgeone")) {
  const site = "build/edgeone/wx-assets/";
  assert.equal(manifest.base, "https://yangyang-adv.frosttear.fun/wx-assets");
  assert.deepEqual(JSON.parse(fs.readFileSync(site+"manifest.json")),manifest);
  for (const {path} of Object.values(entries)) {
    assert(fs.readFileSync(site+path).equals(fs.readFileSync(root+path)),path);
  }
}
for (const name in manifest.books) {
  assert(!config.subpackages.some(p => p.name === name));
  assert(!fs.existsSync("build/wechat/" + name));
}
const stale = "yy-art-" + "0".repeat(64) + ".webp";
const disk = new Map([["/user/" + stale, 1], ["/user/save", 42]]);
const store = {
  readdir(o) { o.success({files: [stale,"save"]}); },
  unlink(o) { disk.delete(o.filePath); o.success(); },
  readFile(o) { disk.has(o.filePath) ? o.success({data:disk.get(o.filePath)}) : o.fail(); },
  writeFile(o) { if (full) return o.fail(); disk.set(o.filePath,o.data); o.success(); }
};
let full = false, offline = false, corrupt = false, count = 0, peak = 0, active = 0;
const api = {
  env: {USER_DATA_PATH:"/user"}, getFileSystemManager: () => store,
  downloadFile(o) {
    assert(o.url.startsWith(manifest.base + "/"));
    const file = root + o.url.slice(manifest.base.length + 1);
    const temp = "/temp/" + ++count;
    peak = Math.max(peak, ++active);
    setImmediate(() => {
      active--;
      if (offline) return o.fail("offline");
      const bytes = Uint8Array.from(fs.readFileSync(file));
      if (corrupt) { bytes[17] ^= 1; corrupt = false; }
      disk.set(temp, bytes.buffer);
      o.success({statusCode:200,tempFilePath:temp});
    });
  }
};
function boot() {
  const sdk = {};
  const src = ["common","cdn"].map(k => fs.readFileSync("scripts/wechat/"+k+".js","utf8")).join("\n");
  for (const k of ["common","cdn"]) assert(loader.includes(fs.readFileSync("scripts/wechat/"+k+".js","utf8")));
  vm.runInNewContext(src+"\ninstallWindmill(sdk,api,manifest)", {
    sdk,api,manifest,clearTimeout, console:{warn(){}},
    setTimeout: (f,ms) => setTimeout(f, ms<2000?1:ms)
  });
  return sdk;
}
async function wait(job) {
  const deadline = Date.now()+5000;
  while (job.state==="loading") {
    assert(Date.now()<deadline);
    await new Promise(r=>setImmediate(r));
  }
  return job;
}
(async () => {
  let sdk = boot();
  assert.equal(sdk.readWindmill("../save").state,"failed");
  assert.equal(sdk.loadWindmill(false,"bad").state,"failed");
  const path = Object.keys(manifest.books.windmill)[0];
  sdk.loadWindmill(true,"windmill");
  const pending = sdk.readWindmill(path);
  assert.equal(sdk.readWindmill(path),pending);
  const jobs = Object.keys(entries).map(k=>sdk.readWindmill(k));
  await Promise.all(jobs.map(wait));
  jobs.forEach((j,i)=>{
    assert.equal(j.state,"ready");
    assert.deepEqual(Buffer.from(j.data),fs.readFileSync(root+Object.values(entries)[i].path));
  });
  assert.equal(peak,3);
  assert.equal(count,new Set(Object.values(entries).map(e=>e.path.split(".").at(-2))).size);
  assert(!disk.has("/user/"+stale));
  assert.equal(disk.get("/user/save"),42);
  const local = "/user/yy-art-"+entries[path].path.split(".").slice(-2).join(".");
  sdk = boot();
  offline = true;
  const before = count;
  assert.equal((await wait(sdk.readWindmill(path))).state,"ready");
  assert.equal(count,before);
  assert.equal(sdk.artReport(),"1,0,0");
  disk.set(local,new ArrayBuffer(entries[path].size));
  assert.equal((await wait(sdk.readWindmill(path))).state,"failed");
  assert.equal(count,before+3);
  assert.equal(sdk.artReport(),"1,3,3");
  offline = false;
  full = corrupt = true;
  assert.equal((await wait(sdk.readWindmill(path))).state,"ready");
  assert.equal(count,before+5);
  assert(!disk.has(local));
  const image = Uint8Array.from(fs.readFileSync(root+entries[path].path));
  full = false;
  api.downloadFile = o => {
    if (!o.filePath) return o.success({statusCode:200,tempFilePath:"unreadable"});
    disk.set(o.filePath,image.buffer);
    o.success({statusCode:200,filePath:o.filePath});
  };
  assert.equal((await wait(sdk.readWindmill(path))).state,"ready");
  assert(disk.has(local));
  disk.delete(local);
  api.downloadFile = o => o.fail({errMsg:"downloadFile:fail timeout"});
  api.request = o => {
    assert.equal(o.responseType,"arraybuffer");
    o.success({statusCode:200,data:image});
  };
  assert.equal((await wait(sdk.readWindmill(path))).state,"ready");
  disk.delete(local);
  api.request = o => o.fail({errMsg:"request:fail url not in domain list"});
  assert.equal((await wait(sdk.readWindmill(path))).error,"TIME");
  api.downloadFile = o => o.fail({errMsg:"downloadFile:fail url not in domain list"});
  assert.equal((await wait(sdk.readWindmill(path))).error,"DOMAIN");
  api.downloadFile = o => o.success({statusCode:404});
  assert.equal((await wait(sdk.readWindmill(path))).error,"HTTP404");
  const events = [];
  const handlers = {};
  for (const name of ["onHide","onShow","onMemoryWarning"]) {
    handlers[name] = [];
    api[name] = cb => handlers[name].push(cb);
  }
  sdk = boot();
  sdk.watchGame(e=>events.push(e));
  for (const list of Object.values(handlers)) list.forEach(f=>f());
  assert.deepEqual(events,["hide","show","memory"]);
  let writes = 0;
  store.writeFile = o => {
    if (!writes++) return o.fail({errMsg:"quota exceeded"});
    disk.set(o.filePath,o.data);
    o.success();
  };
  api.downloadFile = o => {
    disk.set("/temp/test",image.buffer);
    o.success({statusCode:200,tempFilePath:"/temp/test"});
  };
  const other = [...disk.keys()].find(k => k.startsWith("/user/yy-art-") && k!==local);
  store.readdir = o => o.success({files:[other.slice(6),"save"]});
  sdk = boot();
  assert.equal((await wait(sdk.readWindmill(path))).state,"ready");
  assert.equal(writes,2);
  assert(!disk.has(other) && disk.has(local));
  assert.equal(disk.get("/user/save"),42);
  console.log("WECHAT CDN PASS",jobs.length,"images");
})().catch(e=>{console.error(e);process.exitCode=1;});
