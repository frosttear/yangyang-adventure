// Prefetch only the package during the camera shot. Reading and copying the
// archive into WASM waits until the shot settles or the player skips it.
function installWindmill(sdk, api) {
  let current;
  sdk.loadWindmill = function (prefetch = false) {
    if (current && current.state !== "failed") {
      if (!prefetch) current.consume();
      return current;
    }
    const request = current = { state: "loading", phase: "download", archive: "/tmp/windmill.zip" };
    let needed = !prefetch;
    const fail = error => {
      if (request.state !== "loading") return;
      clearTimeout(timer);
      console.warn("[Windmill]", request.phase, error && error.errMsg || String(error));
      request.state = "failed";
    };
    let timer = setTimeout(() => fail("timeout"), 60000);
    request.consume = () => {
      needed = true;
      if (request.phase !== "cached") return;
      request.phase = "read";
      timer = setTimeout(() => fail("timeout"), 60000);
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
    };
    try {
      api.loadSubpackage({
        name: "windmill", fail,
        success() {
          if (request.state !== "loading") return;
          clearTimeout(timer);
          request.phase = "cached";
          if (needed) request.consume();
        }
      });
    } catch (error) { fail(error); }
    return request;
  };
  sdk.invalidateWindmill = function () {
    if (current && current.state === "ready") current = null;
  };
}
