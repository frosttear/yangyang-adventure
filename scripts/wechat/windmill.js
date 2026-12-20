// Offsets refer to uncompressed entries in the exact art.zip shipped by build.py.
// Runtimes without range reads keep one archive in JS, never in the WASM FS.
function installWindmill(sdk, api, indexes) {
  sdk.savePhoto = function (base64) {
    const result = { done: false, ok: false };
    try {
      const fs = api.getFileSystemManager();
      const filePath = api.env.USER_DATA_PATH + "/yangyang-" + Date.now() + ".jpg";
      const finish = ok => {
        result.ok = ok;
        result.done = true;
        try { fs.unlink({ filePath, fail() {} }); } catch (_) {}
      };
      fs.writeFile({
        filePath, data: base64, encoding: "base64",
        success() {
          try {
            api.saveImageToPhotosAlbum({ filePath, success: () => finish(true), fail: () => finish(false) });
          } catch (_) { finish(false); }
        },
        fail: () => finish(false)
      });
    } catch (_) { result.done = true; }
    return result;
  };

  // Invoked only after the player explicitly chooses Paste.
  sdk.readSaveCode = function () {
    const request = { done: false, value: "" };
    try {
      api.getClipboardData({
        success: result => { request.value = result.data || ""; request.done = true; },
        fail: () => { request.done = true; }
      });
    } catch (_) { request.done = true; }
    return request;
  };
  const packs = new Map();
  const reads = new Map();
  let archive, cachedName;
  function request(phase, start, cleanup) {
    const result = {state: "loading", phase};
    const begin = Date.now();
    const fail = error => {
      if (result.state !== "loading") return;
      clearTimeout(timer);
      result.state = "failed";
      cleanup();
      console.warn("[Windmill]", phase, error && error.errMsg || String(error));
    };
    const timer = setTimeout(() => fail("timeout"), 60000);
    const success = response => {
      if (result.state !== "loading") return;
      if (phase === "read") {
        result.data = response;
      } else {
        console.log("[Windmill] download ms", Date.now() - begin);
      }
      clearTimeout(timer);
      result.state = "ready";
      cleanup();
    };
    try { start({success, fail, pending: () => result.state === "loading"}); }
    catch (e) { fail(e); }
    return result;
  }
  sdk.loadWindmill = function (prefetch = false, name = "windmill") {
    let pack = packs.get(name);
    if (!pack || pack.state === "failed") {
      pack = request("download", ({success, fail}) => api.loadSubpackage({
        name, success, fail
      }), () => {});
      packs.set(name, pack);
    }
    return pack;
  };
  sdk.readWindmill = function (path) {
    const name = path.split("/")[0];
    const filePath = name + "/art.zip";
    const index = indexes[name];
    if (!index || !Object.prototype.hasOwnProperty.call(index, path)) return {state: "failed"};
    if (reads.has(path)) return reads.get(path);
    const [position, length] = index[path];
    const image = request("read", ({success, fail, pending}) => {
      function accept(data) {
        if (!data) return false;
        const whole = data.byteLength === index.archiveSize;
        if (!whole && data.byteLength !== length) return false;
        const bytes = new Uint8Array(data, whole ? position : 0, 12);
        if (bytes[0] !== 82 || bytes[1] !== 73 || bytes[2] !== 70 || bytes[3] !== 70 ||
            bytes[8] !== 87 || bytes[9] !== 69 || bytes[10] !== 66 || bytes[11] !== 80) return false;
        if (whole) { archive = data; cachedName = name; }
        success(whole ? data.slice(position, position + length) : data);
        return true;
      }
      if (cachedName === name && archive && accept(archive)) return;
      const fs = api.getFileSystemManager();
      const fullRead = () => {
        if (!pending()) return;
        try {
          fs.readFile({filePath, fail, success(res) {
            if (pending() && !accept(res.data)) fail("unexpected art.zip contents for " + path);
          }});
        } catch (e) { fail(e); }
      };
      try {
        fs.readFile({filePath, position, length, fail: fullRead, success(res) {
          if (pending() && !accept(res.data)) fullRead();
        }});
      } catch (e) { fullRead(); }
    }, () => reads.delete(path));
    if (image.state === "loading") reads.set(path, image);
    return image;
  };
  sdk.invalidateWindmill = function (name = "windmill") {
    packs.delete(name);
    if (cachedName === name) archive = null;
  };
}
