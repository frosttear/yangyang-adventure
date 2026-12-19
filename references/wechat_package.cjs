// Exercise the actual bridge injected by scripts/wechat/build.py.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const script = fs.readFileSync('scripts/wechat/windmill.js','utf8');
const requests = [];
let timer;
const sdk = {};
const api = {
  loadSubpackage(options) { requests.push(options); },
  getFileSystemManager() {
    return {readFileSync: path => fs.readFileSync('assets/' + path)};
  }
};
vm.runInNewContext(script + '\ninstallWindmill(sdk, api);', {
  sdk, api, Uint8Array, setTimeout: f => { timer = f; }, clearTimeout() {},
  console: {warn() {}}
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
const last = sdk.loadWindmill();
requests[1].success();
assert.equal(last.state, 'loading');
requests[2].success();
assert.equal(last.state, 'ready');
assert.equal(sdk.loadWindmill(), last);
assert.equal(sdk.windmillBytes('../other.webp'), null);
for (const file of fs.readdirSync('assets/windmill').filter(f => f.endsWith('.webp'))) {
  assert.deepEqual(Buffer.from(sdk.windmillBytes('windmill/' + file)), fs.readFileSync('assets/windmill/' + file));
}
console.log('WECHAT PACKAGE PASS');
