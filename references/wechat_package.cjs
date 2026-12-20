// Exercise the actual bridge injected by scripts/wechat/build.py.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const script = fs.readFileSync('scripts/wechat/common.js','utf8') + '\n' + fs.readFileSync('scripts/wechat/windmill.js','utf8');
const requests = [];
let timer;
const reads = [];
const sdk = {}; // Any copyToFS dependency should fail.
const api = {
  loadSubpackage(options) { requests.push(options); },
  getFileSystemManager() {
    return {readFile: request => reads.push(request)};
  }
};
vm.runInNewContext(script + '\ninstallWindmill(sdk, api, index);', {
  sdk, api, index: {snow: {"snow/map.webp":[40,16],archiveSize:140}, windmill: {"windmill/places.webp":[40,16],"windmill/map.webp":[88,16],archiveSize:140}}, Uint8Array, setTimeout: f => { timer = f; }, clearTimeout() {},
  console: {warn() {}, log() {}}
});
assert.equal(sdk.menuBounds(), "");
api.getWindowInfo = () => ({windowWidth:800,windowHeight:400,pixelRatio:3});
api.getMenuButtonBoundingClientRect = () => ({left:650,right:775,top:10,bottom:46});
assert.deepEqual(JSON.parse(sdk.menuBounds()),[644/800,52/400]);
api.getMenuButtonBoundingClientRect = () => ({left:0,right:0,top:0,bottom:0});
assert.equal(sdk.menuBounds(), "");
const first = sdk.loadWindmill();
assert.equal(first.state, 'loading');
assert.equal(requests[0].name, 'windmill');
for (let i = 0; i < 11; i++) assert.equal(sdk.loadWindmill(), first);
assert.equal(requests.length, 1);
requests[0].fail('offline');
assert.equal(first.state, 'failed');
const retry = sdk.loadWindmill();
timer();
assert.equal(retry.state, 'failed');
const last = sdk.loadWindmill(true);
requests[1].success();
assert.equal(last.state, 'loading');
requests[2].success();
assert.equal(last.state, 'ready');
assert.equal(reads.length, 0);
assert.equal(sdk.loadWindmill(), last);
assert.equal(sdk.readWindmill('../file').state, 'failed');
const image = 'windmill/places.webp';
const waiting = sdk.readWindmill(image);
assert.equal(waiting, sdk.readWindmill(image));
assert.equal(reads.length, 1);
assert.equal(reads[0].filePath, 'windmill/art.zip');
assert.equal(reads[0].position, 40);
assert.equal(reads[0].length, 16);
reads[0].fail({errMsg: 'no range reads'});
assert.equal(reads[1].position, undefined);
reads[1].fail({errMsg: 'offline'});
assert.equal(waiting.state, 'failed');
sdk.invalidateWindmill();
assert.notEqual(sdk.loadWindmill(), last);
requests[3].success();
const delayed = sdk.readWindmill(image);
timer();
assert.equal(delayed.state, 'failed');
const recovered = sdk.readWindmill(image);
const bytes = new Uint8Array(Buffer.from("RIFF1234WEBPabcd"));
reads[2].success({data: bytes.buffer});
assert.equal(recovered.state, 'loading');
assert.equal(recovered, sdk.readWindmill(image));
reads[3].success({data: bytes.buffer});
assert.equal(recovered.state, 'ready');
assert.equal(recovered.data, bytes.buffer);
const whole = new Uint8Array(140);
whole.set(bytes, 40);
whole.set(bytes, 88);
whole[103] = 55;
const fallback = sdk.readWindmill(image);
reads[4].success({data: new ArrayBuffer(8)});
reads[5].success({data: whole.buffer});
assert.equal(fallback.state, 'ready');
assert.deepEqual(new Uint8Array(fallback.data), bytes);
assert.equal(new Uint8Array(sdk.readWindmill('windmill/map.webp').data)[15],55);
assert.equal(reads.length, 6);
sdk.invalidateWindmill();
const ignoredRange = sdk.readWindmill(image);
reads[6].success({data: whole.buffer});
assert.deepEqual(new Uint8Array(ignoredRange.data), bytes);
// Same file name and archive size must not reuse a different book's bytes.
const snow = sdk.loadWindmill(true, 'snow');
assert.equal(requests.at(-1).name, 'snow');
requests.at(-1).success();
assert.equal(snow.state, 'ready');
const map = sdk.readWindmill('snow/map.webp');
assert.equal(reads[7].filePath, 'snow/art.zip');
reads[7].success({data: whole.buffer});
assert.deepEqual(new Uint8Array(map.data), bytes);
sdk.invalidateWindmill('windmill');
assert.equal(sdk.loadWindmill(false, 'snow'), snow);
// Photo bytes remain on the device. Both denial and success remove the temporary file.
api.env = {USER_DATA_PATH: 'wxfile://usr'};
for (const outcome of ['full','denied','saved']) {
  let removed, saved;
  api.getFileSystemManager = () => ({
    writeFile(options) {
      assert.equal(options.encoding, 'base64');
      assert.equal(options.data, 'YWJj');
      if (outcome === 'full') options.fail(); else options.success();
    },
    unlink(options) { removed = options.filePath; }
  });
  api.saveImageToPhotosAlbum = options => {
    saved = options.filePath;
    if (outcome === 'saved') options.success(); else options.fail();
  };
  const photo = sdk.savePhoto('YWJj');
  assert(photo.done);
  assert.equal(photo.ok, outcome === 'saved');
  assert(removed.startsWith('wxfile://usr/yangyang-'));
  assert.equal(saved, outcome === 'full' ? undefined : removed);
}
console.log('WECHAT PACKAGE PASS');
