const fs = require("node:fs");
const assert = require("node:assert/strict");
const vm = require("node:vm");
const api = {}, sdk = {};
let finish, timeout;
const src = fs.readFileSync("scripts/wechat/common.js","utf8");
vm.runInNewContext(src+"\ninstallCommon(sdk,api)",{api,sdk,setTimeout:f=>{timeout=f},clearTimeout(){}});
assert.equal(sdk.hasBonus(),false);
api.createRewardedVideoAd = () => {};
assert.equal(sdk.hasBonus(),false);
sdk.bonusUnit = "test";
sdk.createRewardedAd = (id,cb) => cb(true);
sdk.showRewardedAd = cb => {finish=cb};
for (const [watched,error,state] of [[false,"","cancel"],[true,"","complete"],[false,"offline","failed"]]) {
  const result = sdk.watchBonus();
  assert.equal(result.state,"pending");
  assert.equal(sdk.watchBonus().state,"failed");
  finish(watched,error);
  finish(!watched,"");
  assert.equal(result.state,state);
}
const job = sdk.watchBonus();
timeout();
finish(true,"");
assert.equal(job.state,"failed");
console.log("BONUS PASS");
