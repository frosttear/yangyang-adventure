// Exercise the actual bridge injected by scripts/wechat/build.py.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const script = fs.readFileSync('scripts/wechat/windmill.js','utf8');
const requests = [];
let timer;
const reads = [], copies = [];
const sdk = {engine: {copyToFS(path, bytes) { copies.push([path, bytes]); }}};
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
assert.equal(last.phase, 'cached');
assert.equal(reads.length, 0);
assert.equal(sdk.loadWindmill(), last);
assert.equal(last.phase, 'read');
assert.equal(reads[0].filePath, 'windmill/art.zip');
reads[0].fail({errMsg: 'offline'});
assert.equal(last.state, 'failed');
const recovered = sdk.loadWindmill();
requests[3].success();
const zip = new Uint8Array([80,75,3,4]);
reads[1].success({data: zip.buffer});
assert.equal(recovered.state, 'ready');
assert.equal(sdk.loadWindmill(), recovered);
assert.deepEqual(copies, [['/tmp/windmill.zip',zip]]);
sdk.invalidateWindmill();
assert.notEqual(sdk.loadWindmill(), recovered);
console.log('WECHAT PACKAGE PASS');
