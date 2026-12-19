// Exercise the actual bridge injected by scripts/wechat/build.py.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const script = fs.readFileSync('scripts/wechat/windmill.js','utf8');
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
vm.runInNewContext(script + '\ninstallWindmill(sdk, api);', {
  sdk, api, Uint8Array, setTimeout: f => { timer = f; }, clearTimeout() {},
  console: {warn() {}, log() {}}
});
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
assert.equal(reads[0].filePath, image);
reads[0].fail({errMsg: 'offline'});
assert.equal(waiting.state, 'failed');
const delayed = sdk.readWindmill(image);
timer();
assert.equal(delayed.state, 'failed');
const recovered = sdk.readWindmill(image);
const bytes = new Uint8Array([82,73,70,70]);
reads[1].success({data: bytes.buffer});
assert.equal(recovered.state, 'loading');
assert.equal(recovered, sdk.readWindmill(image));
reads[2].success({data: bytes.buffer});
assert.equal(recovered.state, 'ready');
assert.equal(recovered.data, bytes.buffer);
assert.notEqual(sdk.readWindmill(image), recovered);
assert.equal(requests.length, 3);
console.log('WECHAT PACKAGE PASS');
