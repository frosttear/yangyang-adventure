// The subpackage is downloaded once. Keep image buffers only until their
// individual consumers release them, never copy the entire pack into MEMFS.
function installWindmill(sdk, api) {
  let pack;
  const reads = new Map();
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
        if (!response || !response.data || !response.data.byteLength) return fail("empty image");
        result.data = response.data;
      } else {
        console.log("[Windmill] download ms", Date.now() - begin);
      }
      clearTimeout(timer);
      result.state = "ready";
      cleanup();
    };
    try { start({success, fail}); } catch (e) { fail(e); }
    return result;
  }
  sdk.loadWindmill = function () {
    if (!pack || pack.state === "failed") {
      pack = request("download", callbacks => api.loadSubpackage({
        name: "windmill", ...callbacks
      }), () => {});
    }
    return pack;
  };
  sdk.readWindmill = function (path) {
    if (!/^windmill\/[a-z_]+\.webp$/.test(path)) return {state: "failed"};
    if (reads.has(path)) return reads.get(path);
    const image = request("read", callbacks => api.getFileSystemManager().readFile({
      filePath: path, ...callbacks
    }), () => reads.delete(path));
    if (image.state === "loading") reads.set(path, image);
    return image;
  };
}
