// Transfer one archive through the same asynchronous filesystem API as the engine.
// Never pass an SDK-owned ArrayBuffer through JavaScriptBridge.
function installWindmill(sdk, api) {
  let current;
  sdk.loadWindmill = function () {
    if (current && current.state !== "failed") return current;
    const request = current = { state: "loading", phase: "download", archive: "/tmp/windmill.zip" };
    const fail = error => {
      if (request.state !== "loading") return;
      clearTimeout(timer);
      console.warn("[Windmill]", request.phase, error && error.errMsg || String(error));
      request.state = "failed";
    };
    const timer = setTimeout(() => fail("timeout"), 60000);
    try {
      api.loadSubpackage({
        name: "windmill", fail,
        success() {
          if (request.state !== "loading") return;
          request.phase = "read";
          try {
            api.getFileSystemManager().readFile({
              filePath: "windmill/art.zip", fail,
              success({data}) {
                if (request.state !== "loading") return;
                try {
                  const bytes = new Uint8Array(data);
                  if (bytes[0] !== 80 || bytes[1] !== 75) throw new Error("invalid ZIP");
                  request.phase = "copy";
                  sdk.engine.copyToFS(request.archive, bytes);
                  clearTimeout(timer);
                  request.state = "ready";
                } catch (error) { fail(error); }
              }
            });
          } catch (error) { fail(error); }
        }
      });
    } catch (error) { fail(error); }
    return request;
  };
  sdk.invalidateWindmill = function () {
    if (current && current.state === "ready") current = null;
  };
}
