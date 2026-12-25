// Exercise either completion order and delayed storage without a WeChat account.
const assert = require('node:assert/strict');
const vm = require('node:vm');
const fs = require('node:fs');
const code = fs.readFileSync('scripts/wechat/story_loader.js','utf8');
const Loader = vm.runInNewContext(code.replace('export default StoryLoader;', 'StoryLoader;'), {
  Loader: class {}, setTimeout, Set
});
(async () => {
  for (const order of [['engine','pack'],['pack','engine']]) {
    const view = Object.create(Loader.prototype);
    Object.assign(view, {phase:1,download:99,prepared:new Set(),_drawLoading() {}});
    let previous = view._status()[1];
    view.phase = 2;
    for (const item of order) {
      view._prepared(item);
      assert(view._status()[1] > previous);
      previous = view._status()[1];
    }
    assert.equal(view.phase, 3);
    assert.equal(view._status()[0], '羊羊正在翻旅行手账…');
    assert(previous < .99);
    await view._presentHandoff();
    assert.equal(view.phase, 4);
    assert.equal(view._status()[0], '准备好啦，跟羊羊出发吧！');
  }
  console.log('WECHAT LOADING PASS');
})();
